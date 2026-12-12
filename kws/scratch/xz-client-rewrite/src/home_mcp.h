#ifndef XZ_HOME_MCP_H
#define XZ_HOME_MCP_H

#include "ws.h"
#include "../../../lx06-installer/runtime/common/music-feedback.h"
#include <sys/types.h>

#define XZ_HOME_VALUE_CAP 1024
#define XZ_HOME_BATCH_MAX 12
#define XZ_MCP_MAX_PROVIDERS 8
#define XZ_MCP_ONLY_MUSIC_RESULT 2
#define XZ_MCP_WAITING_FOR_USER 3

typedef enum {
    XZ_MUSIC_HANDOFF_NONE,
    XZ_MUSIC_HANDOFF_DRAIN_REPLY,
    XZ_MUSIC_HANDOFF_READY,
} xz_music_handoff;

typedef struct {
    char script[81];
    char tool[48];
    char description[161], channel_words[761];
    pid_t pid;
    int fd, handoff, early_reply, skip_title_enabled, skip_title_sent, weather_day;
    uint64_t deadline;
    char id[96];
    int voice_request, accepted, local_music_feedback;
    int music_progress_enabled, music_progress_replied;
    char music_progress_text[256];
    char command[16];
    uint64_t completed_at;
    char joined_ids[3][96];
    unsigned joined_count;
    char result_message[512];
    char skip_title[113];
    char reply[1024];
    size_t used;
    int retried_music_query;
    char music_retry_query[257];
} xz_mcp_provider;

typedef struct {
    const char *provider;
    pid_t pid;
    int fd;
    uint64_t deadline;
    uint64_t next_call;
    size_t used;
    char reply[3072];
    char id[96];
    char device[97], action[24], value[XZ_HOME_VALUE_CAP];
    uint64_t requested_at;
    int from_voice, accepted, forward_ack, adapter_code;
    int device_capabilities;
    int climate_queries;
    int require_ack, native_context, mixed_home, mixed_original, ordered_hvac;
    int parallel_ack, dispatch_gate;
    uint64_t parallel_wait_until;
    unsigned worker_starts, results_sent, modern_requests;
    uint64_t home_turn, ack_at, action_turn;
    uint64_t ack_sentence_turn, ack_boundary_at, ack_pcm_at;
    int ack_sentence_pcm, ack_sentence_sealed;
    size_t ack_pcm_offset;
    int ack_pcm_pending, ack_pcm_deferred, ack_drained, result_pending;
    int ack_fallback;
    char ack_sentence[192], ack_boundary_text[192], ack_user_text[384];
    uint64_t ack_wait_until, ack_wait_turn;
    uint64_t ack_refused_turn;
    char ack_joined_ids[3][96];
    unsigned ack_joined_count;
    char ack_id[96], ack_device[97], ack_action[24], ack_value[XZ_HOME_VALUE_CAP];
    char result_message[1536];
    char joined_ids[3][96];
    unsigned joined_count;
    char selected_home[81];
    char last_tool[48];
    xz_mcp_provider providers[XZ_MCP_MAX_PROVIDERS + 1]; /* includes the selected home provider's volume tool */
    unsigned provider_count;
    xz_mcp_provider *info_entry, *info_selected;
    int info_clock_only, info_lunar, info_weather_day;
    int info_latched, info_delivered, info_audio, info_prompted, info_finished;
    int info_skip_sentence, info_local_voice, info_wait_host;
    char info_expected[48], channel_utterance[512];
    uint64_t info_deadline;
    int news_intro, more_pages, news_retries, news_aborting, news_logged;
    unsigned catalog_pages, news_page;
    char info_wire[8192], info_message[4096];
    char news_wire[8192];
    xz_music_handoff music_handoff;
    int home_end_dialog;
    int home_handoff;
    int home_handoff_had_ack;
    uint64_t music_voice_at;
    char music_voice_query[257];
    char music_notice[256];
    char music_notice_artist[128];
    int music_notice_uses_tool, music_notice_after_progress;
    char music_progress[256];
    int music_progress_spoken;
} xz_home_mcp;

int xz_news_bad_number(const char *, const char *);
int xz_news_matches(const xz_home_mcp *, const char *);
int xz_news_speech(char *, size_t, const char *);
void xz_home_mcp_configure(xz_home_mcp *state, const char *provider);
void xz_local_mcp_configure(xz_home_mcp *state, const char *rows);
int xz_local_mcp_enabled(const xz_home_mcp *state);
const char *xz_local_info_voice(xz_home_mcp *, xz_ws *, const char *, uint64_t);
void xz_local_info_cancel(xz_home_mcp *);
int xz_local_info_poll(xz_home_mcp *, xz_ws *, const char *, uint64_t);
void xz_local_music_voice(xz_home_mcp *state, xz_ws *ws, const char *text, uint64_t now);
lx06_music_reply_status xz_home_mcp_music_reply(const xz_home_mcp *state, uint64_t now);
int xz_home_mcp_request(xz_home_mcp *state, xz_ws *ws, const char *session,
                     const char *message, size_t length, uint64_t now, int closing);
/* 1 submits an action, 2 reuses a match, -1 fails submission, 0 is unrelated. */
int xz_home_mcp_voice(xz_home_mcp *state, xz_ws *ws, const char *text, uint64_t now);
int xz_home_mcp_spoken_ack(xz_home_mcp *state, const char *text, uint64_t now);
int xz_home_mcp_ack_started(xz_home_mcp *state, uint64_t now);
int xz_home_mcp_watching_ack(const xz_home_mcp *state);
int xz_home_mcp_query_turn(const xz_home_mcp *state);
int xz_home_mcp_redundant_completion(const xz_home_mcp *state, const char *sentence);
int xz_home_mcp_ack_audio_expired(const xz_home_mcp *state, uint64_t now);
void xz_home_mcp_cancel_ack(xz_home_mcp *state);
int xz_home_mcp_poll(xz_home_mcp *state, xz_ws *ws, const char *session, uint64_t now);
void xz_home_mcp_close(xz_home_mcp *state);

#endif
