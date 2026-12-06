#ifndef LX06_MUSIC_REFERENCE_H
#define LX06_MUSIC_REFERENCE_H

#include <stdint.h>

#define LX06_MUSIC_REFERENCE_PATH "/tmp/lx06-xz-first-music.sock"
#define LX06_MUSIC_REFERENCE_MAGIC UINT32_C(0x4d525831)
#define LX06_MUSIC_REFERENCE_RATE 4000u
#define LX06_MUSIC_REFERENCE_SAMPLES 224u

struct lx06_music_reference {
    uint32_t magic, sequence, producer, samples;
    int16_t pcm[LX06_MUSIC_REFERENCE_SAMPLES];
};

#endif
