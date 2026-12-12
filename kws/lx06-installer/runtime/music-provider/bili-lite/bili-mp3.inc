/* Full-length Douyin soundtracks share the lane, preflight, volume,
 * interruption and download budget with AAC. No file-sized buffering. */
#define MINIMP3_ONLY_MP3
#define MINIMP3_IMPLEMENTATION
#define MINIMP3_NO_SIMD
#include "../../model-adapter/vendor/minimp3/minimp3.h"

static int convert_mp3(const unsigned char head[8])
{
    unsigned char data[8192];
    int16_t pcm[MINIMP3_MAX_SAMPLES_PER_FRAME];
    mp3dec_t dec = {0};
    size_t have = 8;
    memcpy(data,head,have);
    if (!memcmp(head,"ID3",3)) {
        if (stream_read(data+8,2,1)!=2) return 0;
        unsigned skip=0;
        for (int i=6;i<10;i++) {
            if (data[i]&128) return 0;
            skip=(skip<<7)|data[i];
        }
        if (skip>256*1024) return 0;
        while (skip) {
            unsigned n=skip>sizeof(data)?sizeof(data):skip;
            if (stream_read(data,n,1)!=n) return 0;
            skip-=n;
        }
        have=0;
    }
    mp3dec_init(&dec);
    int eof=0;
    for (;;) {
        while (!eof && have<sizeof(data)) {
            uint64_t ms=sample_rate ? decoded_frames*1000/sample_rate : 0;
            size_t n=1;
            if (probe_replaying && probe_prefix) n=probe_size-probe_offset;
            else if (stream_end>stream_at) n=stream_end-stream_at;
            if (n>sizeof(data)-have) n=sizeof(data)-have;
            size_t got=stream_read(data+have,n,ms+3000<expected_ms);
            have+=got;
            if (got<n) eof=1;
        }
        if (!have) break;
        mp3dec_frame_info_t frame={0};
        int samples=mp3dec_decode_frame(&dec,data,(int)have,pcm,&frame);
        if (frame.frame_bytes<=0 || (size_t)frame.frame_bytes>have) return 0;
        if (samples>0) {
            struct stream_info info={.sample_rate=frame.hz,.channels=frame.channels,.frame_size=samples};
            if (frame.layer!=3 || !submit_decoded_pcm(&info,pcm)) return 0;
        } else if (!eof && !decoded_frames && frame.frame_bytes>4096) return 0;
        have-=(size_t)frame.frame_bytes;
        memmove(data,data+frame.frame_bytes,have);
    }
    return !transfer_failed && sample_rate && decoded_frames*1000/sample_rate+3000>=expected_ms;
}
