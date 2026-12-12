#ifndef LX06_MUSIC_FEEDBACK_H
#define LX06_MUSIC_FEEDBACK_H

#include <string.h>

typedef enum {
    LX06_MUSIC_REPLY_UNRELATED,
    LX06_MUSIC_REPLY_LOCAL,
    LX06_MUSIC_REPLY_PENDING,
    LX06_MUSIC_REPLY_STARTED,
    LX06_MUSIC_REPLY_FAILED,
} lx06_music_reply_status;

/* Playback is authoritative for a turn it owns. A spoken miss from another
 * catalog cannot conclude that turn until the player has reported its result. */
static inline int lx06_music_reply_claims_failure(const char *text) {
    static const char *const phrases[] = {
        "找不到", "没有找到", "没找到", "未找到", "找不着", "搜不到", "没能找到",
        "没有直接找到", "没直接找到", "没有搜到", "没搜到", "没有搜索到", "没搜索到",
        "查不到", "没有查到", "没查到", "无法播放", "暂时不能播放",
        "没有收录", "没收录", "没有这首歌", "只有试听", "只能试听",
    };
    for (size_t i = 0; i < sizeof(phrases) / sizeof(phrases[0]); ++i)
        if (strstr(text, phrases[i])) return 1;
    return 0;
}

static inline int lx06_music_reply_asks_for_title(const char *text) {
    static const char *const prompts[] = {
        "播放什么", "播什么歌", "想听什么", "要听什么", "放什么歌",
        "哪首歌", "哪一首歌", "什么歌曲", "什么歌名",
    };
    for (size_t i = 0; i < sizeof(prompts) / sizeof(prompts[0]); ++i)
        if (strstr(text, prompts[i])) return 1;
    if (strstr(text, "你是说") || strstr(text, "你指的是") || strstr(text, "你说的是"))
        return strstr(text, "吗") || strstr(text, "？") || strchr(text, '?');
    return 0;
}

#endif
