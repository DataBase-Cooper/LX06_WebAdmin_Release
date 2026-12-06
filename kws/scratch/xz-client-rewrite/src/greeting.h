#ifndef XZ_GREETING_H
#define XZ_GREETING_H

#include "player.h"
#include <stdio.h>
#include <opus/opus.h>

typedef struct {
    const char *url, *device, *client, *token;
    int timeout;
} xz_greeting_account;

typedef struct {
    FILE *file;
    unsigned rate;
} xz_greeting_clip;

int xz_greeting_token(const xz_greeting_account *, char token[513]);
/* No audio device is used by configuration/status/generation. */
int xz_greeting_config(const xz_greeting_account *, const char *action,
                       const char *preview, const char *program, const char *device);
int xz_greeting_wave(const xz_greeting_account *,const char *preview);
/* True when there is a configured greeting; the clip can be missing. */
int xz_greeting_prepare(const xz_greeting_account *, xz_greeting_clip *);
/* Feed the cached Opus clip into the same bounded PCM writer as a reply.
 * Call pump from the microphone worker while the greeting is active. */
typedef struct {
    OpusDecoder *decoder;
    unsigned packets;
    int finished;
} xz_greeting_stream;

#define XZ_GREETING_PLAYBACK_TIMEOUT_MS 13000u
int xz_greeting_stream_start(xz_greeting_stream *, xz_greeting_clip *,
                             xz_player *, const char *, const char *);
int xz_greeting_stream_pump(xz_greeting_stream *, xz_greeting_clip *, xz_player *);
void xz_greeting_stream_close(xz_greeting_stream *);
void xz_greeting_retry(const char *program,const char *device);
void xz_greeting_close(xz_greeting_clip *);

#endif
