/* Select a complete AAC rendition from the bounded playurl response. */
enum { URL_LIMIT = 4096 };
enum { BASE_URL, BACKUP_URL };
enum { AUDIO_TIER_COUNT = 3, AUDIO_BELOW_PREFERENCE = 10 };

#ifndef LX06_BILI_PREFERRED_AUDIO_ID
#define LX06_BILI_PREFERRED_AUDIO_ID 30280
#endif
_Static_assert(LX06_BILI_PREFERRED_AUDIO_ID == 30280 || LX06_BILI_PREFERRED_AUDIO_ID == 30232,
               "AAC preference must be one of the two high-quality tiers");

struct audio_choice {
    int id, bandwidth, aac;
    char url[3][URL_LIMIT + 1];
};

enum manifest_object { MANIFEST_ROOT, MANIFEST_DATA, MANIFEST_DASH, MANIFEST_ITEM, MANIFEST_OBJECTS };

struct audio_manifest {
    int object[MANIFEST_OBJECTS];
    xz_json_token key[MANIFEST_OBJECTS];
    int array, backups, backup_count;
    int code, duration, preview;
    struct audio_choice item, chosen[AUDIO_TIER_COUNT];
};

static int audio_number(xz_json_token value)
{
    if (value.type != XZ_JSON_PRIMITIVE || value.end - value.start > 8) return -1;
    int result = 0;
    for (size_t i = value.start; i < value.end; ++i) {
        if (input[i] < '0' || input[i] > '9') return -1;
        result = result * 10 + input[i] - '0';
    }
    return result;
}

static int audio_string(xz_json_token value, char *text, size_t capacity)
{
    if (value.type != XZ_JSON_STRING) return 0;
    doc.token_count = 1;
    doc.tokens[0] = value;
    return xz_json_decode_token(&doc, 0, text, capacity) == 0;
}

static int audio_url(xz_json_token value, char url[URL_LIMIT + 1])
{
    static const char prefix[] = "https://", suffix[] = ".bilivideo.com";
    if (!audio_string(value, url, URL_LIMIT + 1) || strncmp(url, prefix, sizeof(prefix) - 1))
        return 0;
    const char *host = url + sizeof(prefix) - 1, *path = strchr(host, '/');
    if (!path || path - host <= (ptrdiff_t)(sizeof(suffix) - 1) ||
        memcmp(path - (sizeof(suffix) - 1), suffix, sizeof(suffix) - 1)) return 0;
    for (const char *c = host; c < path; ++c) {
        if (!strchr("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789.-", *c)) return 0;
    }
    for (const char *c = path; *c; ++c) {
        if ((unsigned char)*c <= ' ' || *c == '"' || *c == '\\' || *c == '\x7f') return 0;
    }
    return 1;
}

static void manifest_member(struct audio_manifest *m, int object, xz_json_token key,
                            xz_json_token value, int index)
{
    if (object == MANIFEST_ROOT) {
        if (key_is(key, "code")) m->code = audio_number(value);
        if (key_is(key, "data") && value.type == XZ_JSON_OBJECT) m->object[MANIFEST_DATA] = index;
    } else if (object == MANIFEST_DATA) {
        if (key_is(key, "timelength")) m->duration = audio_number(value);
        if (key_is(key, "is_preview")) {
            m->preview = audio_number(value) != 0 &&
                !(value.type == XZ_JSON_PRIMITIVE && value.end - value.start == 5 &&
                  !memcmp(input + value.start, "false", 5));
        }
        if (key_is(key, "dash") && value.type == XZ_JSON_OBJECT) m->object[MANIFEST_DASH] = index;
    } else if (object == MANIFEST_DASH) {
        if (key_is(key, "audio") && value.type == XZ_JSON_ARRAY) m->array = index;
    } else {
        if (key_is(key, "id")) m->item.id = audio_number(value);
        if (key_is(key, "bandwidth")) m->item.bandwidth = audio_number(value);
        if (key_is(key, "codecs")) {
            char codec[24];
            m->item.aac = audio_string(value, codec, sizeof(codec)) && !strcmp(codec, "mp4a.40.2");
        }
        if (key_is(key, "baseUrl") || key_is(key, "base_url")) {
            char *url = m->item.url[BASE_URL];
            if (!url[0] && !audio_url(value, url)) url[0] = 0;
        }
        if (value.type == XZ_JSON_ARRAY &&
            (key_is(key, "backupUrl") || key_is(key, "backup_url"))) m->backups = index;
    }
}

static int manifest_token(void *context, int index, xz_json_type type, size_t start,
                          size_t end, int parent)
{
    struct audio_manifest *m = context;
    if (parent < 0) return type == XZ_JSON_OBJECT ? 0 : -1;
    xz_json_token value = {type, start, end, -1, -1, -1};
    if (parent == m->array && type == XZ_JSON_OBJECT) {
        memset(&m->item, 0, sizeof(m->item));
        m->object[MANIFEST_ITEM] = index;
        m->key[MANIFEST_ITEM].type = 0;
        m->backups = -1;
        m->backup_count = 0;
    } else if (parent == m->backups && m->backup_count < 2) {
        char *url = m->item.url[BACKUP_URL + m->backup_count++];
        if (!audio_url(value, url)) url[0] = 0;
    } else {
        for (int i = 0; i < MANIFEST_OBJECTS; ++i) {
            if (m->object[i] != parent) continue;
            if (m->key[i].type) {
                manifest_member(m, i, m->key[i], value, index);
                m->key[i].type = 0;
            } else {
                m->key[i] = value;
            }
            break;
        }
    }
    return 0;
}

static int manifest_close(void *context, int index, size_t end)
{
    struct audio_manifest *m = context;
    (void)end;
    if (index != m->object[MANIFEST_ITEM]) return 0;
    m->object[MANIFEST_ITEM] = -1;
    const struct audio_choice *item = &m->item;
    int tier = -1;
    if (item->id == 30280 || item->id == 30232)
        tier = item->id == LX06_BILI_PREFERRED_AUDIO_ID ? 0 : 1;
    if (item->id == 30216) tier = 2;
    if (tier >= 0 && item->aac &&
        item->bandwidth > m->chosen[tier].bandwidth &&
        (item->url[0][0] || item->url[1][0] || item->url[2][0]))
        m->chosen[tier] = *item;
    return 0;
}

static int manifest_audio(size_t size, const char *expected_duration, int preferred_bandwidth, int rate_only)
{
    if (!*expected_duration || strlen(expected_duration) > 7 ||
        strspn(expected_duration, "0123456789") != strlen(expected_duration)) return 1;
    int expected = atoi(expected_duration);
    static struct audio_manifest m = {.object = {0, -1, -1, -1}, .array = -1, .backups = -1, .code = -1};
    xz_json_events events = {&m, search_byte, manifest_token, manifest_close};
    doc.source = input;
    if (xz_json_visit(&events, size) || m.code != 0 || m.preview || m.duration <= 0 ||
        m.duration > 7200000 || abs(m.duration - expected) > 3500) return 1;
    int count = 0, below_preference = 0;
    for (int rank = 0; rank < AUDIO_TIER_COUNT; ++rank) {
        int tier = 0;
        for (int i = 1; i < AUDIO_TIER_COUNT; ++i)
            if (m.chosen[i].bandwidth > m.chosen[tier].bandwidth) tier = i;
        int rate = m.chosen[tier].bandwidth;
        if (!rate) break;
        if (rate_only) return printf("%d\n", rate) < 0 || fflush(stdout) == EOF;
        if (rate < preferred_bandwidth) { below_preference = 1; break; }
        m.chosen[tier].bandwidth = 0;
        int emitted = 0;
        for (int i = 0; i < 3 && emitted < 2; ++i) {
            const char *url = m.chosen[tier].url[i];
            if (!*url) continue;
            puts(url);
            ++emitted;
            ++count;
        }
    }
    if (!count && below_preference) return AUDIO_BELOW_PREFERENCE;
    return !count || fflush(stdout) == EOF;
}
