#define _POSIX_C_SOURCE 200809L
#include "greeting.h"
#include "event.h"
#include "json.h"
#include "opus_codec.h"
#include "protocol.h"
#include "ws.h"

#include <dirent.h>
#include <errno.h>
#include <fcntl.h>
#include <openssl/rand.h>
#include <openssl/sha.h>
#include <opus/opus.h>
#include <signal.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <sys/file.h>
#include <sys/resource.h>
#include <sys/stat.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>
#include "greeting-retry.inc"

#define GREETING_ROWS 5
#define GREETING_TEXT 121
#define GREETING_PACKETS 150
#define GREETING_PACKET 1275
#define GREETING_BYTES (32u * 1024u)
#ifndef XZ_GREETING_SYNTH_PATH
#define XZ_GREETING_SYNTH_PATH "/usr/bin/lx06-model-audio"
#endif

typedef struct {
    char text[GREETING_TEXT];
    char key[65];
    char id[65];
} greeting_row;

static uint64_t now_ms(void) {
    struct timespec now;
    clock_gettime(CLOCK_MONOTONIC, &now);
    return (uint64_t)now.tv_sec * 1000 + now.tv_nsec / 1000000;
}

static int read_rows(const xz_greeting_account *a, const char *value,
                     greeting_row rows[GREETING_ROWS],const char *wanted_id) {
    if (!value || !*value || !strcmp(value, "[]")) return 0;
    if (strlen(value)>2048) return -1;
    char wrapped[2064];
    int size=snprintf(wrapped,sizeof(wrapped),"{\"rows\":%s}",value);
    xz_json_doc doc;
    if (size<0 || (size_t)size>=sizeof(wrapped) || xz_json_parse(&doc,wrapped,(size_t)size)) return -1;
    int array=xz_json_object_get(&doc,doc.root,"rows");
    if (array<0 || doc.tokens[array].type!=XZ_JSON_ARRAY) return -1;
    int count=0;
    for (int node=doc.tokens[array].first_child; node>=0; node=doc.tokens[node].next_sibling) {
        if (count==GREETING_ROWS) return -1;
        int fields=xz_json_object_get(&doc,node,"fields");
        greeting_row *row=&rows[count];
        if (fields<0 || xz_json_get_string(&doc,node,"id",row->id,sizeof(row->id)) ||
            xz_json_get_string(&doc,fields,"text",row->text,sizeof(row->text))) return -1;
        if (wanted_id && strcmp(wanted_id,row->id)) continue;
        /* Trim blank rows and avoid store/play duplicates. */
        char *text=row->text;
        size_t trim=strspn(text," \t\r\n");
        memmove(text,text+trim,strlen(text+trim)+1);
        size_t len=strlen(text);
        while (len && strchr(" \t\r\n",text[len-1])) text[--len]=0;
        if (!len) continue;
        for (size_t i=0;i<len;++i)
            if ((unsigned char)text[i]<32 || text[i]==127) return -1;
        char identity[2048];
        int bytes=snprintf(identity,sizeof(identity),"XZG2\n%s\n%s\n%s\n%s",
                           a->url,a->device,a->client,text);
        if (bytes<0 || (size_t)bytes>=sizeof(identity)) return -1;
        unsigned char sha[SHA256_DIGEST_LENGTH];
        if (!SHA256((unsigned char *)identity,(size_t)bytes,sha)) return -1;
        for (size_t i=0;i<sizeof(sha);++i) snprintf(row->key+2*i,3,"%02x",sha[i]);
        int i=0;
        while (i<count && strcmp(rows[i].key,row->key)) ++i;
        if (i==count) ++count;
    }
    return count;
}

static int open_cache(int create) {
    const char *base=getenv("XZ_HOME");
    if (!base || !*base) return -1;
    int parent=open(base,O_RDONLY|O_DIRECTORY|O_CLOEXEC|O_NOFOLLOW);
    if (parent<0) return -1;
    int fd=-1;
    int can_open=1;
    if (create) {
        mode_t mask=umask(0077);
        can_open=!mkdirat(parent,"greetings",0700) || errno==EEXIST;
        umask(mask);
    }
    if (can_open)
        fd=openat(parent,"greetings",O_RDONLY|O_DIRECTORY|O_CLOEXEC|O_NOFOLLOW);
    int error=errno;
    close(parent);
    if (fd<0) {errno=error;return -1;}
    struct stat st;
    if (fstat(fd,&st) || st.st_uid!=geteuid() || (st.st_mode&0777)!=0700) {
        close(fd);
        errno=EACCES;
        return -1;
    }
    return fd;
}

static int read_clip(int dir,const char *key,xz_greeting_clip *clip) {
    int fd=openat(dir,key,O_RDONLY|O_NOFOLLOW|O_CLOEXEC|O_NONBLOCK);
    if (fd<0) return -1;
    struct stat st;
    if (fstat(fd,&st) || !S_ISREG(st.st_mode) || st.st_uid!=geteuid() ||
        (st.st_mode&0777)!=0600 || st.st_size<9 || st.st_size>(off_t)GREETING_BYTES) {
        close(fd);
        return -1;
    }
    FILE *file=fdopen(fd,"rb");
    if (!file) {close(fd);return -1;}
    unsigned char header[5];
    if (fread(header,1,sizeof(header),file)!=sizeof(header) || memcmp(header,"XZG1",4) ||
        (header[4]!=16 && header[4]!=24)) {fclose(file);return -1;}
    unsigned count=0;
    for (off_t at=5; at<st.st_size;) {
        unsigned char size_bytes[2];
        if (fread(size_bytes,1,2,file)!=2) {fclose(file);return -1;}
        unsigned size=size_bytes[0]*256u+size_bytes[1];
        at+=(off_t)size+2;
        if (!size || size>GREETING_PACKET || at>st.st_size ||
            ++count>GREETING_PACKETS || fseek(file,(long)size,SEEK_CUR)) {fclose(file);return -1;}
    }
    if (!count || fseek(file,5,SEEK_SET)) {fclose(file);return -1;}
    clip->file=file;
    clip->rate=header[4]*1000u;
    return 0;
}

void xz_greeting_close(xz_greeting_clip *clip) {
    if (clip->file) fclose(clip->file);
    clip->file=NULL;
}

static void previous_key(const char *path,char key[65]) {
    if (!path || !*path) return;
    int fd=open(path,O_RDONLY|O_CLOEXEC|O_NOFOLLOW|O_NONBLOCK);
    if (fd<0) return;
    struct stat st;
    if (!fstat(fd,&st) && S_ISREG(st.st_mode) && st.st_uid==geteuid() &&
        (st.st_mode&0777)==0600 && st.st_size==64 && read(fd,key,64)!=64)
        key[0]=0;
    close(fd);
}

static void remember_key(const char *path,const char *key) {
    if (!path || !*path) return;
    char pending[512];
    int len=snprintf(pending,sizeof(pending),"%s.XXXXXX",path);
    if (len<0 || (size_t)len>=sizeof(pending)) return;
    int fd=mkstemp(pending);
    if (fd<0) return;
    int complete=write(fd,key,64)==64;
    if (!close(fd) && complete && !rename(pending,path)) return;
    unlink(pending);
}

int xz_greeting_prepare(const xz_greeting_account *a,xz_greeting_clip *clip) {
    greeting_row rows[GREETING_ROWS];
    int count=read_rows(a,getenv("XZ_WAKE_GREETINGS"),rows,NULL);
    if (count<=0) return 0;
    int dir=open_cache(0);
    if (dir<0) return 1;
    unsigned random=(unsigned)now_ms() ^ (unsigned)getpid();
    (void)RAND_bytes((unsigned char *)&random,sizeof(random));
    unsigned first=random%(unsigned)count;
    const char *recent=getenv("XZ_GREETING_RECENT");
    char previous[65]={0};
    previous_key(recent,previous);
    const char *selected=NULL;
    int result=-1;
    for (int i=0;i<count;++i) {
        const char *key=rows[(first+(unsigned)i)%(unsigned)count].key;
        if (count>1 && !strcmp(key,previous)) continue;
        if (!(result=read_clip(dir,key,clip))) {selected=key;break;}
    }
    if (!selected && *previous) {
        for (int i=0;i<count;++i)
            if (!strcmp(previous,rows[i].key) && !(result=read_clip(dir,rows[i].key,clip))) {
                selected=rows[i].key;
                break;
            }
    }
    if (selected) remember_key(recent,selected);
    close(dir);
    return 1;
}

int xz_greeting_stream_start(xz_greeting_stream *stream, xz_greeting_clip *clip,
                             xz_player *player, const char *program, const char *device)
{
    int error;
    stream->decoder=opus_decoder_create((int)clip->rate,1,&error);
    if (!stream->decoder || error!=OPUS_OK ||
        xz_player_start(player,program,device,(int)clip->rate)) {
        xz_greeting_stream_close(stream);
        return -1;
    }
    return 0;
}

int xz_greeting_stream_pump(xz_greeting_stream *stream, xz_greeting_clip *clip, xz_player *player)
{
    enum { HIGH_WATER=16384, PACKETS_PER_PUMP=6 };
    if (stream->finished) return 0;
    for (unsigned i=0;i<PACKETS_PER_PUMP && xz_player_queued(player)<HIGH_WATER;++i) {
        int hi=fgetc(clip->file);
        if (hi==EOF) {
            if (!stream->packets || ferror(clip->file) || xz_player_finish(player)) return -1;
            stream->finished=1;
            return 0;
        }
        int lo=fgetc(clip->file);
        unsigned size=(unsigned)hi*256u+(unsigned)(lo<0 ? 0 : lo);
        if (lo<0 || !size || size>GREETING_PACKET || ++stream->packets>GREETING_PACKETS) return -1;
        unsigned char packet[GREETING_PACKET];
        int16_t pcm[1440];
        if (fread(packet,1,size,clip->file)!=size) return -1;
        int samples=opus_decode(stream->decoder,packet,(int)size,pcm,(int)(clip->rate*60/1000),0);
        if (samples<=0 || xz_player_write(player,pcm,(size_t)samples*sizeof(pcm[0]))) return -1;
    }
    return 0;
}

void xz_greeting_stream_close(xz_greeting_stream *stream)
{
    if (stream->decoder) opus_decoder_destroy(stream->decoder);
    stream->decoder=NULL;
}

static int play_to_end(xz_greeting_clip *clip,const char *program,const char *device)
{
    xz_player player;
    if (xz_player_init(&player)) return -1;
    xz_greeting_stream stream={0};
    int failed=xz_greeting_stream_start(&stream,clip,&player,program,device);
    uint64_t deadline=now_ms()+XZ_GREETING_PLAYBACK_TIMEOUT_MS;
    int exit_code=0;
    while (!failed && !xz_player_poll(&player,&exit_code) && now_ms()<deadline) {
        failed=xz_greeting_stream_pump(&stream,clip,&player);
        struct timespec pause={0,20000000};
        nanosleep(&pause,NULL);
    }
    failed|=exit_code!=0 || !xz_player_poll(&player,&exit_code);
    xz_greeting_stream_close(&stream);
    xz_player_destroy(&player);
    return failed ? -1 : 0;
}

static void wave_put32(unsigned char *out,uint32_t value) {
    for (unsigned i=0;i<4;++i) out[i]=(unsigned char)(value>>(i*8));
}

static int emit_wave(xz_greeting_clip *clip) {
    int error, result=-1;
    OpusDecoder *decoder=opus_decoder_create((int)clip->rate,1,&error);
    if (!decoder || error!=OPUS_OK) return -1;
    unsigned bytes=0;
    for (unsigned pass=0;pass<2;++pass) {
        int hi;
        while ((hi=fgetc(clip->file))!=EOF) {
            int lo=fgetc(clip->file);
            unsigned size=(unsigned)hi*256u+(unsigned)(lo<0 ? 0 : lo);
            unsigned char packet[GREETING_PACKET];
            int16_t pcm[1440];
            if (lo<0 || !size || size>sizeof(packet) || fread(packet,1,size,clip->file)!=size) goto done;
            if (!pass) {
                int samples=opus_packet_get_nb_samples(packet,(int)size,(int)clip->rate);
                if (samples<=0 || (size_t)samples>sizeof(pcm)/sizeof(*pcm)) goto done;
                bytes+=(unsigned)samples*2;
            } else {
                int samples=opus_decode(decoder,packet,(int)size,pcm,(int)(clip->rate*60/1000),0);
                if (samples<=0 || fwrite(pcm,sizeof(*pcm),(size_t)samples,stdout)!=(size_t)samples) goto done;
            }
        }
        if (ferror(clip->file)) goto done;
        if (!pass) {
            unsigned char wav[44] = {
                'R','I','F','F',0,0,0,0,'W','A','V','E','f','m','t',' ',
                16,0,0,0,1,0,1,0,0,0,0,0,0,0,0,0,2,0,16,0,'d','a','t','a',0,0,0,0
            };
            wave_put32(wav+4,bytes+36);
            wave_put32(wav+24,clip->rate);
            wave_put32(wav+28,clip->rate*2);
            wave_put32(wav+40,bytes);
            if (!bytes || fseek(clip->file,5,SEEK_SET) || fwrite(wav,1,sizeof(wav),stdout)!=sizeof(wav)) goto done;
        }
    }
    result=fflush(stdout);
done:
    opus_decoder_destroy(decoder);
    return result;
}

int xz_greeting_wave(const xz_greeting_account *account,const char *preview) {
    greeting_row requested[GREETING_ROWS], saved[GREETING_ROWS];
    if (read_rows(account,preview,requested,NULL)!=1) return 2;
    if (read_rows(account,getenv("XZ_WAKE_GREETINGS"),saved,requested[0].id)!=1 ||
        strcmp(requested[0].key,saved[0].key)) return 3;
    int dir=open_cache(0);
    if (dir<0) return 4;
    xz_greeting_clip clip={0};
    int status=read_clip(dir,saved[0].key,&clip) ? 4 : emit_wave(&clip) ? 5 : 0;
    xz_greeting_close(&clip);
    close(dir);
    return status;
}

void xz_greeting_retry(const char *program,const char *device) {
    xz_greeting_clip clip={.file=fmemopen((void *)retry_prompt,sizeof(retry_prompt),"rb"),.rate=16000};
    if (clip.file) (void)play_to_end(&clip,program,device);
    xz_greeting_close(&clip);
}

int xz_greeting_token(const xz_greeting_account *a,char token[513]) {
    if (a->token && *a->token && strncmp(a->token,"REPLACE_WITH_",13)) {
        size_t len=strlen(a->token);
        if (len>512) return -1;
        memcpy(token,a->token,len+1);
        return 0;
    }
    const char *script=getenv("XZ_TOKEN_SCRIPT");
    if (!script || !*script) {token[0]=0;return 0;}
    int pipe_fd[2];
    if (pipe(pipe_fd)) return -1;
    pid_t child=fork();
    if (child==0) {
        close(pipe_fd[0]);
        if (dup2(pipe_fd[1],STDOUT_FILENO)<0) _exit(127);
        close(pipe_fd[1]);
        execl("/bin/sh","sh",script,"--ota-token",(char *)NULL);
        _exit(127);
    }
    close(pipe_fd[1]);
    size_t size=0;
    while (child>0 && size<513) {
        ssize_t n=read(pipe_fd[0],token+size,513-size);
        if (n<0 && errno==EINTR) continue;
        if (n<=0) break;
        size+=(size_t)n;
    }
    close(pipe_fd[0]);
    int status;
    pid_t waited;
    if (child<0) return -1;
    do {waited=waitpid(child,&status,0);} while (waited<0 && errno==EINTR);
    if (waited!=child || !WIFEXITED(status) || WEXITSTATUS(status) || !size || size>512) return -1;
    token[size]=0;
    return strspn(token,"abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789._~+/=-")==size ? 0 : -1;
}

static unsigned wave_u32(const unsigned char *p) {
    return (unsigned)p[0] | (unsigned)p[1]<<8 | (unsigned)p[2]<<16 | (unsigned)p[3]<<24;
}

/* The firmware helper emits canonical mono s16le WAV. Send one Opus frame
 * at a time without subscribing to the device microphone. */
static int send_synthesized(FILE *wave,xz_ws *uplink) {
    unsigned char header[44], packet[GREETING_PACKET], raw[1920];
    int16_t frame[960];
    xz_opus_codec codec={0};
    if (fread(header,1,sizeof(header),wave)!=sizeof(header) ||
        memcmp(header,"RIFF",4) || memcmp(header+8,"WAVEfmt ",8) ||
        wave_u32(header+16)!=16 || memcmp(header+20,"\x01\x00\x01\x00",4) ||
        memcmp(header+32,"\x02\x00\x10\x00""data",8)) return -1;
    unsigned rate=wave_u32(header+24), remaining=wave_u32(header+40);
    if (rate!=16000 || !remaining || remaining%2 ||
        remaining>rate*60u/1000u*2u*GREETING_PACKETS ||
        wave_u32(header+4)!=remaining+36 ||
        xz_opus_codec_init_input(&codec,(int)rate)) return -1;
    int result=-1, voiced=0;
    size_t samples=rate*60u/1000u;
    while (remaining) {
        size_t bytes=remaining<2*samples ? remaining : 2*samples;
        if (fread(raw,1,bytes,wave)!=bytes) goto done;
        memset(frame,0,sizeof(frame));
        for (size_t i=0;i<bytes/2;++i) {
            frame[i]=(int16_t)((unsigned)raw[2*i] | (unsigned)raw[2*i+1]<<8);
            if (frame[i]>64 || frame[i]<-64) voiced=1;
        }
        int size=xz_opus_encode(&codec,frame,samples,packet,sizeof(packet));
        if (size<=0 || xz_ws_send_binary(uplink,packet,(size_t)size)) goto done;
        remaining-=(unsigned)bytes;
    }
    if (voiced && fgetc(wave)==EOF && !ferror(wave)) result=0;
done:
    xz_opus_codec_destroy(&codec);
    return result;
}

static FILE *synthesized_wave(const char *text) {
    FILE *wave=tmpfile();
    if (!wave) return NULL;
    int input[2], result=-1;
    if (pipe(input)) {fclose(wave);return NULL;}
    size_t length=strlen(text);
    ssize_t sent=write(input[1],text,length);
    close(input[1]);
    pid_t child=sent==(ssize_t)length ? fork() : -1;
    if (!child) {
        int fd=fileno(wave);
        struct rlimit limit={44u+24000u*2u*9u,44u+24000u*2u*9u};
        if (setrlimit(RLIMIT_FSIZE,&limit) || dup2(input[0],STDIN_FILENO)<0 ||
            dup2(fd,STDOUT_FILENO)<0) _exit(127);
        close(input[0]);
        close(fd);
        execl(XZ_GREETING_SYNTH_PATH,XZ_GREETING_SYNTH_PATH,"--synthesize",(char *)NULL);
        _exit(127);
    }
    close(input[0]);
    if (child>0) {
        int status;
        pid_t waited;
        uint64_t deadline=now_ms()+12000;
        do {
            waited=waitpid(child,&status,WNOHANG);
            if (waited<0 && errno==EINTR) waited=0;
            if (!waited) nanosleep(&(struct timespec){0,30000000},NULL);
        } while (!waited && now_ms()<deadline);
        if (!waited) {
            kill(child,SIGKILL);
            while (waitpid(child,&status,0)<0 && errno==EINTR) {}
        } else if (waited==child && WIFEXITED(status) && !WEXITSTATUS(status) && !fseek(wave,0,SEEK_SET)) {
            result=0;
        }
    }
    if (!result) return wave;
    fclose(wave);
    return NULL;
}

static unsigned utf8_characters(const char *text) {
    unsigned count=0;
    for (const unsigned char *c=(const unsigned char *)text;*c;++c)
        count+=(*c&0xc0)!=0x80;
    return count;
}

static size_t utf8_step(const char *s) {
    unsigned char c=(unsigned char)*s;
    if (!c) return 0;
    size_t n=1;
    if ((c&0xe0)==0xc0) n=2;
    else if ((c&0xf0)==0xe0) n=3;
    else if ((c&0xf8)==0xf0) n=4;
    for (size_t i=1;i<n;++i)
        if (((unsigned char)s[i]&0xc0)!=0x80) return 1;
    return n;
}

static int is_ignored_punct(const char *s,size_t n) {
    if (n==1) {
        unsigned char c=(unsigned char)s[0];
        return c<=0x20 || strchr("!?,.;:'\"()[]{}<>~-_/`|\\",c)!=NULL;
    }
    if (n==2) {
        return !memcmp(s,"\xc2\xa0",2) || !memcmp(s,"\xc2\xb7",2);
    }
    if (n==3) {
        static const char *const punct[]={
            "\xe3\x80\x80","\xe3\x80\x81","\xe3\x80\x82","\xe3\x80\x8a","\xe3\x80\x8b",
            "\xe3\x80\x8c","\xe3\x80\x8d","\xe3\x80\x8e","\xe3\x80\x8f","\xe3\x80\x90",
            "\xe3\x80\x91","\xe2\x80\x94","\xe2\x80\x98","\xe2\x80\x99","\xe2\x80\x9c",
            "\xe2\x80\x9d","\xe2\x80\xa6","\xef\xbc\x81","\xef\xbc\x88","\xef\xbc\x89",
            "\xef\xbc\x8c","\xef\xbc\x9a","\xef\xbc\x9b","\xef\xbc\x9f","\xef\xbd\x9e"
        };
        for (size_t i=0;i<sizeof(punct)/sizeof(punct[0]);++i)
            if (!memcmp(s,punct[i],3)) return 1;
    }
    return 0;
}

static void normalize_greeting(const char *src,char *dst,size_t cap,unsigned *out_chars) {
    size_t used=0;
    unsigned chars=0;
    while (src && *src) {
        size_t n=utf8_step(src);
        if (!n) break;
        if (!is_ignored_punct(src,n) && used+n<cap) {
            if (n==1 && src[0]>='A' && src[0]<='Z') dst[used]=(char)(src[0]+32);
            else memcpy(dst+used,src,n);
            used+=n;
            ++chars;
        }
        src+=n;
    }
    if (cap) dst[used]=0;
    if (out_chars) *out_chars=chars;
}

static int contains_utf8_char(const char *haystack,const char *ch,size_t ch_len) {
    while (*haystack) {
        size_t n=utf8_step(haystack);
        if (!n) break;
        if (n==ch_len && !memcmp(haystack,ch,ch_len)) return 1;
        haystack+=n;
    }
    return 0;
}

/* Reject meta-confusion ("你要我复述什么呀"), prompt leakage, or runaway
 * monologues while allowing natural small phrasing variations in Xiaozhi's voice. */
static int greeting_transcript_ok(const char *expected,const char *actual,int packets) {
    if (!actual || !*actual) return packets>0 && packets<=85;
    static const char *const bad_phrases[]={
        "复述","重复","朗读","读出","原样","这句话","引号","只说","不要加",
        "什么呀","什么呢","说什么","听不清","没听清","听不懂","没听懂",
        "没明白","什么意思","你要我","你想让我","让我说","叫我说","干嘛让我",
        "不好意思","抱歉","对不起","出错","失败","无法","请再说","再说一遍"
    };
    for (size_t i=0;i<sizeof(bad_phrases)/sizeof(bad_phrases[0]);++i) {
        if (strstr(actual,bad_phrases[i]) && !strstr(expected,bad_phrases[i])) return 0;
    }
    char exp_norm[GREETING_TEXT], act_norm[512];
    unsigned exp_n=0, act_n=0;
    normalize_greeting(expected,exp_norm,sizeof(exp_norm),&exp_n);
    normalize_greeting(actual,act_norm,sizeof(act_norm),&act_n);
    if (!act_n) return 0;
    if (!exp_n) return act_n<=12 && packets<=75;
    unsigned max_chars=exp_n+(exp_n<=4 ? 4u : 6u);
    int max_packets=exp_n<=6 ? 75 : GREETING_PACKETS;
    if (act_n>max_chars || packets>max_packets) return 0;
    unsigned matched=0;
    for (const char *p=exp_norm;*p;) {
        size_t n=utf8_step(p);
        if (!n) break;
        if (contains_utf8_char(act_norm,p,n)) ++matched;
        p+=n;
    }
    return matched>0 && matched*3>=exp_n*2;
}

/* Keep the complete response in the bound Xiaozhi voice. Use clear, concise
 * instructions within the 15-character detect ceiling, escalating to manual
 * Opus uplink for longer greetings or retries, and validate the spoken text. */
static const char *generate_attempt(const xz_greeting_account *a,const char *token,
                                    const char *text,int attempt,FILE *out,
                                    char *transcript,size_t transcript_cap,
                                    int *out_packets,int *out_retryable) {
    char json[1024], prompt[384], session[96];
    unsigned chars=utf8_characters(text);
    int use_detect=0;
    FILE *request=NULL;
    if (transcript && transcript_cap) transcript[0]=0;
    if (out_packets) *out_packets=0;
    if (out_retryable) *out_retryable=0;

    if (attempt==0 && chars<=11) {
        use_detect=1;
        snprintf(prompt,sizeof(prompt),"请只说：%.*s",GREETING_TEXT-1,text);
    } else if (attempt==1 && chars<=10) {
        use_detect=1;
        snprintf(prompt,sizeof(prompt),"请直接说：%.*s",GREETING_TEXT-1,text);
    } else {
        if (attempt==0) snprintf(prompt,sizeof(prompt),"请只读出这句话：%.*s",GREETING_TEXT-1,text);
        else if (attempt==1) snprintf(prompt,sizeof(prompt),"请你原样读出这句话，不要加其他字：%.*s",GREETING_TEXT-1,text);
        else snprintf(prompt,sizeof(prompt),"请你只读出这句话，不要加任何多余的话：%.*s",GREETING_TEXT-1,text);
        request=synthesized_wave(prompt);
        if (!request) {
            if (chars<=9) {
                use_detect=1;
                snprintf(prompt,sizeof(prompt),"请原样读出：%.*s",GREETING_TEXT-1,text);
            } else {
                return "无法为小智准备朗读请求";
            }
        }
    }
    xz_ws ws;
    if (xz_ws_connect(&ws,a->url,a->device,a->client,token,a->timeout)) {
        if (request) fclose(request);
        return "连接小智失败";
    }
    const char *error="无法发送连接请求";
    int type, hello_ok=0, started=0, packets=0;
    size_t len, written=5, t_used=0;
    unsigned char *data=malloc(XZ_WS_MAX_MESSAGE);
    if (!data || xz_protocol_build_hello(json,sizeof(json),0,0) || xz_ws_send_text(&ws,json))
        goto done;
    uint64_t deadline=now_ms()+12000;
    while (now_ms()<deadline) {
        int ready=xz_ws_receive(&ws,&type,data,XZ_WS_MAX_MESSAGE,&len,100);
        if (ready<0 || (ready && type==XZ_WS_CLOSED)) {
            error=hello_ok ? "问候音频传输中断" : "小智在握手前断开";
            break;
        }
        error=!hello_ok ? "等待小智握手超时" : started ? "等待小智完成朗读超时" :
            "小智未开始朗读";
        if (!ready) continue;
        if (!hello_ok) {
            xz_hello hello;
            error="小智返回的握手格式不受支持";
            if (type!=XZ_WS_TEXT || xz_protocol_parse_server_hello((char *)data,len,&hello,session,sizeof(session)) ||
                (hello.sample_rate!=16000 && hello.sample_rate!=24000) || hello.version!=1 || hello.channels!=1)
                break;
            unsigned char header[]={'X','Z','G','1',(unsigned char)(hello.sample_rate/1000)};
            error="无法写入问候音频缓存";
            if (fwrite(header,1,sizeof(header),out)!=sizeof(header)) break;
            error="无法发送朗读请求";
            if (xz_protocol_build_listen(json,sizeof(json),session,"start",use_detect ? "auto" : "manual") ||
                xz_ws_send_text(&ws,json)) break;
            if (use_detect) {
                if (xz_protocol_build_detect(json,sizeof(json),session,prompt) || xz_ws_send_text(&ws,json)) break;
            } else if (send_synthesized(request,&ws) ||
                       xz_protocol_build_listen(json,sizeof(json),session,"stop",NULL) ||
                       xz_ws_send_text(&ws,json)) break;
            hello_ok=1;
            deadline=now_ms()+15000;
        } else if (type==XZ_WS_BINARY) {
            error="小智返回的问候音频格式或长度不受支持";
            if (!started || !len || len>GREETING_PACKET || ++packets>GREETING_PACKETS ||
                written+len+2>GREETING_BYTES || opus_packet_get_nb_samples(data,(int)len,16000)<=0 ||
                opus_packet_get_nb_samples(data,(int)len,16000)>960 ||
                fputc((int)(len>>8),out)==EOF || fputc((int)(len&255),out)==EOF ||
                fwrite(data,1,len,out)!=len) break;
            written+=len+2;
        } else if (type==XZ_WS_TEXT) {
            xz_server_event event;
            error="小智返回了不支持的朗读事件";
            if (xz_event_parse_text((char *)data,len,&event)) break;
            if (event.type==XZ_EVENT_MCP) {error="小智向朗读会话发起了工具调用";break;}
            if (event.type==XZ_EVENT_ERROR || event.type==XZ_EVENT_ABORT) break;
            if (event.type!=XZ_EVENT_TTS) continue;
            if (!strcmp(event.state,"start")) {
                if (started) break;
                started=1;
            } else if (!strcmp(event.state,"sentence_start") && event.text[0] && transcript && transcript_cap>1) {
                size_t piece=strlen(event.text);
                size_t avail=transcript_cap-1-t_used;
                if (piece>avail) piece=avail;
                if (piece) {
                    memcpy(transcript+t_used,event.text,piece);
                    t_used+=piece;
                    transcript[t_used]=0;
                }
            } else if (!strcmp(event.state,"stop")) {
                if (!started || !packets) {
                    error="小智没有返回问候音频";
                } else if (!greeting_transcript_ok(text,transcript,packets)) {
                    if (out_retryable) *out_retryable=1;
                    error="小智返回的问候内容不自然，未保存";
                } else {
                    error=NULL;
                }
                break;
            }
        }
    }
    if (out_packets) *out_packets=packets;
done:
    if (request) fclose(request);
    free(data);
    xz_ws_close(&ws);
    return error;
}

static const char *refresh_row(int dir,const xz_greeting_account *a,const char *token,const greeting_row *row) {
    const char pending[]=".pending";
    const char *cache_error="无法写入问候音频缓存";
    const char *last_error=cache_error;
    for (int attempt=0;attempt<3;++attempt) {
        /* The configuration lock owns this temporary file, including recovery
         * from an interrupted generator. Readers only open the hashed pathname. */
        if (unlinkat(dir,pending,0) && errno!=ENOENT) return cache_error;
        int fd=openat(dir,pending,O_WRONLY|O_CREAT|O_EXCL|O_CLOEXEC|O_NOFOLLOW,0600);
        if (fd<0) return cache_error;
        if (fchmod(fd,0600)) {close(fd);unlinkat(dir,pending,0);return cache_error;}
        FILE *file=fdopen(fd,"wb");
        if (!file) {close(fd);unlinkat(dir,pending,0);return cache_error;}
        char transcript[512];
        int packets=0, retryable=0;
        const char *error=generate_attempt(a,token,row->text,attempt,file,
                                           transcript,sizeof(transcript),&packets,&retryable);
        if (!error && (fflush(file) || fsync(fd))) error=cache_error;
        if (fclose(file) && !error) error=cache_error;
        if (!error && !renameat(dir,pending,dir,row->key)) {
            fprintf(stderr,"[成功] 问候语「%s」已生成（小智朗读：「%s」，约 %.1f 秒）\n",
                    row->text,transcript[0] ? transcript : row->text,(double)packets*0.06);
            return NULL;
        }
        unlinkat(dir,pending,0);
        last_error=error ? error : cache_error;
        if (!retryable) break;
        fprintf(stderr,"[警告] 问候语「%s」第 %d 次生成不自然（小智回复：「%s」），%s\n",
                row->text,attempt+1,transcript[0] ? transcript : "(无文本)",
                attempt<2 ? "正在重试" : "已放弃保存");
    }
    return last_error;
}

static void prune(int dir,const greeting_row *rows,unsigned count) {
    int copy=dup(dir);
    if (copy<0) return;
    DIR *list=fdopendir(copy);
    if (!list) {close(copy);return;}
    for (struct dirent *entry; (entry=readdir(list));) {
        const char *key=entry->d_name;
        if (strlen(key)!=64 || strspn(key,"0123456789abcdef")!=64) continue;
        unsigned i=0;
        while (i<count && strcmp(rows[i].key,key)) ++i;
        if (i==count) unlinkat(dir,key,0);
    }
    closedir(list);
}

int xz_greeting_config(const xz_greeting_account *a,const char *action,
                       const char *preview,const char *program,const char *device) {
    greeting_row rows[GREETING_ROWS];
    int count=read_rows(a,getenv("XZ_WAKE_GREETINGS"),rows,NULL);
    if (count<0) {
        puts("{\"message\":\"问候语配置无效，请检查后重新保存。\"}");
        return 1;
    }
    unsigned ready=0;
    int listen=!strcmp(action,"--greeting-preview");
    int status=!strcmp(action,"--greeting-status");
    int force=!strcmp(action,"--greeting-refresh");
    int dir=open_cache(!status && !listen && count);
    int cache_errno=errno;
    int guard=-1, failed=0;
    if (listen) {
        greeting_row query[GREETING_ROWS];
        int size=read_rows(a,preview,query,NULL), i=0;
        while (size==1 && i<count && strcmp(rows[i].key,query[0].key)) ++i;
        xz_greeting_clip clip={0};
        failed=dir<0 || size!=1 || i==count || read_clip(dir,rows[i].key,&clip) ||
               play_to_end(&clip,program,device);
        xz_greeting_close(&clip);
        puts(failed ? "{\"message\":\"请先保存并生成这条问候，再试听。\"}" :
            "{\"message\":\"问候试听完成，使用小智返回的音频。\"}");
        if (dir>=0) close(dir);
        return failed;
    }
    if (!status && dir>=0) {
        mode_t mask=umask(0077);
        guard=openat(dir,".lock",O_RDWR|O_CREAT|O_CLOEXEC|O_NOFOLLOW,0600);
        int open_error=errno;
        umask(mask);
        errno=open_error;
        if (guard<0 || flock(guard,LOCK_EX|LOCK_NB)) {
            int busy=guard>=0 && errno==EWOULDBLOCK;
            if (guard>=0) close(guard);
            close(dir);
            puts(busy ? "{\"message\":\"问候音频正在生成，请稍后再试。\"}" :
                        "{\"message\":\"无法写入问候音频缓存，请检查目录权限和可用空间。\"}");
            return 1;
        }
    }
    char token[513];
    int token_ready=0;
    const char *first_error=NULL;
    if (!status && count) puts("{\"message\":\"正在用小智当前音色生成问候…\"}");
    fflush(stdout);
    for (int i=0;dir>=0 && i<count;++i) {
        xz_greeting_clip clip={0};
        int cached=read_clip(dir,rows[i].key,&clip)==0;
        xz_greeting_close(&clip);
        if (status || (cached && !force)) {ready+=cached;continue;}
        if (!token_ready) token_ready=xz_greeting_token(a,token) ? -1 : 1;
        const char *error=token_ready<0 ? "无法取得小智连接令牌，请检查绑定和网络" :
            refresh_row(dir,a,token,&rows[i]);
        if (error) {
            if (!first_error) first_error=error;
            ++failed;
            ready+=cached;
        }
        else ++ready;
    }
    if (dir<0 && count && !status) {
        failed=count;
        first_error=cache_errno==EACCES || cache_errno==EPERM || cache_errno==EROFS ?
                    "问候音频缓存目录不可写，请检查目录权限" : "无法打开问候音频缓存目录";
    }
    if (guard>=0) {prune(dir,rows,(unsigned)count);close(guard);}
    if (dir>=0) close(dir);
    if (!count) puts("{\"message\":\"未设置本地问候，连接后由小智应答。\"}");
    else {
        printf("{\"message\":\"%u/%d 条问候可播放。",ready,count);
        if (first_error) printf("%s。",first_error);
        puts("\"}");
    }
    return failed ? 1 : 0;
}
