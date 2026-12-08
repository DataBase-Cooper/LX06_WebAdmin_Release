/* Parse one bounded search response and emit a ranked TSV playlist. */
#include "json.h"
#include <ctype.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <strings.h>
#include "bili-title-number.h"
#include "../../../hooks/wakeword/wake_pinyin_table.h"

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
    if ((size_t)(end - s) == strlen(artist) && !memcmp(s, artist, end - s)) return 1;
    /* Accept the usual script variants without accepting partial names. */
    static const char *const aliases[][2] = {
        {"周杰伦", "周杰倫"}, {"林俊杰", "林俊傑"}, {"陈奕迅", "陳奕迅"},
        {"孙燕姿", "孫燕姿"}, {"张学友", "張學友"}, {"邓丽君", "鄧麗君"},
        {"邓紫棋", "鄧紫棋"}, {"李荣浩", "李榮浩"}, {"刘德华", "劉德華"},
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

static int studio(const char *t) {
    static const char *const exclude[] = {
        "现场", "現場", "演唱会", "演唱會", "live", "concert", "翻唱", "伴奏",
        "cover", "remix", "试听", "試聽", "片段", "剪辑", "剪輯", "教程",
        "reaction", "混剪", "循环", "合集", "串烧", "钢琴版", "鋼琴版", NULL
    };
    for (int i = 0; exclude[i]; i++) if (strstr(t, exclude[i])) return 0;
    return 1;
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
    if (strstr(requested, "助眠") || strstr(requested, "睡眠"))
        return strstr(text, "助眠") || strstr(text, "睡眠") || strstr(text, "催眠");
    if (strstr(requested, "抖音"))
        return strstr(text, "抖音热歌") || strstr(text, "抖音热曲") || strstr(text, "抖音热门") ||
               strstr(text, "抖音神曲") || strstr(text, "抖音爆款");
    if (!strcmp(requested, "嗨歌"))
        return strstr(text, "嗨歌") || strstr(text, "高燃") || strstr(text, "热血") || strstr(text, "劲爆");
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

static int track(int obj, const char *mode, const char *requested, const char *artist,
                 struct track *out) {
    char raw[768], lower[768], id[13], temp[64], title[161] = "", owner[161] = "";
    int ms;
    if (xz_json_get_string(&doc, obj, "bvid", id, sizeof(id)) ||
        strlen(id) != 12 || strncmp(id, "BV", 2)) return 0;
    for (const char *p = id + 2; *p; p++) if (!isalnum((unsigned char)*p)) return 0;
    if (xz_json_get_string(&doc, obj, "typename", temp, sizeof(temp)) ||
        (strcmp(temp, "MV") && strcmp(temp, "音乐综合"))) return 0;
    int mv_category = !strcmp(temp, "MV");
    if (xz_json_get_string(&doc, obj, "duration", temp, sizeof(temp))) return 0;
    ms = seconds(temp) * 1000;
    if (xz_json_get_string(&doc, obj, "title", raw, sizeof(raw))) return 0;
    clean(raw);
    size_t r = strlen(raw);
    for (size_t i = 0; i <= r; i++) lower[i] = (char)tolower((unsigned char)raw[i]);
    if (!studio(lower)) return 0;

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
    if (ms < 100000 || ms > 480000) return 0;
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
    int official = (strstr(raw, "官方") && strstr(lower, "mv")) ||
                   (mixed && (strstr(lower, "official music video") || strstr(lower, "official video")));
    int original = strstr(raw, "原版") || strstr(raw, "录音室");
    int paired = exact && *artist && artist_title_pair(raw, artist, requested);
    if (*artist && !paired && !bracket_credit(raw, open, end, artist) &&
        !(suffix && mv_credit(suffix, raw + r, artist))) return 0;
    if (exact) {
        size_t n = strlen(requested);
        if (!n || n >= sizeof(title)) return 0;
        if (!paired && !equivalent_title(title, requested) && !equivalent_title(raw, requested)) {
            const char *sep = strchr(raw, '-');
            if (!sep || (!segment_matches(raw, sep, requested) &&
                         !segment_matches(sep + 1, raw + r, requested))) return 0;
        }
        strcpy(title, requested);
    } else if (artist_list) {
        if (!*artist || !*title || !(official || original)) return 0;
    } else {
        int themed = !strcmp(mode, "theme") || !strcmp(mode, "chart");
        if (mixed) mixed_credit(raw, open, end, owner);
        if (themed) {
            char tags[1024] = "";
            if (xz_json_get_string(&doc, obj, "tag", tags, sizeof(tags))) *tags = 0;
            if (!topic(requested, raw) && !topic(requested, tags)) return 0;
        }
        if (!(official || original || (themed && *title) || (mixed && mv_category && *title && *owner) ||
              (!strcmp(mode, "theme") && strstr(raw, "轻音乐")))) return 0;
        if (!*title) {
            if (!*raw || r >= sizeof(title)) return 0;
            strcpy(title, raw);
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
    out->rank = official ? 0 : original ? 1 : 2;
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

static int hot_first(const void *a, const void *b) {
    const struct track *x = a, *y = b;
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
    if (!decimal(f[1], 480000, &row->ms) || row->ms < 100000) return 1;
    strcpy(row->id, f[0] + 9); strcpy(row->title, f[3]); strcpy(row->artist, f[4]);
    if (nf == 9) {
        if (!decimal(f[7], 2147483647U, &row->heat)) return 1;
        if (strlen(f[8]) != 1 || *f[8] < '0' || *f[8] > '2') return 1;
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
        if (parse_playlist_row(line, paged && n != 0, &rows[n])) return 1;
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
    enum { MIX_LIMIT = 16, POOL_LIMIT = 4 * ROWS, RECENT = 6 };
    static struct track rows[POOL_LIMIT];
    struct track previous[RECENT];
    char line[512], saved[RECENT * 512 + 1];
    int roll, remembered = 0, protected = 1;
    if (!decimal(seed, 65535, &roll) || strlen(last) >= sizeof(saved) ||
        (protect && !decimal(protect, 2, &protected))) return 1;
    strcpy(saved, last);
    for (char *entry = saved; *entry; ) {
        char *separator = strchr(entry, '\n');
        if (separator) *separator = 0;
        if (remembered == RECENT || parse_playlist_row(entry, 0, &previous[remembered++])) return 1;
        if (!separator) break;
        entry = separator + 1;
    }
    if (protected > remembered) protected = remembered;
    int n = 0;
    while (fgets(line, sizeof(line), stdin)) {
        if (n == POOL_LIMIT) return 1;
        char *end = strchr(line, '\n');
        if (!end) return 1;
        *end = 0;
        if (parse_playlist_row(line, 1, &rows[n])) return 1;
        n++;
    }
    if (!n || ferror(stdin)) return 1;
    qsort(rows, n, sizeof(rows[0]), hot_first);
    int count = 0;
    for (int i = 0; i < n && count < MIX_LIMIT; ++i) {
        int j = 0;
        while (j < protected && !duplicate(&rows[i], &previous[j])) ++j;
        if (j < protected) continue;
        int credited = 0;
        j = 0;
        for (; j < count; ++j) {
            if (duplicate(&rows[i], &rows[j])) break;
            credited += same_artist(&rows[i], &rows[j]);
        }
        if (j == count && credited < 4) rows[count++] = rows[i];
    }
    unsigned rand_state = (unsigned)roll + 1;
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
        /* Popularity is already used to choose the pool. Give the higher
         * ranks more chances while retaining different first tracks. */
        unsigned ticket = (rand_state >> 8) % (unsigned)(size * (size + 1) / 2);
        int choice = 0;
        for (unsigned weight = (unsigned)size; ticket >= weight; --weight) {
            ticket -= weight;
            ++choice;
        }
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
            if (key_is(p->root_key, "code") && !p->code)
                p->code = type == XZ_JSON_PRIMITIVE && end - start == 1 && input[start] == '0' ? 1 : -1;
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

struct cache_hit { char bv[13], cid[16], title[161], artist[161]; int ms, rank; };

static int cache_hit_cmp(const void *a, const void *b) {
    const struct cache_hit *x = a, *y = b;
    if (x->rank != y->rank) return x->rank - y->rank;
    return strcmp(x->bv, y->bv);
}

/* Lookup verified Bilibili tracks in a 7-column TSV:
 * artist<TAB>title<TAB>studio<TAB>bili<TAB>BVxxxxxxxxxx[:cid]<TAB>ms<TAB>rank */
static int cache_lookup_tsv(const char *path, const char *artist, const char *title) {
    if (!path || !*path || !title || !*title) return 1;
    FILE *f = fopen(path, "r");
    if (!f) return 1;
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
        if (nf != 7 || strcmp(cols[2], "studio") || strcmp(cols[3], "bili")) continue;
        if (want_artist && !credit_matches(cols[0], cols[0] + strlen(cols[0]), artist)) continue;
        if (!equivalent_title(cols[1], title)) continue;
        char *colon = strchr(cols[4], ':');
        size_t bv_len = colon ? (size_t)(colon - cols[4]) : strlen(cols[4]);
        if (bv_len != 12 || strncmp(cols[4], "BV", 2)) continue;
        int valid_bv = 1;
        for (size_t i = 2; i < 12; i++) if (!isalnum((unsigned char)cols[4][i])) valid_bv = 0;
        if (!valid_bv) continue;
        const char *cid = "";
        if (colon && colon[1]) {
            cid = colon + 1;
            if (strlen(cid) >= sizeof(hits[0].cid) || cid[strspn(cid, "0123456789")]) cid = "";
        }
        int ms = 0, rank = 9;
        if (!decimal(cols[5], 900000, &ms) || ms < 55000) continue;
        if (!decimal(cols[6], 99, &rank)) rank = 9;
        int dup = 0;
        for (int i = 0; i < count; i++) if (!memcmp(hits[i].bv, cols[4], 12)) { dup = 1; break; }
        if (dup || count >= 8) continue;
        memcpy(hits[count].bv, cols[4], 12);
        hits[count].bv[12] = 0;
        snprintf(hits[count].cid, sizeof(hits[count].cid), "%s", cid);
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
        printf("bilibili:%s\t%d\t哔哩哔哩\t%s\t%s\tfull\t%s\n",
               hits[i].bv, hits[i].ms, hits[i].title, hits[i].artist, hits[i].cid);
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
    if (argc == 5 && !strcmp(argv[1], "--cache-lookup"))
        return cache_lookup_tsv(argv[2], argv[3], argv[4]);
    if (argc == 4 && !strcmp(argv[1], "--music-asr-alternate"))
        return music_asr_alternate(argv[2], argv[3]);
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
    if (xz_json_visit(&events, size) || p.code != 1 || !p.data || (p.list_seen && !p.list)) return 1;
    int count = p.count;
    if (parts) {
        if (p.scanned < 2) return 0;
        for (int i = 0; i < count; i++) {
            emit(&rows[i], 0);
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
    for (int rank = 0; rank <= 2; rank++) for (int i = 0; i < count && n < 8; i++) {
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
