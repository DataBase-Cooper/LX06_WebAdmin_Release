#ifndef LX06_SONG_LANGUAGE_H
#define LX06_SONG_LANGUAGE_H

#include <string.h>

/* Separate explicit spoken version qualifiers, preserving actual song titles
 * such as 我的小猫. A platform may put the language outside the song title. */
static const char *const song_languages[][10] = {
    {"中文版", "国语版", "普通话版", "國語版", "普通話版", NULL},
    {"粤语版", "广东话版", "粵語版", "廣東話版", NULL},
    {"英文版", "英语版", "英語版", NULL},
    {"日文版", "日语版", "日語版", NULL},
    {"韩文版", "韩语版", "韓文版", "韓語版", NULL}
};

static const char *const *song_language_request(const char *title, char *base, size_t cap) {
    if (!title) return NULL;
    size_t length = strlen(title);
    for (size_t i = 0; i < sizeof(song_languages) / sizeof(song_languages[0]); i++) {
        for (const char *const *alias = song_languages[i]; *alias; alias++) {
            size_t suffix = strlen(*alias);
            if (length <= suffix || strcmp(title + length - suffix, *alias)) continue;
            size_t n = length - suffix;
            if (n >= strlen("的") && !memcmp(title + n - strlen("的"), "的", strlen("的")))
                n -= strlen("的");
            else if (title[n - 1] != ' ') continue;
            while (n && title[n - 1] == ' ') n--;
            if (!n || n >= cap) return NULL;
            memcpy(base, title, n);
            base[n] = 0;
            return song_languages[i];
        }
    }
    return NULL;
}

static int song_language_in(const char *const *aliases, const char *text) {
    for (; *aliases; aliases++)
        if (strstr(text, *aliases)) return 1;
    return 0;
}
/* A Chinese-version search can also find the named recording without a
 * language annotation. Keep candidates marked in another language out. */
static int song_can_use_unlabelled(const char *const *requested, const char *a, const char *b) {
    if (requested != song_languages[0]) return 0;
    static const char *const other[] = {"粤语", "粵語", "广东话", "廣東話", "英文", "英语", "英語",
        "日文", "日语", "日語", "韩文", "韓文", "韩语", "韓語", "闽南语", "閩南語", "台语", "台語", NULL};
    return !song_language_in(other, a) && !song_language_in(other, b);
}
#endif
