/* Entries represent verified, complete artist/title pairs and observed
 * one-field ASR substitutions. Unregistered similarities still use the
 * ordinary exact-first index. Never infer a version or album here. */
struct fast_asr_pair {
    const char *heard_title, *heard_artist, *title, *artist;
};

static const struct fast_asr_pair *fast_asr_find(const char *title, const char *artist) {
    static const struct fast_asr_pair pairs[] = {
        {"爱笑的眼睛", "徐若轩", "爱笑的眼睛", "徐若瑄"},
        {"年少有维", "李荣浩", "年少有为", "李荣浩"},
        {"亲密友间", "张靓颖", "亲密有间", "张靓颖"},
        {"失眠心", "言承旭", "失眠信", "言承旭"}
    };
    for (size_t i = 0; i < sizeof(pairs) / sizeof(*pairs); ++i)
        if (!strcmp(title, pairs[i].heard_title) && !strcmp(artist, pairs[i].heard_artist))
            return &pairs[i];
    return NULL;
}

static int fast_asr_print(const char *title, const char *artist) {
    const struct fast_asr_pair *pair = fast_asr_find(title, artist);
    return !pair || printf("%s\t%s\n", pair->title, pair->artist) < 0;
}
