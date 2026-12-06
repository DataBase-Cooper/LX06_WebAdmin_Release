#ifndef LX06_MUSIC_COMMAND_H
#define LX06_MUSIC_COMMAND_H

#include <string.h>

static inline size_t lx06_music_command_end(const char *text, size_t length) {
    if (length >= 3 && (!memcmp(text + length - 3, "。", 3) ||
                        !memcmp(text + length - 3, "！", 3))) return length - 3;
    if (length && (text[length - 1] == '.' || text[length - 1] == '!')) return length - 1;
    return length;
}

/* Recognize only complete commands: a title containing one of these
 * phrases must still go to the search path. */
static inline int lx06_music_exact(const char *text, const char *word) {
    size_t n = strlen(word);
    if (strncmp(text, word, n)) return 0;
    const char *tail = text + n;
    return lx06_music_command_end(tail, strlen(tail)) == 0;
}

static inline const char *lx06_music_control(const char *text) {
    static const struct { const char *word, *action; } commands[] = {
        {"下一首", "next"}, {"播放下一首", "next"}, {"换一首", "next"},
        {"下一首歌", "next"}, {"播放下一首歌", "next"},
        {"换首歌", "next"}, {"切歌", "next"}, {"切到下一首", "next"},
        {"上一首", "previous"}, {"上一首歌", "previous"}, {"播放上一首", "previous"},
        {"播放上一首歌", "previous"}, {"切到上一首", "previous"},
        {"再播放一次", "replay"}, {"再放一遍", "replay"}, {"重播", "replay"},
        {"重新播放这首歌", "replay"}, {"这首再放一次", "replay"},
        {"继续听这首", "resume"}, {"继续听这首歌", "resume"}, {"继续播放这首", "resume"},
        {"继续播放这首歌", "resume"}, {"继续播放音乐", "resume"},
        {"停止播放", "stop"}, {"停止播放音乐", "stop"}, {"停止音乐", "stop"},
        {"结束播放", "stop"}, {"结束音乐播放", "stop"}, {"闭嘴", "stop"},
        {"音乐停止", "stop"}, {"关掉音乐", "stop"}, {"退出音乐播放", "stop"},
        {"不要放音乐了", "stop"}, {"不要放了", "stop"}, {"别放了", "stop"},
    };
    static const char *const polite[] = {"请帮我", "麻烦帮我", "帮我", "给我", "请"};
    for (size_t i = 0; i < sizeof(polite)/sizeof(polite[0]); ++i) {
        size_t n = strlen(polite[i]);
        if (!strncmp(text, polite[i], n)) { text += n; break; }
    }
    while (*text == ' ') ++text;
    for (size_t i = 0; i < sizeof(commands)/sizeof(commands[0]); ++i)
        if (lx06_music_exact(text, commands[i].word)) return commands[i].action;
    return NULL;
}

#endif
