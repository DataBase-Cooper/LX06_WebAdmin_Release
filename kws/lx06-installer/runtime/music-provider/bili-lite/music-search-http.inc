/* Keep search sockets together so adding a catalogue does not multiply shell
 * instances, TLS-process stacks, or Keeper's per-process RSS accounting. */
#include "../../model-adapter/vendor/curl/curl.h"

enum { RACE_BODY_LIMIT = INPUT_LIMIT, RACE_CONNECTIONS = 7 };
struct search_transfer {
    CURL *easy;
    FILE *body;
    size_t received;
    char url[1536], pathname[448];
};

struct race_network {
    CURLM *multi;
    unsigned ready_order;
    char **args;
    char cookie_config[2080];
    int active, next, has_qishui;
    struct search_transfer transfers[RACE_LIMIT];
};

static int bili_search_config(const char *path, char config[2080]);
static int qishui_lyric_request(const char *title, char base[161], char hint[161]);

static size_t race_body(char *bytes, size_t size, size_t frames, void *opaque) {
    struct search_transfer *transfer = opaque;
    if (size && frames > (RACE_BODY_LIMIT - transfer->received) / size) return 0;
    size_t n = size * frames;
    size_t written = fwrite(bytes, 1, n, transfer->body);
    transfer->received += written;
    return written;
}

static int race_url(struct search_transfer *transfer, const char *route, const char *query, int album) {
    char *keyword = curl_easy_escape(transfer->easy, query, 0);
    if (!keyword) return 0;
    const char *pattern;
    if (!strcmp(route, "bilibili")) {
        pattern = "https://api.bilibili.com/x/web-interface/wbi/search/type?search_type=video&keyword=%s";
    } else if (!strcmp(route, "qs")) {
        pattern = "https://api.qishui.com/luna/sug?sug_scene=search_sug&q=%s";
    } else if (!strcmp(route, "kw")) {
        pattern = "https://oiapi.net/api/Kuwo?n=1&br=1&msg=%s";
    } else if (!strcmp(route, "mg")) {
        pattern = "https://app.u.nf.migu.cn/pc/resource/song/item/search/v1.0?pageNo=1&pageSize=8&text=%s";
    } else if (!strcmp(route, "tx")) {
        pattern = "https://c.y.qq.com/splcloud/fcgi-bin/smartbox_new.fcg?format=json&key=%s";
    } else if (!strcmp(route, "kg")) {
        pattern = "https://songsearch.kugou.com/song_search_v2?page=1&pagesize=8&keyword=%s";
    } else {
        pattern = album ? "https://music.163.com/api/search/get/web?type=10&limit=8&offset=0&s=%s" :
                          "https://music.163.com/api/search/get/web?type=1&limit=8&offset=0&s=%s";
    }
    int count = snprintf(transfer->url, sizeof(transfer->url), pattern, keyword);
    curl_free(keyword);
    return count > 0 && (size_t)count < sizeof(transfer->url);
}

static void race_transfer_free(CURLM *multi, struct search_transfer *transfer, int usable) {
    if (transfer->easy) {
        (void)curl_multi_remove_handle(multi, transfer->easy);
        curl_easy_cleanup(transfer->easy);
        transfer->easy = NULL;
    }
    if (transfer->body) {
        if (fclose(transfer->body)) usable = 0;
        transfer->body = NULL;
        if (!usable) (void)unlink(transfer->pathname);
    }
}

static int race_fetch_add(struct race_network *net, struct candidate *jobs, int i) {
    char **args = net->args;
    struct search_transfer *transfer = &net->transfers[i];
    const char *route = jobs[i].route;
    const char *title = args[jobs[i].corrected ? 13 : 8];
    const char *artist = args[jobs[i].corrected ? 14 : 9];
    char query[342], normalized[NUMBER_TITLE_CAP];
    int album = !strcmp(args[7], "album");
    int album_track = !strcmp(args[7], "album-song");
    int artist_pick = !strcmp(args[7], "artist");
    int bili = !strcmp(route, "bilibili");
    if (!artist_pick && !album && number_title(title, normalized)) title = normalized;
    if (artist_pick)
        snprintf(query, sizeof(query), "%s%s", artist, bili ? " 官方MV" : "");
    else
        snprintf(query, sizeof(query), "%s%s%s%s", artist, *artist ? " " : "",
                 (album || (album_track && bili)) ? args[10] : title,
                 bili && (album || album_track) ? " 专辑" : "");
    if (bili && !*net->cookie_config) { return 0; }
    int n = snprintf(transfer->pathname, sizeof(transfer->pathname), "%s/%s.http", args[5], jobs[i].key);
    if (n <= 0 || (size_t)n >= sizeof(transfer->pathname)) { return 0; }
    int fd = open(transfer->pathname, O_WRONLY | O_CREAT | O_EXCL | O_CLOEXEC | O_NOFOLLOW, 0600);
    if (fd < 0) { return 0; }
    transfer->body = fdopen(fd, "wb");
    if (!transfer->body) { close(fd); unlink(transfer->pathname); return 0; }
    char lyric_base[161], lyric_hint[161], lyric_query[326];
    const char *lookup = query;
    if (*artist && (!strcmp(route, "qs") || (bili && net->has_qishui)) &&
        qishui_lyric_request(title, lyric_base, lyric_hint)) {
        snprintf(lyric_query, sizeof(lyric_query), "%s %s", artist, lyric_base);
        lookup = lyric_query;
    }
    transfer->easy = curl_easy_init();
    if (!transfer->easy || !race_url(transfer, route, lookup, album)) {
        race_transfer_free(net->multi, transfer, 0);
        return 0;
    }
    curl_easy_setopt(transfer->easy, CURLOPT_URL, transfer->url);
    curl_easy_setopt(transfer->easy, CURLOPT_USERAGENT, "Mozilla/5.0");
    curl_easy_setopt(transfer->easy, CURLOPT_NOPROXY, "*");
    curl_easy_setopt(transfer->easy, CURLOPT_CONNECTTIMEOUT_MS, 2000L);
    curl_easy_setopt(transfer->easy, CURLOPT_TIMEOUT_MS, 4500L);
    curl_easy_setopt(transfer->easy, CURLOPT_NOSIGNAL, 1L);
    curl_easy_setopt(transfer->easy, CURLOPT_WRITEFUNCTION, race_body);
    curl_easy_setopt(transfer->easy, CURLOPT_WRITEDATA, transfer);
    if (bili) {
        curl_easy_setopt(transfer->easy, CURLOPT_REFERER, "https://www.bilibili.com/");
        curl_easy_setopt(transfer->easy, CURLOPT_COOKIE, net->cookie_config + 18);
    } else if (!strcmp(route, "tx")) {
        curl_easy_setopt(transfer->easy, CURLOPT_REFERER, "https://y.qq.com/");
    } else if (!strcmp(route, "wy")) {
        curl_easy_setopt(transfer->easy, CURLOPT_REFERER, "https://music.163.com/");
    }
    if (curl_multi_add_handle(net->multi, transfer->easy) != CURLM_OK) {
        race_transfer_free(net->multi, transfer, 0);
        return 0;
    }
    return 1;
}

static void race_fetch_fill(struct race_network *net, struct candidate *jobs, int count) {
    while (net->next < count && net->active < RACE_CONNECTIONS) {
        int i = net->next++;
        if (race_fetch_add(net, jobs, i)) ++net->active;
        else {
            jobs[i].finished = 1;
            fprintf(stderr, "music-search %s search-failed stage=search\n", jobs[i].key);
        }
    }
}

static int race_fetch_begin(struct race_network *net, struct candidate *jobs, int count, char **args) {
    if (curl_global_init(CURL_GLOBAL_DEFAULT)) return 0;
    net->multi = curl_multi_init();
    if (!net->multi) { curl_global_cleanup(); return 0; }
    if (curl_multi_setopt(net->multi, CURLMOPT_MAX_TOTAL_CONNECTIONS, (long)RACE_CONNECTIONS) != CURLM_OK) {
        curl_multi_cleanup(net->multi);
        curl_global_cleanup();
        return 0;
    }
    net->args = args;
    if (bili_search_config(args[12], net->cookie_config)) {
        size_t n = strlen(net->cookie_config);
        if (n > 2) net->cookie_config[n - 2] = 0;
    }
    for (int i = 0; i < count; ++i)
        net->has_qishui |= !strcmp(jobs[i].route, "qs");
    race_fetch_fill(net, jobs, count);
    return 1;
}

static void race_fetch_step(struct race_network *net, struct candidate *jobs, int count) {
    int running, count_messages;
    CURLMcode result;
    do {
        result = curl_multi_perform(net->multi, &running);
    } while (result == CURLM_CALL_MULTI_PERFORM);
    CURLMsg *message;
    while ((message = curl_multi_info_read(net->multi, &count_messages))) {
        if (message->msg != CURLMSG_DONE) continue;
        for (int i = 0; i < count; ++i) {
            struct search_transfer *transfer = &net->transfers[i];
            if (transfer->easy != message->easy_handle) continue;
            long status = 0;
            curl_easy_getinfo(transfer->easy, CURLINFO_RESPONSE_CODE, &status);
            int ok = message->data.result == CURLE_OK && status == 200 && transfer->received;
            if (!ok) fprintf(stderr, "music-search %s %s stage=search\n", jobs[i].key,
                message->data.result == CURLE_OPERATION_TIMEDOUT ? "timeout" : "search-failed");
            race_transfer_free(net->multi, transfer, ok);
            --net->active;
            jobs[i].metadata_ready = ok;
            if (ok) jobs[i].ready_order = ++net->ready_order;
            else jobs[i].finished = 1;
            break;
        }
    }
    if (result != CURLM_OK) {
        fprintf(stderr, "music-search transport multi-failed code=%d\n", (int)result);
        for (int i = 0; i < count; ++i) {
            struct search_transfer *transfer = &net->transfers[i];
            if (!transfer->body) continue;
            race_transfer_free(net->multi, transfer, 0);
            jobs[i].finished = 1;
            fprintf(stderr, "music-search %s search-failed stage=search\n", jobs[i].key);
        }
        while (net->next < count) {
            int i = net->next++;
            jobs[i].finished = 1;
            fprintf(stderr, "music-search %s search-failed stage=search\n", jobs[i].key);
        }
    } else {
        race_fetch_fill(net, jobs, count);
    }
}

static void race_fetch_end(struct race_network *net, int count) {
    if (!net->multi) return;
    for (int i = 0; i < count; ++i)
        race_transfer_free(net->multi, &net->transfers[i], 0);
    curl_multi_cleanup(net->multi);
    curl_global_cleanup();
}
