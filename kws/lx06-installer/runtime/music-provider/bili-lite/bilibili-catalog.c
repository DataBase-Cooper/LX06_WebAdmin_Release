/* Parse one bounded search response and emit a ranked TSV playlist. */
#include "json.h"
#include <ctype.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "../song-language.h"
#include <strings.h>
#include "bili-title-number.h"
#include "../../../hooks/wakeword/wake_pinyin_table.h"

enum { UNLABELLED_RANK_OFFSET = 3, MAX_TRACK_RANK = 5 };

enum { INPUT_LIMIT = 131072, ROWS = 20, QUEUE_LIMIT = 100, PAGES = 8, ALBUM_SOURCES = 6 };
static char input[INPUT_LIMIT + 1];
static xz_json_doc doc;
struct track { char id[27], title[161], artist[161]; int ms, rank, heat; };

static void clean(char *s) {
    const char *p = s;
    char *d = s;
    static const char mark[] = "<em class=\"keyword\">";
    while (*p) {
        if (!strncmp(p, mark, sizeof(mark) - 1)) p += sizeof(mark) - 1;
        else if (!strncmp(p, "</em>", 5)) p += 5;
        else if (!strncmp(p, "&amp;", 5)) { *d++ = '&'; p += 5; }
        else if (!strncmp(p, "&#x27;", 6)) { *d++ = '\''; p += 6; }
        else if (!strncmp(p, "&#39;", 5)) { *d++ = '\''; p += 5; }
        else if (!strncmp(p, "&quot;", 6)) { *d++ = '"'; p += 6; }
        else if (!strncmp(p, "&lt;", 4)) { *d++ = '<'; p += 4; }
        else if (!strncmp(p, "&gt;", 4)) { *d++ = '>'; p += 4; }
        else if (!strncmp(p, "\xe2\x80\x8b", 3) || !strncmp(p, "\xe2\x80\x8c", 3) ||
                 !strncmp(p, "\xef\xbb\xbf", 3)) p += 3;
        else { if ((unsigned char)*p >= 32 && *p != 127) *d++ = *p; p++; }
    }
    *d = 0;
}

static const char *skip_leading_tags(const char *s, const char *end) {
    for (;;) {
        while (s < end && *s == ' ') s++;
        if (end - s >= 3 && !memcmp(s, "【", 3)) {
            const char *close = strstr(s + 3, "】");
            if (close && close < end) {
                s = close + 3;
                while (end - s >= 3 && !memcmp(s, "】", 3)) s += 3;
                continue;
            }
        }
        break;
    }
    while (s < end && *s == ' ') s++;
    return s;
}

static const char *trim_quality_tail(const char *s, const char *end) {
    while (end > s && end[-1] == ' ') end--;
    /* Strip trailing bracketed quality notes: 【...】, 「...」, (...), （...） */
    for (;;) {
        const char *p = s, *cut = NULL;
        static const char *const openers[] = {"【", "「", "（", "(", " | ", "｜", "|"};
        for (size_t i = 0; i < sizeof(openers) / sizeof(openers[0]); i++) {
            const char *found = strstr(p, openers[i]);
            if (found && found > s && found < end && (!cut || found < cut)) cut = found;
        }
        if (cut) {
            end = cut;
            while (end > s && end[-1] == ' ') end--;
            continue;
        }
        break;
    }
    /* Strip trailing space-delimited audio/MV quality tags, e.g. " MV Flac无损音质封装！" */
    for (const char *p = s; p < end; p++) {
        if (*p == ' ' && p > s) {
            const char *q = p + 1;
            while (q < end && *q == ' ') q++;
            if ((end - q >= 2 && !strncasecmp(q, "mv", 2) && (q + 2 == end || q[2] == ' ' || (unsigned char)q[2] >= 128)) ||
                (end - q >= 4 && !strncasecmp(q, "flac", 4)) ||
                (end - q >= 5 && !strncasecmp(q, "hires", 5)) ||
                (end - q >= 6 && !strncasecmp(q, "hi-res", 6)) ||
                (end - q >= 8 && !strncasecmp(q, "official", 8)) ||
                (end - q >= 6 && !memcmp(q, "无损", 6)) ||
                (end - q >= 6 && !memcmp(q, "官方", 6)) ||
                (end - q >= 6 && !memcmp(q, "原版", 6)) ||
                (end - q >= 6 && !memcmp(q, "原唱", 6)) ||
                (end - q >= 6 && !memcmp(q, "原声", 6)) ||
                (end - q >= 9 && !memcmp(q, "录音室", 9)) ||
                (end - q >= 9 && !memcmp(q, "完整版", 9)) ||
                (end - q >= 9 && !memcmp(q, "高音质", 9)) ||
                (end - q >= 6 && !memcmp(q, "音源", 6)) ||
                (end - q >= 6 && !memcmp(q, "正版", 6)) ||
                (end - q >= 6 && !memcmp(q, "国语", 6)) ||
                (end - q >= 6 && !memcmp(q, "粤语", 6))) {
                end = p;
                break;
            }
        }
    }
    while (end > s && end[-1] == ' ') end--;
    if (end - s > 2 && (end[-2] == 'M' || end[-2] == 'm') &&
        (end[-1] == 'V' || end[-1] == 'v')) {
        end -= 2;
        while (end > s && end[-1] == ' ') end--;
    }
    if (end - s > 7 && !memcmp(end - 7, "_国语", 7)) end -= 7;
    else if (end - s > 7 && !memcmp(end - 7, "_粤语", 7)) end -= 7;
    while (end > s && end[-1] == ' ') end--;
    return end;
}

/* Accept common artist/title separators without accepting title substrings. */
static int segment_matches(const char *s, const char *end, const char *title) {
    s = skip_leading_tags(s, end);
    end = trim_quality_tail(s, end);
    size_t length = (size_t)(end - s);
    if (length == strlen(title) && !memcmp(s, title, length)) return 1;
    char copy[NUMBER_TITLE_CAP];
    if (length >= sizeof(copy)) return 0;
    memcpy(copy, s, length);
    copy[length] = 0;
    return equivalent_title(copy, title);
}

static int credit_matches(const char *s, const char *end, const char *artist) {
    s = skip_leading_tags(s, end);
    end = trim_quality_tail(s, end);
    /* Strip common English stage-name prefixes (e.g. "G.E.M.邓紫棋", "JJ林俊杰", "Eason陈奕迅") */
    static const char *const stage_prefixes[] = {
        "G.E.M. ", "G.E.M.", "G.E.M ", "G.E.M", "GEM ", "GEM",
        "g.e.m. ", "g.e.m.", "gem ", "gem",
        "JJ ", "JJ", "Jay ", "JAY ", "Eason ", "EASON ",
    };
    for (size_t i = 0; i < sizeof(stage_prefixes) / sizeof(stage_prefixes[0]); i++) {
        size_t plen = strlen(stage_prefixes[i]);
        if ((size_t)(end - s) > plen && !memcmp(s, stage_prefixes[i], plen)) {
            s += plen;
            while (s < end && (*s == ' ' || *s == '.' || *s == '-' || *s == '_')) s++;
            break;
        }
    }
    if ((size_t)(end - s) == strlen(artist) && !memcmp(s, artist, end - s)) return 1;
    /* Accept the usual script variants without accepting partial names. */
    static const char *const aliases[][2] = {
        {"周杰伦", "周杰倫"}, {"林俊杰", "林俊傑"}, {"陈奕迅", "陳奕迅"},
        {"孙燕姿", "孫燕姿"}, {"张学友", "張學友"}, {"邓丽君", "鄧麗君"},
        {"邓紫棋", "鄧紫棋"}, {"李荣浩", "李榮浩"}, {"刘德华", "劉德華"},
        {"张国荣", "張國榮"}, {"谭咏麟", "譚詠麟"}, {"杨千嬅", "楊千嬅"},
        {"陈慧娴", "陳慧嫻"}, {"许巍", "許巍"}, {"赵雷", "趙雷"},
        {"张韶涵", "張韶涵"}, {"梁静茹", "梁靜茹"}, {"蔡依林", "蔡依琳"},
        {"是七叔呢", "七叔"}, {"是二智呀", "你的二智呀"},
    };
    for (size_t i = 0; i < sizeof(aliases) / sizeof(aliases[0]); i++) {
        for (int j = 0; j < 2; j++) {
            const char *other = aliases[i][1-j];
            if (!strcmp(artist, aliases[i][j]) && (size_t)(end - s) == strlen(other) &&
                !memcmp(s, other, end - s)) return 1;
        }
    }
    return 0;
}

static const char *const credit_separators[] = {" - ", "-", "–", "—", "：", ":", "｜", "|", "·", " // ", "_"};

static int artist_title_pair(const char *raw, const char *artist, const char *title) {
    const char *limit = raw + strlen(raw);
    const char *base = skip_leading_tags(raw, limit);
    for (size_t i = 0; i < sizeof(credit_separators) / sizeof(credit_separators[0]); i++) {
        const char *sep = credit_separators[i];
        size_t n = strlen(sep);
        for (const char *p = base; (p = strstr(p, sep)); p += n) {
            if ((credit_matches(base, p, artist) && segment_matches(p+n, limit, title)) ||
                (segment_matches(base, p, title) && credit_matches(p+n, limit, artist))) return 1;
        }
    }
    return 0;
}

static int album_title_pair(const char *raw, const char *title, char artist[161]) {
    const char *limit = raw + strlen(raw);
    for (size_t i = 0; i < sizeof(credit_separators) / sizeof(credit_separators[0]); i++) {
        const char *sep = credit_separators[i];
        const char *p = strstr(raw, sep);
        if (!p) continue;
        const char *right = p + strlen(sep), *start = raw, *end = p;
        if (segment_matches(raw, p, title)) {
            start = right;
            end = limit;
        } else if (!segment_matches(right, limit, title)) continue;
        while (start < end && *start == ' ') ++start;
        while (end > start && end[-1] == ' ') --end;
        size_t n = (size_t)(end - start);
        if (n && n < 49) {
            memcpy(artist, start, n);
            artist[n] = 0;
            return 1;
        }
    }
    return 0;
}

static int bracket_credit(const char *raw, const char *open, const char *close,
                          const char *artist) {
    if (!open || !close) return 0;
    const char *start = raw, *end = open;
    if (!strncmp(start, "【", strlen("【"))) {
        const char *tag = strstr(start, "】");
        if (tag && tag < end) {
            if (credit_matches(start + strlen("【"), tag, artist)) {
                const char *tail = tag + strlen("】");
                while (tail + 3 <= end && !memcmp(tail, "】", 3)) tail += 3;
                while (tail < end && *tail == ' ') tail++;
                if (tail == end) return 1;
            }
            start = tag + strlen("】");
            while (start + 3 <= end && !memcmp(start, "】", 3)) start += 3;
        }
    }
    while (end > start && end[-1] == ' ') end--;
    static const char *const sep[] = {"-", "–", "—", "：", ":", "｜", "|", "·"};
    for (size_t i = 0; i < sizeof(sep) / sizeof(sep[0]); i++) {
        size_t n = strlen(sep[i]);
        if ((size_t)(end - start) >= n && !memcmp(end-n, sep[i], n)) { end -= n; break; }
    }
    if (credit_matches(start, end, artist)) return 1;
    start = close + strlen("》");
    while (*start == ' ') start++;
    if (*start == '(' || !strncmp(start, "（", strlen("（"))) {
        int ascii = *start == '(';
        start += ascii ? 1 : strlen("（");
        end = strstr(start, ascii ? ")" : "）");
        return end && credit_matches(start, end, artist);
    }
    /* Also accept "《歌名》歌手「...」" / "《歌名》歌手【...】" / "《歌名》歌手 ..." */
    if (*start) {
        const char *tail = start + strlen(start);
        if (credit_matches(start, tail, artist)) return 1;
        size_t n = strlen(artist);
        if ((size_t)(tail - start) > n && !memcmp(start, artist, n)) {
            const char *after = start + n;
            if (*after == ' ' || *after == '(' || *after == '[' || *after == ',' || *after == '-' ||
                !strncmp(after, "「", 3) || !strncmp(after, "【", 3) ||
                !strncmp(after, "（", 3) || !strncmp(after, "｜", 3) || *after == '|' ||
                !strncmp(after, "，", 3) || !strncmp(after, "—", 3) || !strncmp(after, "‖", 3))
                return 1;
        }
    }
    return 0;
}

/* Search results also use 【title | 官方MV】artist. Match the entire
 * trailing credit, rather than an artist mentioned in a description. */
static const char *mv_tag(const char *start, const char *close) {
    static const char *const tags[] = {
        " | 官方MV", " | 官方mv", "｜官方MV", "｜官方mv",
    };
    if (!close) return NULL;
    while (close > start && close[-1] == ' ') close--;
    for (size_t i = 0; i < sizeof(tags) / sizeof(tags[0]); i++) {
        const size_t n = strlen(tags[i]);
        if ((size_t)(close - start) > n && !memcmp(close - n, tags[i], n))
            return close - n;
    }
    return NULL;
}

static int mv_credit(const char *start, const char *end, const char *artist) {
    while (start < end && *start == ' ') start++;
    if (credit_matches(start, end, artist)) return 1;
    /* Official MV uploads can append prose after a space following the
       performer. Keep the credit anchored immediately after the title. */
    size_t n = strlen(artist);
    return (size_t)(end - start) > n && start[n] == ' ' && credit_matches(start, start+n, artist);
}

static int is_children_topic(const char *requested) {
    return requested && (strstr(requested, "儿歌") || strstr(requested, "儿童") ||
                         strstr(requested, "童谣") || strstr(requested, "摇篮曲") ||
                         strstr(requested, "胎教") || strstr(requested, "宝宝"));
}

static int is_light_topic(const char *requested) {
    return requested && (strstr(requested, "轻音乐") || strstr(requested, "纯音乐") ||
                         strstr(requested, "钢琴") || strstr(requested, "古筝") ||
                         strstr(requested, "助眠") || strstr(requested, "睡眠") ||
                         strstr(requested, "冥想"));
}

static int is_dj_topic(const char *requested) {
    return requested && (strstr(requested, "嗨歌") || strstr(requested, "DJ") ||
                         strstr(requested, "dj") || strstr(requested, "舞曲") ||
                         strstr(requested, "电音") || strstr(requested, "蹦迪") ||
                         strstr(requested, "车载"));
}

static int child_safe(const char *lower, int allow_mix) {
    static const char *const bad[] = {
        "鬼畜", "恶搞", "恐怖", "鬼故事", "吐槽", "解说", "教学", "教程", "伴奏",
        "dj", "蹦迪", "伤感", "失恋", "分手", "酒吧", "夜店", "暗黑", "黑化",
        "诡异", "沙雕", "魔性", "循环", "reaction", "混剪", "试听", "片段",
        "盘点", "排行", "排名", "天花板", "哪一首", "几首歌", "五首歌", "十首歌",
        "都是她唱", "都是他唱", "推荐", "一口气", "为什么", "居然", "竟然", "原来", "揭秘",
        "解析", "乐评", "科普", "bgm", "冥诞", "白活", "不吱声", "阴间", "整活",
        "计算器", "唢呐", "摇滚版", "重金属", "电音版", "恐怖版", "病娇", "健身舞", "广场舞", NULL
    };
    static const char *const mix_only[] = {
        "串烧", "合集", "1小时", "一小时", "30分钟", "半小时", "连播", "精选集",
        "100首", "50首", "30首", "20首", "10首", "联唱", "连唱", NULL
    };
    for (int i = 0; bad[i]; i++) if (strstr(lower, bad[i])) return 0;
    if (!allow_mix) {
        for (int i = 0; mix_only[i]; i++) if (strstr(lower, mix_only[i])) return 0;
    }
    return 1;
}

static int contains_ascii_word(const char *lower, const char *word) {
    if (!lower || !word || !*word) return 0;
    size_t wlen = strlen(word);
    for (const char *p = lower; (p = strstr(p, word)) != NULL; p += wlen) {
        int left_ok = (p == lower) || !((unsigned char)p[-1] >= 'a' && (unsigned char)p[-1] <= 'z');
        int right_ok = !((unsigned char)p[wlen] >= 'a' && (unsigned char)p[wlen] <= 'z');
        if (left_ok && right_ok) return 1;
    }
    return 0;
}

static int wants_live_request(const char *requested) {
    if (!requested || !*requested) return 0;
    char low[256];
    size_t n = strlen(requested);
    if (n >= sizeof(low)) n = sizeof(low) - 1;
    for (size_t i = 0; i < n; i++) low[i] = (char)tolower((unsigned char)requested[i]);
    low[n] = 0;
    static const char *const live_req[] = {
        "现场", "現場", "演唱会", "演唱會", "巡演", "音乐节", "音樂節",
        "音乐会", "音樂會", "不插电", "不插電", "concert", "unplugged", "livehouse", NULL
    };
    for (int i = 0; live_req[i]; i++) if (strstr(low, live_req[i])) return 1;
    return contains_ascii_word(low, "live");
}

static int wants_cover_request(const char *requested) {
    if (!requested || !*requested) return 0;
    char low[256];
    size_t n = strlen(requested);
    if (n >= sizeof(low)) n = sizeof(low) - 1;
    for (size_t i = 0; i < n; i++) low[i] = (char)tolower((unsigned char)requested[i]);
    low[n] = 0;
    return strstr(low, "翻唱") != NULL || strstr(low, "弹唱") != NULL ||
           strstr(low, "彈唱") != NULL || contains_ascii_word(low, "cover");
}

static int is_live_or_stage(const char *lower) {
    static const char *const live_kw[] = {
        "现场", "現場", "演唱会", "演唱會", "巡演", "巡回", "巡迴",
        "音乐会", "音樂會", "音乐节", "音樂節", "concert",
        "直拍", "饭拍", "飯拍", "舞台", "舞臺",
        "清唱", "大合唱", "万人合唱", "全场合唱", "全场大合唱",
        "不插电", "不插電", "unplugged", "acoustic",
        "路演", "街头", "街頭", "livehouse", "live house",
        "晚会", "晚會", "跨年", "春晚", "音乐现场", "音樂現場",
        "我是歌手", "天赐的声音", "声生不息", "好声音", "综艺", NULL
    };
    for (int i = 0; live_kw[i]; i++) if (strstr(lower, live_kw[i])) return 1;
    return contains_ascii_word(lower, "live");
}

static int is_live_tag(const char *tags_lower) {
    if (!tags_lower || !*tags_lower) return 0;
    static const char *const live_tags[] = {
        "音乐现场", "音樂現場", "演唱会", "演唱會", "现场版", "現場版",
        "演唱会现场", "巡演", "巡回演唱会", "直拍", "饭拍", "飯拍",
        "音乐节", "音樂節", "live现场", "大合唱", "跨年晚会", "春晚",
        "不插电", "livehouse", "路演", "翻唱", "ai翻唱", NULL
    };
    for (int i = 0; live_tags[i]; i++) if (strstr(tags_lower, live_tags[i])) return 1;
    return 0;
}

static int is_cover_or_amateur(const char *lower, int allow_dj) {
    static const char *const cover_kw[] = {
        "翻唱", "弹唱", "彈唱", "ktv版", "消音",
        "降调", "升调", "变速", "加速版", "减速版", "慢放", "nightcore", "slowed",
        "3d环绕", "8d环绕", "环绕音", "低音炮", "重低音",
        "吉他版", "唢呐版", "二胡版", "口琴版",
        "指弹", "尤克里里", "改编", "改編", "魔改",
        "ai翻唱", "ai演唱", "ai版", "ai合成", NULL
    };
    for (int i = 0; cover_kw[i]; i++) if (strstr(lower, cover_kw[i])) return 1;
    if (!allow_dj && (strstr(lower, "dj版") || strstr(lower, "舞曲版"))) return 1;
    return contains_ascii_word(lower, "cover");
}

static int studio_for_mode(const char *t, const char *mode, const char *requested) {
    int is_theme = !strcmp(mode, "theme");
    if (!wants_live_request(requested) && is_live_or_stage(t)) return 0;
    if (is_theme && is_children_topic(requested))
        return child_safe(t, 1);
    int light = is_theme && is_light_topic(requested);
    int dj = is_theme && is_dj_topic(requested);
    static const char *const common[] = {
        "试听", "試聽", "片段", "剪辑", "剪輯", "教程", "教学", "解说",
        "reaction", "混剪", "循环", "伴奏", "盘点", "天花板", "哪一首",
        "几首歌", "五首歌", "十首歌",
        "乐评", "科普", "揭秘", "解析", "一口气", "3种", "种乐队",
        "为什么", "竟然", "居然", "推荐一部", "bgm", "鬼畜", "恶搞", "吐槽", NULL
    };
    static const char *const mix_kw[] = {
        "合集", "串烧", "1小时", "一小时", "30分钟", "半小时", "连播", "精选集",
        "100首", "50首", "30首", "20首", "10首", "联唱", "连唱", NULL
    };
    for (int i = 0; common[i]; i++) if (strstr(t, common[i])) return 0;
    if (!is_theme) {
        for (int i = 0; mix_kw[i]; i++) if (strstr(t, mix_kw[i])) return 0;
    }
    if (!light) {
        if (strstr(t, "钢琴版") || strstr(t, "鋼琴版")) return 0;
    }
    if (!dj) {
        if (strstr(t, "remix")) return 0;
    }
    int allow_cover = wants_cover_request(requested) ||
                      (!strcmp(mode, "theme") && requested &&
                       (strstr(requested, "戏曲") || strstr(requested, "京剧") || strstr(requested, "黄梅戏")));
    if (!allow_cover && is_cover_or_amateur(t, dj)) return 0;
    return 1;
}

static int studio(const char *t) {
    return studio_for_mode(t, "song", "");
}

static int any_kw(const char *text, const char *const *kws) {
    for (int i = 0; kws[i]; i++) if (strstr(text, kws[i])) return 1;
    return 0;
}

static int seconds(const char *s) {
    char *end;
    if (!isdigit((unsigned char)*s)) return 0;
    long min = strtol(s, &end, 10);
    if (*end != ':' || !isdigit((unsigned char)end[1]) || min > 180) return 0;
    long sec = strtol(end + 1, &end, 10);
    if (*end || sec > 59) return 0;
    return (int)(min * 60 + sec);
}

static int topic(const char *requested, const char *text) {
    if (!requested || !*requested || !text || !*text) return 0;
    if (is_children_topic(requested)) {
        static const char *const kw[] = {
            "儿歌", "兒歌", "儿童", "兒童", "宝宝", "寶寶", "童谣", "童謠", "亲子", "早教",
            "摇篮曲", "胎教", "幼儿", "贝瓦", "宝宝巴士", "小星星", "两只老虎", "数鸭子",
            "拔萝卜", "小兔子乖乖", "虫儿飞", "找朋友", "粉刷匠", "葫芦娃", "黑猫警长",
            "小红帽", "卖报歌", "小燕子", "小毛驴", "蓝精灵", "大头儿子", "蜗牛与黄鹂鸟",
            "听我说谢谢你", "挖呀挖", "花园种花", "采蘑菇", "捉泥鳅", "上学歌", "健康歌",
            "字母歌", "泥娃娃", "娃哈哈", "小跳蛙", "勇气大爆发", "小白兔", NULL
        };
        return any_kw(text, kw);
    }
    if (is_light_topic(requested)) {
        static const char *const kw[] = {
            "轻音乐", "輕音樂", "纯音乐", "純音樂", "钢琴", "鋼琴", "古筝", "古箏",
            "小提琴", "大提琴", "笛子", "二胡", "助眠", "睡眠", "睡前", "催眠",
            "冥想", "放松", "班得瑞", "久石让", "宫崎骏", "理查德", "神秘园", "治愈纯音", NULL
        };
        return any_kw(text, kw);
    }
    if (strstr(requested, "粤语") || strstr(requested, "广东") || strstr(requested, "港乐")) {
        static const char *const kw[] = {
            "粤语", "粵語", "广东歌", "廣東歌", "港乐", "港樂", "香港", "Beyond", "beyond",
            "陈奕迅", "张学友", "刘德华", "谭咏麟", "王菲", "容祖儿", "陈慧娴", "李克勤",
            "杨千嬅", "林子祥", "张国荣", "梅艳芳", "许冠杰", "郑秀文", "周慧敏", "林忆莲", "陈百强", NULL
        };
        return any_kw(text, kw);
    }
    if (!strcmp(requested, "影视歌曲") || !strcmp(requested, "电影歌曲") || !strcmp(requested, "电视剧歌曲") ||
        !strcmp(requested, "影视金曲") || !strcmp(requested, "动漫歌曲")) {
        static const char *const kw[] = {
            "影视", "影視", "电影", "電影", "电视剧", "電視劇", "主题曲", "主題曲",
            "插曲", "片尾曲", "片头曲", "原声", "原聲", "OST", "ost", "动漫", "国漫", "动画", NULL
        };
        return any_kw(text, kw);
    }
    if (strstr(requested, "经典老歌") || strstr(requested, "怀旧")) {
        static const char *const kw[] = {
            "经典", "經典", "老歌", "怀旧", "懷舊", "金曲", "80后", "90后", "港台",
            "回忆", "年代", "华语经典", "经典歌曲", NULL
        };
        return any_kw(text, kw);
    }
    if (strstr(requested, "流行")) {
        static const char *const kw[] = {
            "华语流行", "流行歌曲", "流行金曲", "华语金曲", "华语热门", "华语新歌",
            "周杰伦", "林俊杰", "陈奕迅", "邓紫棋", "薛之谦", "毛不易", "李荣浩",
            "周深", "张杰", "汪苏泷", "许嵩", "陶喆", "王力宏", "孙燕姿", "梁静茹", "蔡依林", NULL
        };
        return any_kw(text, kw);
    }
    if (strstr(requested, "摇滚")) {
        static const char *const kw[] = {
            "摇滚", "搖滾", "rock", "Rock", "乐队", "樂隊", "Beyond", "beyond", "窦唯", "崔健",
            "黑豹", "唐朝", "许巍", "汪峰", "朴树", "痛仰", "万能青年旅店", "新裤子", "伍佰",
            "信乐团", "逃跑计划", "五月天", "回春丹", "二手玫瑰", "草东", "重金属", "朋克", NULL
        };
        return any_kw(text, kw);
    }
    if (strstr(requested, "民谣")) {
        static const char *const kw[] = {
            "民谣", "民謠", "校园民谣", "吉他", "赵雷", "陈粒", "房东的猫", "宋冬野", "马頔",
            "好妹妹", "老狼", "朴树", "毛不易", "谢春花", "花粥", "焦迈奇", "鹿先森", "成都", "南山南", NULL
        };
        return any_kw(text, kw);
    }
    if (strstr(requested, "古风") || strstr(requested, "国风") || strstr(requested, "中国风")) {
        static const char *const kw[] = {
            "古风", "古風", "国风", "國風", "中国风", "中國風", "戏腔", "戲腔", "古装", "仙侠",
            "河图", "银临", "双笙", "等什么君", "李玉刚", "周深", "许嵩", "司南", "音频怪物",
            "红昭愿", "赤伶", "牵丝戏", "探窗", "清明上河图", NULL
        };
        return any_kw(text, kw);
    }
    if (strstr(requested, "英文") || strstr(requested, "欧美")) {
        static const char *const kw[] = {
            "英文", "英语", "欧美", "歐美", "外文", "English", "english", "Taylor", "Adele",
            "Justin", "Ed Sheeran", "Bruno Mars", "Maroon", "Coldplay", "Alan Walker",
            "Charlie Puth", "Avril", "Westlife", "Linkin Park", "Michael Jackson", "Lady Gaga",
            "Rihanna", "Billie Eilish", "Official", "official", NULL
        };
        return any_kw(text, kw);
    }
    if (strstr(requested, "说唱") || strstr(requested, "嘻哈")) {
        static const char *const kw[] = {
            "说唱", "說唱", "嘻哈", "饶舌", "饒舌", "rap", "Rap", "RAP", "hiphop", "HipHop",
            "GAI", "热狗", "顽童", "法老", "艾热", "派克特", "马思唯", "弹壳", "宝石Gem", "王以太", "早安", "盛宇", NULL
        };
        return any_kw(text, kw);
    }
    if (is_dj_topic(requested)) {
        static const char *const kw[] = {
            "嗨歌", "高燃", "热血", "劲爆", "DJ", "dj", "电音", "電音", "舞曲", "蹦迪", "车载", "动感", "EDM", "edm", NULL
        };
        return any_kw(text, kw);
    }
    if (strstr(requested, "爵士") || strstr(requested, "蓝调")) {
        static const char *const kw[] = {
            "爵士", "jazz", "Jazz", "蓝调", "藍調", "布鲁斯", "Blues", "blues", "咖啡厅", "R&B", "r&b", "Bossa", "萨克斯", NULL
        };
        return any_kw(text, kw);
    }
    if (strstr(requested, "伤感") || strstr(requested, "情歌")) {
        static const char *const kw[] = {
            "伤感", "傷感", "情歌", "抒情", "苦情", "失恋", "催泪", "温柔", "深情", "治愈系", NULL
        };
        return any_kw(text, kw);
    }
    if (strstr(requested, "治愈") || strstr(requested, "励志")) {
        static const char *const kw[] = {
            "治愈", "治癒", "励志", "勵志", "阳光", "正能量", "温暖", "青春", "梦想", "奔跑", "加油", NULL
        };
        return any_kw(text, kw);
    }
    if (strstr(requested, "广场舞") || strstr(requested, "草原")) {
        static const char *const kw[] = {
            "广场舞", "廣場舞", "草原", "凤凰传奇", "玖月奇迹", "乌兰图雅", "降央卓玛", "刀郎", "云朵", "民族舞", NULL
        };
        return any_kw(text, kw);
    }
    if (strstr(requested, "红歌") || strstr(requested, "民歌")) {
        static const char *const kw[] = {
            "红歌", "紅歌", "民歌", "爱国", "军歌", "红色", "歌唱祖国", "我和我的祖国", "映山红", "茉莉花", "好日子", "青藏高原", NULL
        };
        return any_kw(text, kw);
    }
    if (strstr(requested, "热门") || strstr(requested, "热歌") || strstr(requested, "最火") ||
        strstr(requested, "神曲") || strstr(requested, "新歌") || strstr(requested, "好听") ||
        strstr(requested, "榜单") || strstr(requested, "排行") || strstr(requested, "金曲")) {
        if (strstr(text, "儿歌") || strstr(text, "儿童")) return 0;
        static const char *const kw[] = {
            "热门", "热歌", "爆火", "神曲", "金曲", "流行", "抖音", "新歌", "华语", "KTV", "ktv",
            "官方MV", "官方mv", "Official", "official", "原版", "单曲", "经典", "周杰伦", "林俊杰",
            "陈奕迅", "邓紫棋", "薛之谦", "毛不易", "周深", "李荣浩", "汪苏泷", "张杰", "告五人",
            "任然", "井胧", "王心凌", "五月天", "凤凰传奇", "许嵩", "赵雷", "许巍", "伍佰", NULL
        };
        return any_kw(text, kw);
    }
    if (strstr(requested, "车载") || strstr(requested, "开车") || strstr(requested, "自驾")) {
        static const char *const kw[] = {
            "车载", "开车", "自驾", "兜风", "公路", "劲爆", "动感", "嗨歌", "DJ", "dj",
            "流行", "经典", "金曲", "MV", "mv", "原版", "单曲", NULL
        };
        return any_kw(text, kw);
    }
    if (strstr(requested, "运动") || strstr(requested, "健身") || strstr(requested, "跑步")) {
        static const char *const kw[] = {
            "运动", "健身", "跑步", "燃脂", "高燃", "热血", "劲爆", "战歌", "电音",
            "摇滚", "动感", "燃", "BGM", "bgm", "踩点", "节拍", NULL
        };
        return any_kw(text, kw);
    }
    if (strstr(requested, "欢快") || strstr(requested, "轻松") || strstr(requested, "甜歌")) {
        static const char *const kw[] = {
            "欢快", "开心", "快乐", "轻松", "甜歌", "甜蜜", "浪漫", "告白", "恋爱", "夏日",
            "治愈", "温暖", "轻快", "下午茶", "学习", "专注", "舒缓", "纯音乐", "民谣", "情歌", NULL
        };
        return any_kw(text, kw);
    }
    if (strstr(requested, "日韩") || strstr(requested, "日文") || strstr(requested, "日语") ||
        strstr(requested, "韩文") || strstr(requested, "韩语") || strstr(requested, "二次元")) {
        static const char *const kw[] = {
            "日文", "日语", "日本", "动漫", "二次元", "ACG", "acg", "OP", "ED", "韩文", "韩语",
            "韩国", "KPOP", "kpop", "K-POP", "JPOP", "jpop", "米津玄师", "久石让", "RADWIMPS",
            "YOASOBI", "BLACKPINK", "BTS", "IU", "BIGBANG", "Official", "official", "MV", NULL
        };
        return any_kw(text, kw);
    }
    if (strstr(requested, "闽南") || strstr(requested, "台语")) {
        static const char *const kw[] = {
            "闽南语", "閩南語", "闽南歌", "台语", "台語", "台湾", "爱拼才会赢", "浪子回头",
            "世界第一等", "欢喜就好", "茄子蛋", "伍佰", "叶启田", "江蕙", "陈雷", "黄乙玲", "翁立友", NULL
        };
        return any_kw(text, kw);
    }
    if (strstr(requested, "戏曲") || strstr(requested, "京剧") || strstr(requested, "黄梅戏") ||
        strstr(requested, "越剧") || strstr(requested, "豫剧")) {
        static const char *const kw[] = {
            "戏曲", "戲曲", "京剧", "京劇", "黄梅戏", "黃梅戲", "越剧", "越劇", "豫剧", "豫劇",
            "评剧", "秦腔", "昆曲", "花鼓戏", "粤剧", "选段", "唱段", "名段", NULL
        };
        return any_kw(text, kw);
    }
    if (strstr(requested, "抖音"))
        return strstr(text, "抖音热歌") || strstr(text, "抖音热曲") || strstr(text, "抖音热门") ||
               strstr(text, "抖音神曲") || strstr(text, "抖音爆款");
    const char *kind = strstr(requested, "主题曲");
    if (!kind) kind = strstr(requested, "插曲");
    if (kind) {
        const char *start = requested, *end = kind;
        if (!strncmp(start, "电视剧", strlen("电视剧"))) start += strlen("电视剧");
        else if (!strncmp(start, "电影", strlen("电影"))) start += strlen("电影");
        if (end - start > (ptrdiff_t)strlen("的") && !memcmp(end - strlen("的"), "的", strlen("的"))) end -= strlen("的");
        if (end <= start || (size_t)(end - start) >= 128) return 0;
        char work[128];
        memcpy(work, start, end-start);
        work[end-start] = 0;
        return strstr(text, work) && (strstr(text, kind) ||
               (!strcmp(kind, "主题曲") && (strstr(text, "片头曲") || strstr(text, "片尾曲"))));
    }
    return *requested && strstr(text, requested);
}

static void mixed_credit(const char *raw, const char *open, const char *close, char owner[161]) {
    if (!open || !close) return;
    const char *start = raw, *end = open;
    const char *after = close + strlen("》");
    while (*after == ' ') ++after;
    if (*after == '(' || !strncmp(after, "（", strlen("（"))) {
        start = after + (*after == '(' ? 1 : strlen("（"));
        end = strstr(start, *after == '(' ? ")" : "）");
        if (!end) return;
    } else if (!strncmp(start, "【", strlen("【"))) {
        const char *tag = strstr(start, "】");
        if (tag && tag < end) start = tag + strlen("】");
    }
    while (start < end && *start == ' ') ++start;
    const char *const prefixes[] = {"这才是","這才是","原唱：","演唱："};
    for (size_t i=0; i<sizeof(prefixes)/sizeof(*prefixes); ++i) {
        size_t prefix = strlen(prefixes[i]);
        if ((size_t)(end-start) >= prefix && !memcmp(start,prefixes[i],prefix)) {
            start += prefix;
            while (start < end && *start == ' ') ++start;
            break;
        }
    }
    while (end > start && (end[-1] == ' ' || end[-1] == '-' || end[-1] == ':')) --end;
    const size_t new_song = strlen("新歌");
    if ((size_t)(end-start) > new_song && !memcmp(end-new_song,"新歌",new_song)) end -= new_song;
    size_t length = (size_t)(end - start);
    if (!length || length > 48) return;
    memcpy(owner, start, length);
    owner[length] = 0;
    const char *const non_credit[] = {"抖音","热门","官方","原版","歌曲","音乐","经典","推荐","完整版","高音质"};
    for (size_t i=0; i<sizeof(non_credit)/sizeof(*non_credit); ++i)
        if (strstr(owner,non_credit[i])) { *owner=0; break; }
}

static int album_credit(const char *raw, const char *open, const char *close, const char *artist) {
    if (bracket_credit(raw, open, close, artist)) return 1;
    if (!strncmp(raw, "【", strlen("【"))) {
        const char *tag = strstr(raw, "】");
        if (tag && tag < open) raw = tag + strlen("】");
    }
    while (raw < open && *raw == ' ') ++raw;
    size_t n = strlen(artist);
    if ((size_t)(open - raw) <= n || !credit_matches(raw, raw + n, artist)) return 0;
    raw += n;
    while (raw < open && *raw == ' ') ++raw;
    while (raw < open && isdigit((unsigned char)*raw)) ++raw;
    if (!strncmp(raw, "年", strlen("年"))) raw += strlen("年");
    if (!strncmp(raw, "专辑", strlen("专辑"))) return 1;
    const char *edition = strstr(raw, "张专辑");
    return !strncmp(raw, "第", strlen("第")) && edition && edition < open;
}

static int story_safe(const char *t) {
    static const char *const bad[] = {
        "恐怖", "鬼故事", "灵异", "惊悚", "悬疑", "血腥", "凶杀", "鬼畜", "恶搞", "吐槽",
        "沙雕", "冥诞", "阴间", "暗黑", "黑化", "诡异", "1小时", "一小时", "2小时", "两小时",
        "3小时", "三小时", "合集", "合辑", "100个", "50个", "30个", "20个", "全集", "连播",
        "串烧", "dj", "蹦迪", "伴奏", "纯音乐", "王者荣耀", "和平精英", "我的世界", "蛋仔",
        "广告", "带货", "开箱", "测评", "解说电影", "教程", "教学", "失恋", "分手", "酒吧", "夜店", NULL
    };
    for (int i = 0; bad[i]; i++) if (strstr(t, bad[i])) return 0;
    return 1;
}

static int story_topic(const char *requested, const char *text) {
    if (!requested || !*requested || !text || !*text) return 0;
    if (strstr(requested, "成语")) {
        static const char *const kw[] = { "成语", "成語", "典故", "故事", NULL };
        return any_kw(text, kw);
    }
    if (strstr(requested, "寓言")) {
        static const char *const kw[] = { "寓言", "伊索", "故事", "哲理", NULL };
        return any_kw(text, kw);
    }
    if (strstr(requested, "童话")) {
        static const char *const kw[] = { "童话", "童話", "安徒生", "格林", "公主", "王子", "故事", NULL };
        return any_kw(text, kw);
    }
    if (strstr(requested, "睡前")) {
        static const char *const kw[] = { "睡前", "晚安", "哄睡", "故事", "绘本", "童话", "宝宝", "儿童", NULL };
        return any_kw(text, kw);
    }
    if (strstr(requested, "神话")) {
        static const char *const kw[] = { "神话", "神話", "盘古", "女娲", "哪吒", "后羿", "嫦娥", "精卫", "夸父", "故事", NULL };
        return any_kw(text, kw);
    }
    if (strstr(requested, "西游")) {
        static const char *const kw[] = { "西游", "悟空", "美猴王", "八戒", "唐僧", "白骨精", "大闹天宫", "三借芭蕉扇", NULL };
        return any_kw(text, kw);
    }
    if (strstr(requested, "三国")) {
        static const char *const kw[] = { "三国", "三國", "诸葛亮", "刘备", "关羽", "张飞", "曹操", "赤壁", "草船借箭", "空城计", NULL };
        return any_kw(text, kw);
    }
    if (strstr(requested, "历史")) {
        static const char *const kw[] = { "历史", "歷史", "古代", "名人", "上下五千年", "朝代", "皇帝", "将军", "故事", NULL };
        return any_kw(text, kw);
    }
    if (strstr(requested, "科普")) {
        static const char *const kw[] = { "科普", "为什么", "科学", "百科", "宇宙", "太空", "地球", "自然", "海洋", "奥秘", NULL };
        return any_kw(text, kw);
    }
    if (strstr(requested, "恐龙")) {
        static const char *const kw[] = { "恐龙", "恐龍", "霸王龙", "三角龙", "翼龙", "剑龙", "侏罗纪", NULL };
        return any_kw(text, kw);
    }
    if (strstr(requested, "动物")) {
        static const char *const kw[] = { "动物", "小猪", "小兔", "小熊", "小猴", "小猫", "小狗", "狮子", "老虎", "森林", "蚂蚁", "青蛙", "狐狸", "故事", NULL };
        return any_kw(text, kw);
    }
    if (strstr(requested, "绘本")) {
        static const char *const kw[] = { "绘本", "繪本", "图画书", "故事", "早教", "启蒙", "宝宝", NULL };
        return any_kw(text, kw);
    }
    if (strstr(requested, "习惯")) {
        static const char *const kw[] = { "习惯", "情商", "礼貌", "安全", "刷牙", "洗手", "勇敢", "分享", "挑食", "独立", "故事", NULL };
        return any_kw(text, kw);
    }
    if (strstr(requested, "民间")) {
        static const char *const kw[] = { "民间", "传统", "年兽", "十二生肖", "节日", "端午", "中秋", "春节", "故事", NULL };
        return any_kw(text, kw);
    }
    if (strstr(requested, "探险") || strstr(requested, "冒险") || strstr(requested, "侦探")) {
        static const char *const kw[] = { "探险", "冒险", "侦探", "奇幻", "魔法", "破案", "森林", "寻宝", "故事", NULL };
        return any_kw(text, kw);
    }
    if (strstr(requested, "诗词") || strstr(requested, "国学")) {
        static const char *const kw[] = { "古诗", "唐诗", "诗词", "国学", "三字经", "弟子规", "论语", "诗人", "李白", "杜甫", "故事", NULL };
        return any_kw(text, kw);
    }
    if (strstr(requested, "名著")) {
        static const char *const kw[] = { "名著", "水浒", "红楼梦", "一千零一夜", "木偶奇遇记", "绿野仙踪", "小王子", "鲁滨逊", "故事", NULL };
        return any_kw(text, kw);
    }
    static const char *const gen[] = {
        "故事", "童话", "绘本", "寓言", "成语", "睡前", "儿童", "宝宝", "凯叔", "米小圈", "贝瓦", "宝宝巴士", NULL
    };
    return any_kw(text, gen);
}

static int track(int obj, const char *mode, const char *requested, const char *artist,
                 struct track *out) {
    char raw[768], lower[768], id[13], temp[64], title[161] = "", owner[161] = "";
    int ms;
    if (xz_json_get_string(&doc, obj, "bvid", id, sizeof(id)) ||
        strlen(id) != 12 || strncmp(id, "BV", 2)) return 0;
    for (const char *p = id + 2; *p; p++) if (!isalnum((unsigned char)*p)) return 0;
    if (xz_json_get_string(&doc, obj, "typename", temp, sizeof(temp))) return 0;
    int is_story_mode = !strcmp(mode, "story") || !strcmp(mode, "story-cat");
    if (is_story_mode) {
        static const char *const story_types[] = {
            "儿童", "少儿", "亲子", "动画", "动画综合", "国创相关", "日常", "人文历史",
            "科学科普", "校园学习", "社科·法律·心理", "有声书", "电台", "音乐综合",
            "MV", "动物圈", "知识", "野生技术协会", "综合", "短片·手书", "搞笑", "社科人文", NULL
        };
        int st_ok = 0;
        for (int i = 0; story_types[i]; i++) if (!strcmp(temp, story_types[i])) { st_ok = 1; break; }
        if (!st_ok) return 0;
        if (xz_json_get_string(&doc, obj, "duration", temp, sizeof(temp))) return 0;
        ms = seconds(temp) * 1000;
        if (ms < 45000 || ms > 1500000) return 0;
        if (xz_json_get_string(&doc, obj, "title", raw, sizeof(raw))) return 0;
        clean(raw);
        size_t r = strlen(raw);
        for (size_t i = 0; i <= r; i++) lower[i] = (char)tolower((unsigned char)raw[i]);
        if (!story_safe(lower)) return 0;
        char tags[1024] = "";
        if (xz_json_get_string(&doc, obj, "tag", tags, sizeof(tags))) *tags = 0;
        if (!strcmp(mode, "story")) {
            if (!requested || !*requested || !strstr(raw, requested)) return 0;
        } else {
            if (!story_topic(requested, raw) && !story_topic(requested, tags)) return 0;
        }
        /* Clean display title: prefer 《...》 if reasonable, otherwise cleaned raw */
        const char *open = strstr(raw, "《");
        const char *close = open ? strstr(open + strlen("《"), "》") : NULL;
        if (open && close && close > open + strlen("《") && (size_t)(close - open - strlen("《")) < sizeof(title)) {
            size_t len = (size_t)(close - open - strlen("《"));
            memcpy(title, open + strlen("《"), len);
            title[len] = 0;
        } else {
            const char *s = skip_leading_tags(raw, raw + r);
            const char *e = raw + r;
            const char *bar = strstr(s, "｜");
            if (!bar) bar = strchr(s, '|');
            if (!bar) bar = strchr(s, '#');
            if (bar && bar > s + 6) e = bar;
            while (e > s && e[-1] == ' ') e--;
            size_t len = (size_t)(e - s);
            if (len >= sizeof(title)) len = sizeof(title) - 1;
            /* Avoid cutting a multi-byte UTF-8 char */
            while (len > 0 && ((unsigned char)s[len] & 0xC0) == 0x80) len--;
            memcpy(title, s, len);
            title[len] = 0;
        }
        if (!*title) snprintf(title, sizeof(title), "%s", requested && *requested ? requested : "儿童故事");
        if (xz_json_get_string(&doc, obj, "author", owner, sizeof(owner))) *owner = 0;
        clean(owner);
        if (!*owner) strcpy(owner, "-");
        strcpy(out->id, id);
        strcpy(out->title, title);
        strcpy(out->artist, owner);
        out->ms = ms;
        int kid_brand = strstr(raw, "凯叔") || strstr(raw, "米小圈") || strstr(raw, "宝宝巴士") ||
                        strstr(raw, "贝瓦") || strstr(raw, "口袋故事") || strstr(raw, "睡前故事") ||
                        strstr(raw, "儿童故事") || strstr(owner, "凯叔") || strstr(owner, "宝宝巴士");
        out->rank = kid_brand ? 0 : 1;
        out->heat = 0;
        if (xz_json_get_int(&doc, obj, "play", &out->heat) || out->heat < 0) out->heat = 0;
        return 1;
    }
    int want_live = wants_live_request(requested);
    int mv_category = !strcmp(temp, "MV");
    int cover_or_radio = !strcmp(temp, "翻唱") || !strcmp(temp, "电台");
    int type_ok = mv_category || !strcmp(temp, "音乐综合") ||
                  !strcmp(temp, "原创音乐") ||
                  (want_live && !strcmp(temp, "音乐现场")) ||
                  (!strcmp(mode, "song") && artist && *artist && cover_or_radio);
    if (!type_ok && !strcmp(mode, "theme")) {
        if (!strcmp(temp, "演奏") || !strcmp(temp, "说唱") ||
            !strcmp(temp, "电台") || !strcmp(temp, "综合") ||
            !strcmp(temp, "运动") || !strcmp(temp, "健身") ||
            !strcmp(temp, "舞蹈") || !strcmp(temp, "翻唱") ||
            !strcmp(temp, "音乐选集"))
            type_ok = 1;
        else if (is_children_topic(requested) &&
                 (!strcmp(temp, "儿童") || !strcmp(temp, "少儿") || !strcmp(temp, "亲子") ||
                  !strcmp(temp, "动画") || !strcmp(temp, "国创相关") || !strcmp(temp, "翻唱")))
            type_ok = 1;
        else if ((strstr(requested, "戏曲") || strstr(requested, "京剧") || strstr(requested, "黄梅戏")) &&
                 (!strcmp(temp, "传统") || !strcmp(temp, "人文历史") || !strcmp(temp, "戏曲") || !strcmp(temp, "翻唱")))
            type_ok = 1;
        else if (strstr(requested, "日韩") && (!strcmp(temp, "动画") || !strcmp(temp, "综合")))
            type_ok = 1;
    }
    if (!type_ok) return 0;
    if (xz_json_get_string(&doc, obj, "duration", temp, sizeof(temp))) return 0;
    ms = seconds(temp) * 1000;
    if (xz_json_get_string(&doc, obj, "title", raw, sizeof(raw))) return 0;
    clean(raw);
    size_t r = strlen(raw);
    for (size_t i = 0; i <= r; i++) lower[i] = (char)tolower((unsigned char)raw[i]);
    if (!studio_for_mode(lower, mode, requested)) return 0;
    char tags[1024] = "", tags_lower[1024] = "";
    if (xz_json_get_string(&doc, obj, "tag", tags, sizeof(tags))) *tags = 0;
    int unlabelled = 0;
    const char *display_title = requested;
    char base_title[sizeof(title)];
    if (!strcmp(mode, "song") || !strcmp(mode, "search")) {
        const char *const *language = song_language_request(requested, base_title, sizeof(base_title));
        if (language) {
            if (!song_language_in(language, raw) && !song_language_in(language, tags)) {
                if (!*artist || !song_can_use_unlabelled(language, raw, tags)) return 0;
                unlabelled = 1;
                display_title = base_title;
            }
            requested = base_title;
        }
    }
    if (*tags && !want_live) {
        size_t tn = strlen(tags);
        for (size_t i = 0; i <= tn; i++) tags_lower[i] = (char)tolower((unsigned char)tags[i]);
        if (is_live_tag(tags_lower)) return 0;
    }

    const char *open = strstr(raw, "《");
    if (!strcmp(mode, "album")) {
        /* Search tags alone can name other albums by the same performer. */
        if (ms <= 480000) return 0;
        const char *close = open ? strstr(open, "》") : NULL;
        int named = close && segment_matches(open + strlen("《"), close, requested);
        if (*artist) {
            if (!artist_title_pair(raw, artist, requested) &&
                !(named && album_credit(raw, open, close, artist))) return 0;
        } else if (!named && !album_title_pair(raw, requested, owner) &&
                   !segment_matches(raw, raw + r, requested)) return 0;
        if (!*artist && named) mixed_credit(raw, open, close, owner);
        strcpy(out->id, id);
        snprintf(out->artist, sizeof(out->artist), "%s", *artist ? artist : *owner ? owner : "-");
        return 1;
    }
    int min_ms = (!strcmp(mode, "theme") && is_children_topic(requested)) ? 45000 : 100000;
    int max_ms = !strcmp(mode, "theme") ? 2400000 : 480000;
    if (ms < min_ms || ms > max_ms) return 0;
    if (!strcmp(mode, "theme") && (strstr(requested, "主题曲") || strstr(requested, "插曲"))) {
        const char *cue = strstr(raw, "主题曲");
        if (!cue) cue = strstr(raw, "插曲");
        const char *song = cue ? strstr(cue, "《") : NULL;
        if (song) open = song;
    }
    const char *start = open, *end = NULL;
    const char *suffix = NULL;
    if (start) { start += strlen("《"); end = strstr(start, "》"); }
    else if (!strncmp(raw, "【", strlen("【"))) {
        start = raw + strlen("【");
        const char *close = strstr(start, "】");
        end = mv_tag(start, close);
        if (end) suffix = close + strlen("】");
    }
    if (start && end && end > start && (size_t)(end - start) < sizeof(title)) {
        memcpy(title, start, (size_t)(end - start));
        title[end - start] = 0;
        size_t n = strlen(title);
        while (n && title[n - 1] == ' ') title[--n] = 0;
        start = title;
        while (*start == ' ') start++;
        if (start != title) memmove(title, start, strlen(start) + 1);
    }
    int exact = !strcmp(mode, "song") || !strcmp(mode, "search");
    int artist_list = !strcmp(mode, "artist");
    int mixed = !strcmp(mode, "random") || !strcmp(mode, "chart");
    int official = (strstr(raw, "官方") && (strstr(lower, "mv") || strstr(raw, "音源") || strstr(raw, "原版") || strstr(raw, "原声"))) ||
                   strstr(raw, "录音室") || strstr(lower, "official audio") ||
                   ((mixed || artist_list) && (strstr(lower, "official music video") || strstr(lower, "official video") || strstr(lower, "official mv")));
    int original = strstr(raw, "原版") || strstr(raw, "原唱") || strstr(raw, "原声") ||
                   strstr(raw, "无损") || strstr(lower, "flac") || strstr(lower, "hi-res") ||
                   strstr(lower, "cd版") || strstr(raw, "高音质") || strstr(raw, "音源") ||
                   (exact && mv_category);
    int paired = exact && *artist && artist_title_pair(raw, artist, requested);
    if (*artist && !paired && !bracket_credit(raw, open, end, artist) &&
        !(suffix && mv_credit(suffix, raw + r, artist))) return 0;
    if (exact) {
        size_t n = strlen(requested);
        if (!n || n >= sizeof(title)) return 0;
        if (!paired && !equivalent_title(title, requested) &&
            !(*title && segment_matches(title, title + strlen(title), requested)) &&
            !equivalent_title(raw, requested)) {
            const char *sep = strchr(raw, '-');
            if (!sep || (!segment_matches(raw, sep, requested) &&
                         !segment_matches(sep + 1, raw + r, requested))) return 0;
        }
        if (strlen(display_title) >= sizeof(title)) return 0;
        strcpy(title, display_title);
    } else if (artist_list) {
        if (!*artist || !*title || !(official || original || mv_category)) return 0;
    } else {
        int themed = !strcmp(mode, "theme") || !strcmp(mode, "chart");
        if (mixed) mixed_credit(raw, open, end, owner);
        if (themed) {
            if (!topic(requested, raw) && !topic(requested, tags)) return 0;
        }
        if (!(official || original || (themed && *title) || (mixed && mv_category && *title && *owner) ||
              !strcmp(mode, "theme"))) return 0;
        if (!*title) {
            if (!*raw) return 0;
            size_t cap = r < sizeof(title) - 1 ? r : sizeof(title) - 1;
            while (cap > 0 && (((unsigned char)raw[cap] & 0xC0) == 0x80)) cap--;
            if (cap == 0) return 0;
            memcpy(title, raw, cap);
            title[cap] = 0;
        }
        if (suffix) {
            while (*suffix == ' ') suffix++;
            if (*suffix && strlen(suffix) < sizeof(owner) && !strchr(suffix, ' ')) strcpy(owner, suffix);
        }
    }
    if (*artist) {
        if (strlen(artist) >= sizeof(owner)) return 0;
        strcpy(owner, artist);
    }
    clean(owner);
    /* Use a placeholder rather than an empty TSV cell: ash collapses tabs. */
    if (!*owner) strcpy(owner, "-");
    strcpy(out->id, id);
    strcpy(out->title, title);
    strcpy(out->artist, owner);
    out->ms = ms;
    out->rank = cover_or_radio ? 2 : official ? 0 : original ? 1 : 2;
    if (unlabelled) out->rank += UNLABELLED_RANK_OFFSET;
    out->heat = 0;
    if (xz_json_get_int(&doc, obj, "play", &out->heat) || out->heat < 0) out->heat = 0;
    return 1;
}

/* Fold common punctuation and script variants for keys, not display. */
static void track_key(const char *src, char dst[161]) {
    static const char trad[] = "倫傑陳孫張學鄧麗榮東風髮發聽愛說話灣夢園過時裡裏這個還開關陽無憶長樂傷間見聲藍黃楓蘭龍號變們記誰為給簡單馬與對歲紅廣雲靜葉歸體亂畫牆親尋願遠氣線飛銀斷義覺錯顏點實舊遙懷歷樓國別離讓兩隻後歐樹車門";
    static const char simp[] = "伦杰陈孙张学邓丽荣东风发发听爱说话湾梦园过时里里这个还开关阳无忆长乐伤间见声蓝黄枫兰龙号变们记谁为给简单马与对岁红广云静叶归体乱画墙亲寻愿远气线飞银断义觉错颜点实旧遥怀历楼国别离让两只后欧树车门";
    static const char punct[] = "，。！？、：；《》【】（）·　－—…“”‘’「」";
    _Static_assert(sizeof(trad) == sizeof(simp), "parallel characters");
    while (*src) {
        unsigned char c = (unsigned char)*src;
        if (c < 128) {
            if (isalnum(c)) *dst++ = (char)tolower(c);
            src++;
        } else if ((c & 0xf0) == 0xe0 && src[1] && src[2]) {
            size_t i;
            for (i = 0; i + 2 < sizeof(punct) - 1; i += 3)
                if (!memcmp(src, punct + i, 3)) break;
            if (i + 2 >= sizeof(punct) - 1) {
                for (i = 0; i + 2 < sizeof(trad) - 1; i += 3)
                    if (!memcmp(src, trad + i, 3)) break;
                memcpy(dst, i + 2 < sizeof(trad) - 1 ? simp + i : src, 3);
                dst += 3;
            }
            src += 3;
        } else *dst++ = *src++;
    }
    *dst = 0;
}

static int duplicate(const struct track *a, const struct track *b) {
    char at[161], bt[161], aa[161], ba[161];
    if (!strcmp(a->id, b->id)) return 1;
    track_key(a->title, at); track_key(b->title, bt);
    track_key(a->artist, aa); track_key(b->artist, ba);
    return *at && !strcmp(aa, ba) && (!strcmp(at, bt) || equivalent_title(a->title, b->title));
}

static int is_mix_title_or_long(const char *title, int ms) {
    if (ms > 480000) return 1;
    if (!title || !*title) return 0;
    static const char *const mkw[] = {
        "合集", "合辑", "串烧", "连播", "联唱", "连唱", "精选集", "歌单",
        "1小时", "一小时", "两小时", "2小时", "30分钟", "分钟",
        "10首", "20首", "30首", "50首", "60首", "70首", "80首", "100首",
        "人物志", "乐评", "hopico", "HOPICO", NULL
    };
    for (int i = 0; mkw[i]; i++) if (strstr(title, mkw[i])) return 1;
    return 0;
}

static int hot_first(const void *a, const void *b) {
    const struct track *x = a, *y = b;
    int xm = is_mix_title_or_long(x->title, x->ms);
    int ym = is_mix_title_or_long(y->title, y->ms);
    if (xm != ym) return xm - ym;
    if (x->heat != y->heat) return x->heat > y->heat ? -1 : 1;
    if (x->rank != y->rank) return x->rank - y->rank;
    return strcmp(x->id, y->id);
}

static void emit(const struct track *t, int page) {
    printf("bilibili:%s\t%d\t哔哩哔哩\t%s\t%s\tfull\t", t->id, t->ms, t->title, t->artist);
    if (page) printf("\t%d\t%d", t->heat, t->rank);
    putchar('\n');
}

/* Row one has already started. Rank only the unplayed candidates. */
static int decimal(const char *s, unsigned limit, int *out) {
    unsigned n = 0;
    if (!*s) return 0;
    for (; *s; s++) {
        if (*s < '0' || *s > '9' || n > (limit - (unsigned)(*s - '0')) / 10) return 0;
        n = n * 10 + (unsigned)(*s - '0');
    }
    *out = (int)n;
    return 1;
}

static int parse_playlist_row(char *line, int page, struct track *row) {
    char *f[9];
    int nf = 1;
    f[0] = line;
    for (char *p = line; *p; p++) {
        if (*p == '\t') {
            if (nf == 9) return 1;
            *p = 0;
            f[nf++] = p + 1;
        } else if ((unsigned char)*p < 32 || *p == 127) return 1;
    }
    if (nf != (page ? 9 : 7) || strncmp(f[0], "bilibili:BV", 11) || strlen(f[0]) != 21 ||
        strspn(f[0] + 11, "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789") != 10 ||
        strcmp(f[2], "哔哩哔哩") || strcmp(f[5], "full") || *f[6] || !*f[3] || !*f[4] ||
        strlen(f[3]) >= sizeof(row->title) || strlen(f[4]) >= sizeof(row->artist)) return 1;
    if (!decimal(f[1], 7200000, &row->ms) || row->ms < 45000) return 1;
    strcpy(row->id, f[0] + 9); strcpy(row->title, f[3]); strcpy(row->artist, f[4]);
    if (nf == 9) {
        if (!decimal(f[7], 2147483647U, &row->heat)) return 1;
        if (strlen(f[8]) != 1 || *f[8] < '0' || *f[8] > '0' + MAX_TRACK_RANK) return 1;
        row->rank = *f[8] - '0';
    }
    return 0;
}

static int merge_pages(const char *seed, int paged) {
    static struct track rows[1 + PAGES * ROWS];
    char line[512];
    int n = 0, roll = 0;
    if (seed && !decimal(seed, 65535, &roll)) return 1;
    while (fgets(line, sizeof(line), stdin)) {
        if (n == 1 + PAGES * ROWS) return 1;
        char *end = strchr(line, '\n');
        if (!end) return 1;
        *end = 0;
        if (parse_playlist_row(line, paged && n != 0, &rows[n])) {
            if (n == 0) return 1;
            continue;
        }
        n++;
    }
    if (!n || ferror(stdin)) return 1;
    if (paged && !seed) qsort(rows + 1, n - 1, sizeof(rows[0]), hot_first);
    int picked = 0;
    int limit = seed ? n : QUEUE_LIMIT;
    for (int i = 0; i < n && picked < limit; i++) {
        int j;
        for (j = 0; j < picked; j++) if (duplicate(&rows[i], &rows[j])) break;
        if (j == picked) rows[picked++] = rows[i];
    }
    if (seed) {
        unsigned state = (unsigned)roll + 1;
        for (int i = picked - 1; i > 1; --i) {
            state = state * 1664525u + 1013904223u;
            int j = 1 + (int)((state >> 8) % (unsigned)i);
            struct track swap = rows[i];
            rows[i] = rows[j];
            rows[j] = swap;
        }
    }
    for (int i = 0; i < picked && i < QUEUE_LIMIT; ++i) emit(&rows[i], 0);
    return fflush(stdout) == EOF ? 1 : 0;
}

static int same_artist(const struct track *a, const struct track *b) {
    char left[161], right[161];
    track_key(a->artist, left);
    track_key(b->artist, right);
    return *left && !strcmp(left, right);
}

/* Draw without replacement from the most-played valid results. When two
 * known singers are available, bias the next entry toward a different one. */
static int mix_pages(const char *seed, const char *last, const char *protect) {
    enum { MIX_LIMIT = 16, POOL_LIMIT = 4 * ROWS, RECENT = 16 };
    static struct track rows[POOL_LIMIT];
    struct track previous[RECENT];
    char line[512], saved[RECENT * 512 + 1];
    int roll, remembered = 0, protected = 1;
    if (!decimal(seed, 65535, &roll) || strlen(last) >= sizeof(saved) ||
        (protect && !decimal(protect, RECENT, &protected))) return 1;
    strcpy(saved, last);
    for (char *entry = saved; *entry; ) {
        char *separator = strchr(entry, '\n');
        if (separator) *separator = 0;
        if (remembered < RECENT && *entry && parse_playlist_row(entry, 0, &previous[remembered]) == 0)
            remembered++;
        if (!separator) break;
        entry = separator + 1;
    }
    if (protected > remembered) protected = remembered;
    int n = 0;
    while (fgets(line, sizeof(line), stdin)) {
        if (n == POOL_LIMIT) break;
        char *end = strchr(line, '\n');
        if (!end) continue;
        *end = 0;
        if (parse_playlist_row(line, 1, &rows[n])) continue;
        n++;
    }
    if (!n || ferror(stdin)) return 1;
    int clean_n = 0;
    for (int i = 0; i < n; ++i)
        if (!is_mix_title_or_long(rows[i].title, rows[i].ms)) clean_n++;
    if (clean_n >= 3) {
        int w = 0;
        for (int i = 0; i < n; ++i)
            if (!is_mix_title_or_long(rows[i].title, rows[i].ms)) rows[w++] = rows[i];
        n = w;
    }
    qsort(rows, n, sizeof(rows[0]), hot_first);
    int count = 0;
    for (int pass = 0; pass < 2 && count == 0; ++pass) {
        int prot_lim = (pass == 0) ? protected : 0;
        for (int i = 0; i < n && count < MIX_LIMIT; ++i) {
            int j = 0;
            while (j < prot_lim && !duplicate(&rows[i], &previous[j])) ++j;
            if (j < prot_lim) continue;
            int credited = 0;
            j = 0;
            for (; j < count; ++j) {
                if (duplicate(&rows[i], &rows[j])) break;
                credited += same_artist(&rows[i], &rows[j]);
            }
            if (j == count && credited < 4) rows[count++] = rows[i];
        }
    }
    unsigned rand_state = (unsigned)roll * 2654435761u + 1013904223u;
    struct track selected = {0};
    while (count) {
        int candidates[MIX_LIMIT], size = 0;
        if (!*selected.id && remembered > protected) {
            for (int i = 0; i < count; ++i) {
                int j = protected;
                while (j < remembered && !duplicate(&rows[i], &previous[j])) ++j;
                if (j == remembered) candidates[size++] = i;
            }
        }
        if (!size) {
            for (int i = 0; i < count; ++i)
                if (!*selected.id || (!same_artist(&selected, &rows[i]) && strcmp(rows[i].artist, "-")))
                    candidates[size++] = i;
        }
        if (!size) for (int i = 0; i < count; ++i) candidates[size++] = i;
        rand_state = rand_state * 1664525u + 1013904223u;
        /* Uniform random across the quality-filtered top pool so repeated
         * category plays start with genuinely varied tracks. */
        int choice = (int)((rand_state >> 8) % (unsigned)size);
        int slot = candidates[choice];
        selected = rows[slot];
        emit(&selected, 0);
        memmove(rows + slot, rows + slot + 1, (size_t)(--count - slot) * sizeof(rows[0]));
    }
    return fflush(stdout) == EOF ? 1 : 0;
}

/* Keep only the direct fields of one video. Nested metadata is checked by
 * the tokenizer but never allocated a token in the working document. */
static const char *const fields[] = {"bvid", "typename", "duration", "title", "tag", "play"};
static const char *const part_fields[] = {"cid", "duration", "part"};
_Static_assert(XZ_JSON_MAX_TOKENS >= 1 + 2 * sizeof(fields) / sizeof(fields[0]),
               "video field token capacity");
struct search_projection {
    int data, list, video, code, data_seen, list_seen, scanned, count;
    xz_json_token root_key, data_key, video_key;
    const char *mode, *requested, *artist, *album_bv;
    struct track *rows;
};

static int key_is(xz_json_token key, const char *name) {
    return key.type == XZ_JSON_STRING && key.end - key.start == strlen(name) &&
           !memcmp(input + key.start, name, key.end - key.start);
}

static int search_byte(void *ctx, size_t pos) {
    (void)ctx;
    return (unsigned char)input[pos];
}

static void add_field(xz_json_token token) {
    int n = doc.token_count++;
    if (n == 1) doc.tokens[0].first_child = n;
    else doc.tokens[n - 1].next_sibling = n;
    doc.tokens[n] = token;
}

static int search_token(void *ctx, int index, xz_json_type type, size_t start,
                        size_t end, int parent) {
    struct search_projection *p = ctx;
    xz_json_token value = {type, start, end, -1, -1, -1};
    if (parent == 0) {
        if (!p->root_key.type) p->root_key = value;
        else {
            if (key_is(p->root_key, "code") && !p->code) {
                if (type == XZ_JSON_PRIMITIVE && end - start == 1 && input[start] == '0')
                    p->code = 1;
                else if (type == XZ_JSON_PRIMITIVE && end - start == 4 && !memcmp(input + start, "-101", 4))
                    p->code = -101;
                else
                    p->code = -1;
            }
            if (key_is(p->root_key, "data") && !p->data_seen) {
                p->data_seen = 1;
                if (!p->album_bv && type == XZ_JSON_OBJECT) p->data = index;
                if (p->album_bv && type == XZ_JSON_ARRAY) p->data = p->list = index;
            }
            p->root_key.type = 0;
        }
    } else if (!p->album_bv && p->data > 0 && parent == p->data) {
        if (!p->data_key.type) p->data_key = value;
        else {
            if (key_is(p->data_key, "result") && !p->list_seen) {
                p->list_seen = 1;
                if (type == XZ_JSON_ARRAY) p->list = index;
            }
            p->data_key.type = 0;
        }
    } else if (p->list > 0 && parent == p->list && p->scanned < ROWS) {
        ++p->scanned;
        if (type == XZ_JSON_OBJECT) {
            p->video = index;
            p->video_key.type = 0;
            doc.token_count = 1;
            doc.tokens[0] = value;
        }
    } else if (p->video > 0 && parent == p->video) {
        if (!p->video_key.type) p->video_key = value;
        else {
            const char *const *names = p->album_bv ? part_fields : fields;
            size_t count = (p->album_bv ? sizeof(part_fields) : sizeof(fields)) / sizeof(fields[0]);
            for (size_t i = 0; i < count; i++) {
                if (key_is(p->video_key, names[i]) && xz_json_object_get(&doc, 0, names[i]) < 0) {
                    add_field(p->video_key);
                    add_field(value);
                    break;
                }
            }
            p->video_key.type = 0;
        }
    }
    return 0;
}

static int album_part(const struct search_projection *p, struct track *row) {
    char part[161], lower[161], cid[14];
    int length;
    int token = xz_json_object_get(&doc, 0, "cid");
    if (token < 0 || doc.tokens[token].type != XZ_JSON_PRIMITIVE) return 0;
    size_t cid_length = doc.tokens[token].end - doc.tokens[token].start;
    if (!cid_length || cid_length >= sizeof(cid)) return 0;
    memcpy(cid, input + doc.tokens[token].start, cid_length);
    cid[cid_length] = 0;
    if (cid[0] == '0' || cid[strspn(cid, "0123456789")]) return 0;
    if (xz_json_get_int(&doc, 0, "duration", &length) || length < 100 || length > 480 ||
        xz_json_get_string(&doc, 0, "part", part, sizeof(part))) return 0;
    clean(part);
    char *name = part;
    char *number = name + strspn(name, "0123456789");
    if (number != name && strspn(number, " .-_")) name = number + strspn(number, " .-_");
    size_t credit = strlen(p->artist);
    if (credit && strcmp(p->artist, "-") && !strncmp(name, p->artist, credit))
        name += credit + strspn(name+credit, " -");
    while (*name == ' ') ++name;
    char *end = name + strlen(name);
    while (end > name && end[-1] == ' ') --end;
    if (end - name > 2 && !strncasecmp(end - 2, "mv", 2)) end -= 2;
    while (end > name && end[-1] == ' ') --end;
    *end = 0;
    if (end - name > 6 && !strncmp(name, "《", 3) && !memcmp(end - 3, "》", 3)) {
        end -= 3;
        *end = 0;
        name += 3;
    }
    size_t n = strlen(name);
    for (size_t i = 0; i <= n; i++) lower[i] = (char)tolower((unsigned char)name[i]);
    if (!*name || !studio(lower) || strstr(name, "、") || strchr(name, '|') ||
        (*p->requested && !equivalent_title(name, p->requested))) return 0;
    snprintf(row->id, sizeof(row->id), "%s.%s", p->album_bv, cid);
    strcpy(row->artist, p->artist);
    strcpy(row->title, *p->requested ? p->requested : name);
    row->ms = length * 1000;
    return 1;
}

static int search_close(void *ctx, int index, size_t end) {
    struct search_projection *p = ctx;
    (void)end;
    if (index == p->video) {
        struct track *row = &p->rows[p->count];
        p->count += p->album_bv ? album_part(p, row) : track(0, p->mode, p->requested, p->artist, row);
        p->video = -1;
    }
    return 0;
}

#include "bili-audio-metadata.inc"

static unsigned title_ideograph(const unsigned char *p) {
    if ((p[0] & 0xf0) != 0xe0 || (p[1] & 0xc0) != 0x80 || (p[2] & 0xc0) != 0x80)
        return 0;
    unsigned cp = ((p[0] & 15) << 12) | ((p[1] & 63) << 6) | (p[2] & 63);
    return cp >= 0x4e00 && cp <= 0x9fff ? cp : 0;
}

static int title_pinyin_id(unsigned cp) {
    /* Standard readings absent from the GB2312 pronunciation table. */
    if (cp == 0x7444 || cp == 0x8ed2) cp = 0x8f69;  /* 瑄、軒 → 轩 */
    size_t first = 0, last = WAKE_PY_CHARS;
    while (first < last) {
        size_t middle = first + (last - first) / 2;
        if (wake_py_cp[middle] < cp) first = middle + 1;
        else last = middle;
    }
    return first < WAKE_PY_CHARS && wake_py_cp[first] == cp ? wake_py_id[first] : -1;
}

/* The caller verifies the same artist and rejects ambiguous candidates across
 * the catalog. Accept one changed ideograph in an otherwise identical title. */
static int title_sound_matches(const char *heard, const char *catalogue, size_t minimum, int tolerance) {
    size_t bytes = strlen(heard);
    if (bytes < minimum || bytes > 96 || bytes % 3 || bytes != strlen(catalogue))
        return 0;
    int changed = 0;
    for (size_t i = 0; i < bytes; i += 3) {
        unsigned from = title_ideograph((const unsigned char *)heard + i);
        unsigned to = title_ideograph((const unsigned char *)catalogue + i);
        if (!from || !to) return 0;
        if (from != to) {
            int syllable = title_pinyin_id(from);
            if (++changed > tolerance || syllable < 0 || syllable != title_pinyin_id(to)) return 0;
        }
    }
    return changed > 0;
}

static int same_title_sound(const char *heard, const char *catalogue) {
    return title_sound_matches(heard, catalogue, 12, 1);
}

#include "music-asr-match.inc"
#include "music-asr-normalize.inc"

struct cache_hit { int is_douyin; char id[32], cid[16], title[161], artist[161]; int ms, rank; };

static int cache_hit_cmp(const void *a, const void *b) {
    const struct cache_hit *x = a, *y = b;
    if (x->rank != y->rank) return x->rank - y->rank;
    return strcmp(x->id, y->id);
}

/* Lookup verified Bilibili / Douyin tracks in the shared 7-column TSV:
 * artist<TAB>title<TAB>studio<TAB>bili|douyin-aac<TAB>id[:cid]<TAB>ms<TAB>rank */
static int cache_lookup_tsv(const char *path, const char *artist, const char *title, const char *provider) {
    if (!path || !*path || !title || !*title) return 1;
    FILE *f = fopen(path, "r");
    if (!f) return 1;
    int want_bili = (!provider || !*provider || !strcmp(provider, "bili") || !strcmp(provider, "any"));
    int want_dy = (provider && (!strcmp(provider, "douyin") || !strcmp(provider, "douyin-aac") || !strcmp(provider, "any")));
    struct cache_hit hits[8];
    int count = 0;
    char line[512];
    int want_artist = artist && *artist && strcmp(artist, "-");
    while (fgets(line, sizeof(line), f)) {
        char *nl = strchr(line, '\n');
        if (nl) *nl = 0;
        if ((nl = strchr(line, '\r'))) *nl = 0;
        char *cols[7];
        int nf = 1;
        cols[0] = line;
        for (char *p = line; *p; p++) {
            if (*p == '\t') {
                if (nf == 7) { nf = 8; break; }
                *p = 0;
                cols[nf++] = p + 1;
            }
        }
        if (nf != 7 || strcmp(cols[2], "studio")) continue;
        int is_dy = 0;
        if (!strcmp(cols[3], "bili")) {
            if (!want_bili) continue;
        } else if (!strcmp(cols[3], "douyin-aac")) {
            if (!want_dy) continue;
            is_dy = 1;
        } else {
            continue;
        }
        if (want_artist && !credit_matches(cols[0], cols[0] + strlen(cols[0]), artist)) continue;
        if (!equivalent_title(cols[1], title)) continue;
        char clean_id[32];
        const char *cid = "";
        if (is_dy) {
            size_t ilen = strlen(cols[4]);
            if (ilen < 6 || ilen >= sizeof(clean_id) || cols[4][strspn(cols[4], "0123456789")]) continue;
            memcpy(clean_id, cols[4], ilen + 1);
        } else {
            char *colon = strchr(cols[4], ':');
            size_t bv_len = colon ? (size_t)(colon - cols[4]) : strlen(cols[4]);
            if (bv_len != 12 || strncmp(cols[4], "BV", 2)) continue;
            int valid_bv = 1;
            for (size_t i = 2; i < 12; i++) if (!isalnum((unsigned char)cols[4][i])) valid_bv = 0;
            if (!valid_bv) continue;
            memcpy(clean_id, cols[4], 12);
            clean_id[12] = 0;
            if (colon && colon[1]) {
                cid = colon + 1;
                if (strlen(cid) >= sizeof(hits[0].cid) || cid[strspn(cid, "0123456789")]) cid = "";
            }
        }
        int ms = 0, rank = 9;
        if (!decimal(cols[5], 900000, &ms) || ms < 45000) continue;
        if (!decimal(cols[6], 99, &rank)) rank = 9;
        int dup = 0;
        for (int i = 0; i < count; i++) {
            if (hits[i].is_douyin == is_dy && !strcmp(hits[i].id, clean_id)) { dup = 1; break; }
        }
        if (dup || count >= 8) continue;
        hits[count].is_douyin = is_dy;
        snprintf(hits[count].id, sizeof(hits[count].id), "%s", clean_id);
        snprintf(hits[count].cid, sizeof(hits[count].cid), "%s", is_dy ? "0" : cid);
        snprintf(hits[count].title, sizeof(hits[count].title), "%s", cols[1]);
        snprintf(hits[count].artist, sizeof(hits[count].artist), "%s", *cols[0] ? cols[0] : "-");
        hits[count].ms = ms;
        hits[count].rank = rank;
        count++;
    }
    fclose(f);
    if (!count) return 1;
    qsort(hits, (size_t)count, sizeof(hits[0]), cache_hit_cmp);
    for (int i = 0; i < count; i++) {
        if (hits[i].is_douyin) {
            printf("douyin-aac:%s\t%d\t抖音\t%s\t%s\tfull\t%s\n",
                   hits[i].id, hits[i].ms, hits[i].title, hits[i].artist, hits[i].cid);
        } else {
            printf("bilibili:%s\t%d\t哔哩哔哩\t%s\t%s\tfull\t%s\n",
                   hits[i].id, hits[i].ms, hits[i].title, hits[i].artist, hits[i].cid);
        }
    }
    return fflush(stdout) == EOF ? 1 : 0;
}

int main(int argc, char **argv) {
    if (argc == 3 && !strcmp(argv[1], "--number-variants")) {
        char list[5][NUMBER_TITLE_CAP];
        int n = number_variants(argv[2], list);
        for (int i = 0; i < n; i++) puts(list[i]);
        return fflush(stdout) == EOF ? 1 : 0;
    }
    if ((argc == 5 || argc == 6) && !strcmp(argv[1], "--cache-lookup"))
        return cache_lookup_tsv(argv[2], argv[3], argv[4], argc == 6 ? argv[5] : "bili");
    if (argc == 4 && !strcmp(argv[1], "--music-asr-alternate"))
        return music_asr_alternate(argv[2], argv[3]);
    if (argc == 7 && !strcmp(argv[1], "--asr-normalize"))
        return cmd_asr_normalize(argv[2], argv[3], argv[4], argv[5], argv[6]);
    if (argc == 4 && !strcmp(argv[1], "--title-sound"))
        return same_title_sound(argv[2], argv[3]) ? 0 : 1;
    if (argc == 3 && !strcmp(argv[1], "--title-hanzi")) {
        char title[NUMBER_TITLE_CAP];
        if (!number_title(argv[2], title)) return 1;
        return puts(title) == EOF;
    }
    if (argc == 2 && !strcmp(argv[1], "--merge")) return merge_pages(NULL, 1);
    if (argc == 3 && !strcmp(argv[1], "--merge-shuffle")) return merge_pages(argv[2], 1);
    if (argc == 3 && !strcmp(argv[1], "--shuffle-tail")) return merge_pages(argv[2], 0);
    if ((argc == 4 || argc == 5) && !strcmp(argv[1], "--mix"))
        return mix_pages(argv[2], argv[3], argc == 5 ? argv[4] : NULL);
    int rate_only = argc == 3 && !strcmp(argv[1], "--audio-rate");
    int audio = rate_only || ((argc == 3 || argc == 4) && !strcmp(argv[1], "--audio"));
    int parts = argc == 5 && !strcmp(argv[1], "--album-parts");
    if (!audio && !parts && argc != 4) return 2;
    if (parts && (strlen(argv[4]) != 12 || strncmp(argv[4], "BV", 2) ||
                  strspn(argv[4]+2, "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz") != 10 ||
                  strlen(argv[2]) >= 161 || strlen(argv[3]) >= 161 ||
                  strpbrk(argv[2], "|\t\r\n") || strpbrk(argv[3], "|\t\r\n"))) return 2;
    int preferred = 0;
    if (audio && argc == 4 && (!decimal(argv[3], 1000000, &preferred)))
        return 2;
    size_t size = fread(input, 1, sizeof(input), stdin);
    if (!size || size > INPUT_LIMIT || ferror(stdin)) return 1;
    if (audio) return manifest_audio(size, argv[2], preferred, rate_only);
    int page = 0;
    char *mode = argv[1];
    if (!strncmp(mode, "page-", 5)) { mode += 5; page = 1; }
    struct track rows[ROWS];
    struct search_projection p = {.video = -1, .mode = mode, .requested = argv[2],
                                  .artist = argv[3], .album_bv = parts ? argv[4] : NULL, .rows = rows};
    xz_json_events events = {&p, search_byte, search_token, search_close};
    doc.source = input;
    if (xz_json_visit(&events, size)) return 1;
    if (p.code == -101) {
        fprintf(stderr, "AUTH_EXPIRED\n");
        return 12;
    }
    if (p.code != 1 || !p.data || (p.list_seen && !p.list)) return 1;
    if (!p.album_bv && !p.list_seen && strstr(input, "\"v_voucher\"")) {
        fprintf(stderr, "V_VOUCHER\n");
        return 13;
    }
    int count = p.count;
    if (parts) {
        if (p.scanned < 2) return 0;
        for (int i = 0; i < count; i++) {
            const char *dot = strchr(rows[i].id, '.');
            if (dot && dot - rows[i].id == 12 && dot[1]) {
                printf("bilibili:%.12s\t%d\t哔哩哔哩\t%s\t%s\tfull\t%s\n",
                       rows[i].id, rows[i].ms, rows[i].title, rows[i].artist, dot + 1);
            } else {
                emit(&rows[i], 0);
            }
            if (*p.requested) break;
        }
        return fflush(stdout) == EOF ? 1 : 0;
    }
    if (!strcmp(mode, "album")) {
        for (int i = 0; i < count && i < ALBUM_SOURCES; i++)
            printf("%s\t%s\n", rows[i].id, rows[i].artist);
        return fflush(stdout) == EOF ? 1 : 0;
    }
    if (page || (strcmp(mode, "song") && strcmp(mode, "search"))) {
        qsort(rows, count, sizeof(rows[0]), hot_first);
        for (int i = 0; i < count; i++) emit(&rows[i], page);
        return fflush(stdout) == EOF ? 1 : 0;
    }
    int chosen[8], n = 0;
    for (int rank = 0; rank <= MAX_TRACK_RANK; rank++) for (int i = 0; i < count && n < 8; i++) {
        if (rows[i].rank != rank) continue;
        int j;
        for (j = 0; j < n; j++) {
            const struct track *seen = &rows[chosen[j]];
            if (!strcmp(rows[i].id, seen->id) ||
                ((strcmp(argv[1], "song") && strcmp(argv[1], "search")) &&
                 !strcmp(rows[i].title, seen->title) && !strcmp(rows[i].artist, seen->artist))) break;
        }
        if (j < n) continue;
        chosen[n++] = i;
        emit(&rows[i], 0);
    }
    return fflush(stdout) == EOF ? 1 : 0;
}
