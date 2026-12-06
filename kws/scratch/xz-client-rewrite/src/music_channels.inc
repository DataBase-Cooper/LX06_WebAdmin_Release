#include "../../../lx06-installer/runtime/common/music-control-settings.h"

static int configured_music_request(const char *provider, const char *text, char query[257],
                                    const char **control) {
    char head[1026], file[8193], rules[LX06_MUSIC_CHANNEL_BYTES + 1];
    int fd = open_script(provider, head);
    if (fd < 0) return 0;
    close(fd);
    if (!strstr(head, "\n# LX06-MUSIC-MCP-CHANNEL: 1\n")) return 0;
    xz_json_doc doc;
    size_t count = read_provider_settings(provider, file, sizeof(file));
    int have_settings = count && !xz_json_parse(&doc, file, count);
    *control = lx06_music_control_from_settings(have_settings ? &doc : NULL, text);
    if (*control) return 1;
    if (lx06_music_is_configurable_control(text)) return -1;
    if (!have_settings || xz_json_get_string(&doc, doc.root, "mcp_channel_words", rules, sizeof(rules)))
        strcpy(rules, lx06_music_default_channels);
    return lx06_music_channels(rules, text, query) == 1 ? 1 : -1;
}
