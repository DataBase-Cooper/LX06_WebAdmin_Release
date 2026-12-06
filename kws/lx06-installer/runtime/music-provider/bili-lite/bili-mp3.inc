#define MINIMP3_ONLY_MP3
#define MINIMP3_NO_SIMD
#define MINIMP3_IMPLEMENTATION
#include "../../model-adapter/vendor/minimp3/minimp3.h"

static int convert_mp3(void)
{
    unsigned char input[16384];
    size_t used = stream_read(input, 10, 1);
    if (used != 10) return 0;
    if (!memcmp(input, "ID3", 3)) {
        if ((input[6] | input[7] | input[8] | input[9]) & 0x80) return 0;
        uint32_t tag = (uint32_t)input[6] << 21 | (uint32_t)input[7] << 14 |
                       (uint32_t)input[8] << 7 | input[9];
        if (input[5] & 0x10) tag += 10;
        if (tag > 256 * 1024 || !consume(tag, NULL)) return 0;
        used = 0;
    }
    mp3dec_t decoder;
    mp3dec_init(&decoder);
    int reached_end = 0;
    while (!reached_end || used) {
        if (!reached_end && used < sizeof(input) / 2) {
            size_t n = stream_read(input + used, sizeof(input) - used, 0);
            if (!n) reached_end = 1;
            used += n;
        }
        if (!used) break;
        int16_t samples[MINIMP3_MAX_SAMPLES_PER_FRAME];
        mp3dec_frame_info_t info = {0};
        int frames = mp3dec_decode_frame(&decoder, input, (int)used, samples, &info);
        if (info.frame_bytes <= 0 || (size_t)info.frame_bytes > used) return 0;
        if (frames > 0) {
            if (info.channels < 1 || info.channels > 2 || info.hz < 8000 || info.hz > 48000 ||
                !queue_decoded_pcm(samples, (unsigned)info.hz, (unsigned)info.channels, (unsigned)frames))
                return 0;
        }
        used -= (size_t)info.frame_bytes;
        memmove(input, input + info.frame_bytes, used);
    }
    if (!sample_rate || transfer_failed) return 0;
    uint64_t duration = decoded_frames * 1000 / sample_rate;
    uint64_t gap = duration > expected_ms ? duration - expected_ms : expected_ms - duration;
    return gap <= 2500;
}
