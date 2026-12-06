/* Real incremental verifier harness. Input fixtures only; no device access. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "../hooks/upgrade/ota-stream.h"
int main(int argc, char **argv) {
    unsigned char block[65536];
    size_t chunk, n;
    FILE *f;
    ota_stream *s;
    const ota_manifest *m;
    if (argc != 3 || !(chunk = (size_t)strtoul(argv[1], NULL, 10)) || chunk > sizeof(block)) return 2;
    f = fopen(argv[2], "rb");
    if (!f) { fprintf(stderr, "error: input\n"); return 1; }
    if (ota_stream_storage() > 8192) return 3;
    s = ota_stream_new();
    if (!s) return 2;
    if (ota_stream_manifest(s)) return 3; /* no premature success */
    while ((n = fread(block, 1, chunk, f)) != 0) {
        if (ota_stream_feed(s, block, n)) goto bad;
        if (ota_stream_manifest(s)) return 3; /* EOF still required */
    }
    if (ferror(f) || ota_stream_finish(s)) goto bad;
    m = ota_stream_manifest(s);
    if (!m || ota_stream_finish(s)) return 3; /* finish is idempotent */
    printf("{\"ok\":true,\"version\":\"%s\"}\n", m->version);
    if (!ota_stream_feed(s, block, 1) || ota_stream_manifest(s)) return 3;
    ota_stream_free(s); fclose(f); return 0;
bad:
    fprintf(stderr, "error: %s\n", ota_stream_error(s));
    /* Errors are sticky: more input or a second EOF cannot rescue an invalid stream. */
    if (!ota_stream_feed(s, block, 1) || !ota_stream_finish(s) || ota_stream_manifest(s)) return 3;
    ota_stream_free(s); fclose(f); return 1;
}
