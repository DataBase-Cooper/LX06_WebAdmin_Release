/* Restricted lookup for alternate search terms. Playback always validates
 * the resulting catalogue title, credit and any explicit album. */
struct music_asr_entry { const char *artist, *title; };

static const struct music_asr_entry music_asr_index[] = {
#include "music-asr-index-data.inc"
};

static int asr_same_title(const char *left, const char *right) {
    char first[NUMBER_TITLE_CAP], second[NUMBER_TITLE_CAP];
    if (number_title(left, first)) left = first;
    if (number_title(right, second)) right = second;
    return !strcmp(left, right);
}

static int music_asr_versioned(const char *title) {
    static const char *const markers[] = {
        "现场", "現場", "演唱会", "演唱會", "合唱", "翻唱", "伴奏", "混音",
        "改编", "改編", "纯音乐", "純音樂", "重制", "重製", "版", "串烧", "串燒"
    };
    for (size_t i = 0; i < sizeof(markers) / sizeof(*markers); ++i)
        if (strstr(title, markers[i])) return 1;
    return 0;
}

static int music_asr_alternate(const char *title, const char *artist) {
    if (!*title || strlen(title) > 160 || strlen(artist) > 160 ||
        strpbrk(title, "|\t\r\n") || strpbrk(artist, "|\t\r\n")) return 1;

    char literal[161];
    int literal_size = *artist ? snprintf(literal, sizeof(literal), "%s的%s", artist, title) : 0;
    int literal_possible = literal_size > 0 && (size_t)literal_size < sizeof(literal);
    const struct music_asr_entry *match = NULL;
    int ambiguous = 0;
    int allow_title_change = !music_asr_versioned(title);
    for (size_t i = 0; i < sizeof(music_asr_index) / sizeof(*music_asr_index); ++i) {
        const struct music_asr_entry *entry = &music_asr_index[i];
        int same_artist = !*artist || !strcmp(artist, entry->artist);
        int same_title = asr_same_title(title, entry->title);
        if ((same_artist && same_title) || (literal_possible && !strcmp(literal, entry->title)))
            return 1;

        int plausible;
        if (*artist && same_title)
            plausible = title_sound_matches(artist, entry->artist, 6, 1);
        else
            plausible = same_artist && allow_title_change && !music_asr_versioned(entry->title) &&
                title_sound_matches(title, entry->title, *artist ? 9 : 12, 1);
        if (!plausible) continue;
        if (!match) match = entry;
        else if (strcmp(match->artist, entry->artist) || !asr_same_title(match->title, entry->title))
            ambiguous = 1;
    }
    if (ambiguous) return 13;
    if (!match) return 1;
    return printf("%s\t%s\n", match->title, match->artist) < 0;
}
