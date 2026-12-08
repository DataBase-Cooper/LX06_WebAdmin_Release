/* One firmware service for all official-ASR script commands. Only installed
 * declarations are data; recognized speech is never evaluated as shell code. */
#define _GNU_SOURCE
#include <stdio.h>
#include <stdlib.h>
#include <dirent.h>
#include <fcntl.h>
#include <errno.h>
#include <signal.h>
#include <sys/stat.h>
#include <sys/file.h>
#include <sys/inotify.h>
#include <sys/wait.h>
#include <arpa/inet.h>
#include "official-router-protocol.h"
#include "session-owner.h"
#include "script-audio-mode.h"
#include "glibc_ni_trap.h"
#include "../robust/keeper_client.h"
#include "../robust/script-policy.h"
#include "../../runtime/doubao/src/json.h"
#include "../../runtime/common/script-settings-store.h"
#include "../../runtime/common/music-command.h"
#include "../../runtime/common/music-control-settings.h"
#include "template-matcher.c"
#include "official-bind.h"
#ifndef OR_APPS
#define OR_APPS "/data/lx06/apps"
#endif
#ifndef OR_LOG
#define OR_LOG "/tmp/mico_aivs_lab/instruction.log"
#endif
#ifndef OR_NATIVE
#define OR_NATIVE "/tmp/lx06-native-wake"
#endif
#ifndef OR_GATE_PID
#define OR_GATE_PID "/tmp/lx06-official-gate.pid"
#endif
#define ROUTES 64
#define TPL_MAX 64
#define DIALOGS OR_MAX_CANCELED
#ifndef OR_MUSIC_PERMIT
#define OR_MUSIC_PERMIT "/tmp/lx06-official-music-permit"
#endif
#ifndef OR_MUSIC_READY_DIR
#define OR_MUSIC_READY_DIR "/data/lx06/music-accounts"
#endif
#ifndef OR_MUSIC_SLOT
#define OR_MUSIC_SLOT "/tmp/lx06-online-music/public-slot"
#endif
#ifndef OR_MUSIC_TRACE
#define OR_MUSIC_TRACE "/tmp/lx06-official-music-status"
#endif
#ifndef OR_NATIVE_QUERY
#define OR_NATIVE_QUERY "/tmp/lx06-native-query/capture"
#define OR_NATIVE_QUERY_READY "/tmp/lx06-native-query/ready"
#endif
struct route {char word[128],name[65];int chat,root,ambiguous,managed,phone;};
static struct route routes[ROUTES];static int route_count;
struct tpl {char phrase[160],name[65];int chat,root,managed,line,phone;};
static struct tpl templates[TPL_MAX];static int template_count;
static char matched_name[65],prompt_kind[32];
/* No eviction during this boot: a delayed response cannot become audible
 * after DB_Play/new wake. Capacity exhaustion rejects further transfers. */
struct dialog {char id[96];int canceled,final;};
static struct dialog dialogs[DIALOGS];static int dialog_count;
struct observation {
    char id[96], marker[128], music_word[128], speech_id[96];
    char music_query[257];
    const char *music_control;
    long long at, speech_at;
    int final, music_claimed, music_attempted, music_configured, music_busy, wake_only, preview, music_speech_claimed;
};
static struct observation observations[32];static unsigned observation_next;
struct music_provider {char name[65],ready[65];struct stat script,credential;int channels;};
static unsigned music_launch_sequence;
static struct {
    char id[96];
    long long next, deadline;
} pending_music;
static int save_canceled(void) {
    uint32_t header[2]={OR_MAGIC,0};
    for(int i=0;i<dialog_count;i++)if(dialogs[i].canceled)header[1]++;
    int f=open(OR_CANCELED ".new",O_WRONLY|O_CREAT|O_TRUNC|O_CLOEXEC|O_NOFOLLOW,0600);
    if(f<0)return 0;
    int ok=write(f,header,sizeof(header))==sizeof(header);
    for(int i=0;ok&&i<dialog_count;i++)if(dialogs[i].canceled)ok=write(f,dialogs[i].id,96)==96;
    close(f);
    return ok&&!rename(OR_CANCELED ".new",OR_CANCELED);
}
static void load_canceled(void) {
    int f=open(OR_CANCELED,O_RDONLY|O_CLOEXEC|O_NOFOLLOW);if(f<0)return;
    uint32_t header[2];char id[96];
    if(read(f,header,sizeof(header))!=sizeof(header)||header[0]!=OR_MAGIC||header[1]>DIALOGS){close(f);return;}
    for(unsigned i=0;i<header[1];i++) {
        if(read(f,id,sizeof(id))!=sizeof(id))break;
        if(!memchr(id,0,96)||!id[0])continue;
        struct dialog *d=&dialogs[dialog_count++];strcpy(d->id,id);d->canceled=d->final=1;
    }
    close(f);
}
static int logfd=-1,notifyfd=-1,started,discard_line;static ino_t logino;
static char linebuf[16384];static size_t used;
static pid_t worker, music_speaker;
static long long next_refresh;
static volatile sig_atomic_t quit;
static void stop(int s){(void)s;quit=1;}
static void note(const char *event,const char *value){fprintf(stderr,"official-router: %s %s\n",event,value);fflush(stderr);}
/* Remove only spacing and sentence punctuation. Keep all words and negation. */
static int normalize(const char *in,char out[128]) {
    size_t n=0;
    while(*in) {
        unsigned char c=(unsigned char)*in;
        if(c<128 && (c==' ' || c=='\t' || c=='\r' || c=='\n' || strchr(".,!?;:",c))) {in++;continue;}
        const char *p[]={"，","。","！","？","；","：","、","　"};int skip=0;
        for(unsigned i=0;i<sizeof(p)/sizeof(*p);i++) if(!strncmp(in,p[i],strlen(p[i]))) {in+=strlen(p[i]);skip=1;break;}
        if(skip) continue;
        if(c<32 || n+1>=128) return 0;
        out[n++]=*in++;
    }
    out[n]=0;return n>0;
}
static int name_ok(const char *s) {
    size_t n=strlen(s);if(!n || n>64 || s[0]=='.') return 0;
    for(size_t i=0;i<n;i++) if(!((s[i]>='a'&&s[i]<='z')||(s[i]>='A'&&s[i]<='Z')||
            (s[i]>='0'&&s[i]<='9')||strchr("._-",s[i])))return 0;
    return 1;
}
static void add_template(const char *phrase,const char *name,int chat,int root) {
    int line=0;
    if(!phrase || template_count>=TPL_MAX || strlen(phrase)>=sizeof(templates[0].phrase)) return;
    for(int i=0;i<template_count;i++) if(!strcmp(templates[i].name,name)) line=templates[i].line+1;
    struct tpl *t=&templates[template_count++];
    memset(t,0,sizeof(*t));
    snprintf(t->phrase,sizeof(t->phrase),"%s",phrase);
    snprintf(t->name,sizeof(t->name),"%s",name);
    t->chat=chat;t->root=root;t->line=line;
}
static int exact_claimed(const char *word) {
    for(int i=0;i<route_count;i++) if(!strcmp(routes[i].word,word)) return 1;
    return 0;
}
/* 1 = synthesized route, 0 = no template hit, -1 = cross-script reject. */
static int template_resolve(const char *word,struct route *out) {
    struct lx06_match_candidate cands[TPL_MAX];
    struct lx06_match_result mr;
    if(!template_count || exact_claimed(word)) return 0;
    for(int i=0;i<template_count;i++) {
        cands[i].script=templates[i].name;
        cands[i].line=templates[i].line;
        cands[i].phrase=templates[i].phrase;
    }
    if(lx06_template_match(word,cands,template_count,&mr)) return 0;
    if(mr.kind==LX06_MATCH_REJECT || mr.kind==LX06_MATCH_AMBIGUOUS) {
        snprintf(prompt_kind,sizeof(prompt_kind),"reject");
        return -1;
    }
    if((mr.kind!=LX06_MATCH_TEMPLATE && mr.kind!=LX06_MATCH_EXACT) || mr.index<0 || mr.index>=template_count) return 0;
    memset(out,0,sizeof(*out));
    snprintf(out->name,sizeof(out->name),"%s",templates[mr.index].name);
    snprintf(out->word,sizeof(out->word),"%s",word);
    out->chat=templates[mr.index].chat;
    out->root=templates[mr.index].root;
    out->managed=templates[mr.index].managed;
    out->phone=templates[mr.index].phone;
    return 1;
}
static void add_aliases(char *text,const char *name,int chat,int root) {
    /* Both Chinese and ASCII commas accepted. */
    for(char *p=text;(p=strstr(p,"，"));) { *p=',';memmove(p+1,p+3,strlen(p+3)+1);p++; }
    char *save,*s=strtok_r(text,",",&save);
    while(s) {
        char word[128];
        if(strchr(s,'{')) { add_template(s,name,chat,root); s=strtok_r(NULL,",",&save); continue; }
        if(normalize(s,word)) {
            int i;for(i=0;i<route_count;i++)if(!strcmp(word,routes[i].word))break;
            if(i<route_count) {if(strcmp(name,routes[i].name)||chat!=routes[i].chat)routes[i].ambiguous=1;}
            else if(route_count<ROUTES) {
                struct route *r=&routes[route_count++];
                memset(r,0,sizeof(*r));strcpy(r->word,word);strcpy(r->name,name);r->chat=chat;r->root=root;
            }
        }
        s=strtok_r(NULL,",",&save);
    }
}
static void registry(void) {
    route_count=0;template_count=0;DIR *d=opendir(OR_APPS);if(!d)return;
    struct dirent *de;
    while((de=readdir(d))) {
        if(!name_ok(de->d_name))continue;
        int fd=openat(dirfd(d),de->d_name,O_RDONLY|O_CLOEXEC|O_NOFOLLOW);if(fd<0)continue;
        struct stat st;
        if(fstat(fd,&st)||!S_ISREG(st.st_mode)||st.st_uid!=0||(st.st_mode&0022)){close(fd);continue;}
        char head[8193];ssize_t n=read(fd,head,8192);close(fd);if(n<=0)continue;head[n]=0;
        struct lx06_script_audio_metadata audio=lx06_script_audio_parse((const unsigned char *)head,(size_t)n);
        if(audio.mode==LX06_AUDIO_INVALID || (audio.mode==LX06_AUDIO_PHONE_BRIDGE&&audio.phone_app!=LX06_PHONE_DOUBAO))continue;
        int phone=audio.mode==LX06_AUDIO_PHONE_BRIDGE&&audio.phone_app==LX06_PHONE_DOUBAO;
        char aliases[1024]="",actions[1024]="";int root=0,local=0,configurable=0,managed=0;
        char *save,*s=strtok_r(head,"\n",&save);
        while(s) {
            size_t l=strlen(s);while(l && (s[l-1]=='\r'||s[l-1]==' '||s[l-1]=='\t'))s[--l]=0;
            if(!strcmp(s,"# LX06-RUN: root")||!strcmp(s,"isroot=1")||!strcmp(s,"# isroot=1"))root=1;
            if(!strcmp(s,"# LX06-LOCALWAKEUP: on"))local=1;
            if(!strcmp(s,"# LX06-SETTINGS: official_wake"))configurable|=1;
            if(!strcmp(s,"# LX06-SETTINGS: official_command"))configurable|=2;
            if(!strcmp(s,"# LX06-SESSION-MANAGED: on"))managed=1;
            const char *a=phone?"# 小爱通道唤醒词: ":"# 小爱通道唤醒词=",*b="# 小爱通道指令=";
            if(!strncmp(s,a,strlen(a)) && strlen(s+strlen(a))<sizeof(aliases))strcpy(aliases,s+strlen(a));
            if(!strncmp(s,b,strlen(b)) && strlen(s+strlen(b))<sizeof(actions))strcpy(actions,s+strlen(b));
            s=strtok_r(NULL,"\n",&save);
        }
        if(configurable) {
            int dir=settings_dir(0),r=0;char raw[SETTINGS_CAP+1];
            if(dir>=0){r=settings_read(dir,de->d_name,raw);close(dir);}
            else if(errno!=ENOENT)r=-1;
            if(r>0) {
                xz_json_doc j;
                if(xz_json_parse(&j,raw,strlen(raw))||j.tokens[0].type!=XZ_JSON_OBJECT)r=-1;
                else {
                    if((configurable&1) && xz_json_object_get(&j,0,"official_wake")>=0 &&
                       xz_json_get_string(&j,0,"official_wake",aliases,sizeof(aliases)))aliases[0]=0;
                    if((configurable&2) && xz_json_object_get(&j,0,"official_command")>=0 &&
                       xz_json_get_string(&j,0,"official_command",actions,sizeof(actions)))actions[0]=0;
                }
            }
            /* A missing override preserves defaults. An explicit empty value
             * disables aliases. Corrupt/untrusted state never revives old ones. */
            if(r<0 && (configurable&1))aliases[0]=0;
            if(r<0 && (configurable&2))actions[0]=0;
        }
        if(local && *aliases)add_aliases(aliases,de->d_name,1,root);
        if(*actions)add_aliases(actions,de->d_name,0,root);
        for(int i=0;i<route_count;i++)if(!strcmp(routes[i].name,de->d_name)&&routes[i].chat){routes[i].managed=managed;routes[i].phone=phone;}
        for(int i=0;i<template_count;i++)if(!strcmp(templates[i].name,de->d_name)){templates[i].managed=managed;templates[i].phone=phone;}
    }
    closedir(d);
}
static struct route *match(const char *word) {
    for(int i=0;i<route_count;i++)if(!routes[i].ambiguous&&!strcmp(routes[i].word,word))return &routes[i];
    return NULL;
}
static struct dialog *find_dialog(const char *id,int create) {
    if(!*id || strlen(id)>=96)return NULL;
    for(int i=0;i<dialog_count;i++)if(!strcmp(id,dialogs[i].id))return &dialogs[i];
    if(!create||dialog_count==DIALOGS)return NULL;
    struct dialog *d=&dialogs[dialog_count++];memset(d,0,sizeof(*d));strcpy(d->id,id);return d;
}
static int snapshot(char *out,size_t cap) {
    int fd=open(OR_NATIVE,O_RDONLY|O_CLOEXEC);if(fd<0){out[0]=0;return 0;}
    ssize_t n=read(fd,out,cap-1);close(fd);if(n<0)n=0;out[n]=0;return (int)n;
}
static int gate_ready(void) {
    unsigned pid;unsigned long long ticks;
    FILE *f=fopen(OR_GATE_PID,"r");if(!f)return 0;
    int ok=fscanf(f,"%u %llu",&pid,&ticks)==2;fclose(f);
    return ok&&pid>1&&ticks&&lx06_process_ticks((pid_t)pid)==ticks;
}
static int run_stop(void) {
    pid_t p=fork();if(p<0)return -1;
    if(!p) {
        int null=open("/dev/null",O_WRONLY);if(null>=0){dup2(null,1);dup2(null,2);close(null);}
        execl("/bin/wakeup.sh","wakeup.sh","--lx06-stop-tts",(char *)NULL);_exit(127);
    }
    int status;while(waitpid(p,&status,0)<0)if(errno!=EINTR)return -1;
    return WIFEXITED(status)&&WEXITSTATUS(status)==0?0:-1;
}

static const char *music_strip_polite(const char *word) {
    while (!strncmp(word,"嗯",strlen("嗯")) || !strncmp(word,"哦",strlen("哦")) ||
           !strncmp(word,"呃",strlen("呃"))) word+=strlen("嗯");
    if(!strncmp(word,"请帮我",strlen("请帮我")))word+=strlen("请帮我");
    else if(!strncmp(word,"麻烦帮我",strlen("麻烦帮我")))word+=strlen("麻烦帮我");
    else if(!strncmp(word,"帮我",strlen("帮我")))word+=strlen("帮我");
    else if(!strncmp(word,"给我",strlen("给我")))word+=strlen("给我");
    else if(!strncmp(word,"请",strlen("请")))word+=strlen("请");
    return word;
}

static int music_open_listening(const char *word) {
    static const char *const phrases[]={"我要听歌","我想听歌","听歌","我要听音乐",
        "我想听音乐","听音乐","开点音乐","随便放点音乐","随便播放点音乐",
        "随便听听","随便听","随机播放","随机听歌","抖音热曲","抖音热歌","抖音热门歌曲"};
    word=music_strip_polite(word);
    for(unsigned i=0;i<sizeof(phrases)/sizeof(phrases[0]);i++)if(!strcmp(word,phrases[i]))return 1;
    return 0;
}

static int music_phrase(const char *word) {
    static const char *const starts[]={"播放","放一首","放首","我要听","我想听","随便播放点","随便放点","开点","来点","来一首","来首","听"};
    word=music_strip_polite(word);
    if(music_open_listening(word))return 1;
    if(strstr(word,"新闻")||strstr(word,"视频")||lx06_music_story_request(word)||strstr(word,"有声书"))return 0;
    for(unsigned i=0;i<sizeof(starts)/sizeof(starts[0]);i++) {
        size_t length=strlen(starts[i]);
        if(!strncmp(word,starts[i],length)&&word[length])return 1;
    }
    return 0;
}

static int music_explicit_pick(const char *word) {
    static const char *const direct[]={"播放","放一首","放首","来一首","来首","随便播放点"};
    word=music_strip_polite(word);
    if(strstr(word,"笑话")||strstr(word,"天气")||strstr(word,"几点"))return 0;
    for(unsigned i=0;i<sizeof(direct)/sizeof(direct[0]);i++)
        if(!strncmp(word,direct[i],strlen(direct[i])))return 1;
    return strstr(word,"歌曲")||strstr(word,"音乐")||strstr(word,"的歌")||strstr(word,"专辑")||
        (!strncmp(word,"我要听",strlen("我要听"))&&strstr(word,"的"));
}

static int music_identity_equal(const struct stat *a,const struct stat *b) {
    return a->st_dev==b->st_dev&&a->st_ino==b->st_ino&&a->st_mode==b->st_mode&&
        a->st_uid==b->st_uid&&a->st_size==b->st_size&&
        a->st_mtim.tv_sec==b->st_mtim.tv_sec&&a->st_mtim.tv_nsec==b->st_mtim.tv_nsec&&
        a->st_ctim.tv_sec==b->st_ctim.tv_sec&&a->st_ctim.tv_nsec==b->st_ctim.tv_nsec;
}

static int official_music_enabled(const char *name) {
    char raw[SETTINGS_CAP+1], value[8];
    int dir=settings_dir(0);
    if(dir<0)return errno==ENOENT;
    int found=settings_read(dir,name,raw);
    close(dir);
    if(!found)return 1;
    if(found<0)return 0;
    xz_json_doc doc;
    if(xz_json_parse(&doc,raw,strlen(raw)))return 0;
    if(xz_json_object_get(&doc,doc.root,"official_music")<0)return 1;
    return !xz_json_get_string(&doc,doc.root,"official_music",value,sizeof(value))&&!strcmp(value,"true");
}

/* Read declarations only; never execute provider code or read credentials
 * on the router's synchronous path. Even an unready second provider makes
 * selection ambiguous. Cap directory work and preserve stock on failure. */
static int select_music_provider(struct music_provider *out) {
    int fd=open(OR_APPS,O_RDONLY|O_DIRECTORY|O_CLOEXEC|O_NOFOLLOW);
    if(fd<0)return 0;
    struct stat st;
    if(fstat(fd,&st)||st.st_uid!=0||(st.st_mode&0022)){close(fd);return 0;}
    DIR *d=fdopendir(fd);if(!d){close(fd);return 0;}
    unsigned count=0,found=0;int ok=0;
    const char ready_key[]="# LX06-OFFICIAL-MUSIC-READY: ";
    for(;;) {
        errno=0;
        struct dirent *de=readdir(d);
        if(!de){ok=!errno&&found==1;break;}
        if(++count>256)break;
        if(!name_ok(de->d_name))continue;
        int file=openat(fd,de->d_name,O_RDONLY|O_CLOEXEC|O_NOFOLLOW|O_NONBLOCK);
        if(file<0)continue;
        char head[8193];ssize_t n=-1;
        if(!fstat(file,&st)&&S_ISREG(st.st_mode)&&st.st_uid==0&&!(st.st_mode&0022))
            n=read(file,head,sizeof(head)-1);
        close(file);
        if(n<=0||memchr(head,0,(size_t)n))continue;
        head[n]=0;
        if(n==(ssize_t)sizeof(head)-1&&head[n-1]!='\n') {
            char *last=strrchr(head,'\n');if(!last)continue;last[1]=0;
        }
        struct lx06_script_audio_metadata audio=lx06_script_audio_parse((const unsigned char *)head,strlen(head));
        if(audio.mode==LX06_AUDIO_INVALID||audio.mode==LX06_AUDIO_PHONE_BRIDGE)continue;
        int music=0,root=0,ready_count=0,channels=0;
        char ready[65]="",*save,*s=strtok_r(head,"\n",&save);
        while(s) {
            if(!strcmp(s,"# LX06-OFFICIAL-MUSIC: 1"))music=1;
            if(!strcmp(s,"# LX06-RUN: root"))root=1;
            if(!strcmp(s,"# LX06-MUSIC-MCP-CHANNEL: 1"))channels=1;
            if(!strncmp(s,ready_key,sizeof(ready_key)-1)) {
                const char *key=s+sizeof(ready_key)-1;
                ready_count++;
                if(name_ok(key))strcpy(ready,key);
            }
            s=strtok_r(NULL,"\n",&save);
        }
        if(!music||!root||!official_music_enabled(de->d_name))continue;
        if(++found>1||ready_count!=1||!ready[0])break;
        strcpy(out->name,de->d_name);strcpy(out->ready,ready);out->script=st;out->channels=channels;
    }
    closedir(d);
    if(!ok)return 0;
    if(!strcmp(out->ready,"public")) {
        memset(&out->credential,0,sizeof(out->credential));
        return 1;
    }
    fd=open(OR_MUSIC_READY_DIR,O_RDONLY|O_DIRECTORY|O_CLOEXEC|O_NOFOLLOW);
    if(fd<0)return 0;
    ok=!fstat(fd,&st)&&st.st_uid==0&&!(st.st_mode&0022)&&
        !fstatat(fd,out->ready,&out->credential,AT_SYMLINK_NOFOLLOW);
    close(fd);
    const struct stat *r=&out->credential;
    return ok&&S_ISREG(r->st_mode)&&r->st_uid==0&&(r->st_mode&0777)==0600&&
        r->st_size>0&&r->st_size<=2048;
}

static int configured_official_music(const char *speech,char query[257],const char **control) {
    char binding[65];
    struct music_provider provider;
    if(!lx06_scripts_allowed()||lx06_official_bind_read(binding,sizeof(binding))!=0||
       !select_music_provider(&provider)||!provider.channels)return 0;
    char rules[LX06_MUSIC_CHANNEL_BYTES+1],file[SETTINGS_CAP+1];
    xz_json_doc doc;
    int dir=settings_dir(0);
    int found=dir>=0?settings_read(dir,provider.name,file):0;
    if(dir>=0)close(dir);
    int have_settings=found==1&&!xz_json_parse(&doc,file,strlen(file));
    *control=lx06_music_control_from_settings(have_settings?&doc:NULL,speech);
    if(*control)return 1;
    if(lx06_music_is_configurable_control(speech))return -1;
    if(!have_settings||xz_json_get_string(&doc,doc.root,"mcp_channel_words",rules,sizeof(rules)))
        strcpy(rules,lx06_music_default_channels);
    return lx06_music_channels(rules,speech,query)==1?1:-1;
}

static int music_mode_phrase(const char *word) {
    static const char *const words[]={
        "单曲循环","开启单曲循环","打开单曲循环","这首歌单曲循环",
        "取消单曲循环","关闭单曲循环","退出单曲循环","不要单曲循环",
        "顺序播放","按顺序播放","按歌单顺序播放","切换到顺序播放",
        "随机播放","打乱播放","打乱歌单","切换到随机播放"
    };
    for(unsigned i=0;i<sizeof(words)/sizeof(words[0]);i++)if(!strcmp(words[i],word))return 1;
    return 0;
}

static int managed_music_slot(void) {
    struct stat st;
    return !lstat(OR_MUSIC_SLOT,&st)&&S_ISREG(st.st_mode)&&st.st_uid==0&&
        (st.st_mode&0777)==0600&&st.st_size==2;
}

static void music_note(const char *stage,int error,long long elapsed) {
    char detail[72];
    snprintf(detail,sizeof(detail),"errno=%d elapsed_ms=%lld",error,elapsed);
    note(stage,detail);
#ifndef OR_TEST
    /* Keep a bounded, local trace even on images with no syslog consumer. */
    char entry[160];
    int length=snprintf(entry,sizeof(entry),"%lld %s %s\n",lk_now_ms(),stage,detail);
    if(length<=0||length>=(int)sizeof(entry))return;
    int fd=open(OR_MUSIC_TRACE,O_WRONLY|O_APPEND|O_CREAT|O_CLOEXEC|O_NOFOLLOW|O_NONBLOCK,0600);
    if(fd<0)return;
    struct stat st;
    if(!fstat(fd,&st)&&S_ISREG(st.st_mode)&&st.st_uid==0&&st.st_nlink==1&&
       (st.st_mode&0777)==0600&&(st.st_size<=4096-length||!ftruncate(fd,0)))
        (void)write(fd,entry,(size_t)length);
    close(fd);
#endif
}

static struct observation *find_observation(const char *id);

static struct observation *accept_music(const char *id,char token[160],struct music_provider *provider,int from_final) {
    if(!id[0]||strspn(id,"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_.:-")!=strlen(id))return NULL;
    /* Ownership already committed for this exact final. A later stock Play
     * for the same dialogue must not start a second player, even if a new
     * wake or another session has since replaced the original wake marker. */
    struct observation *claimed=find_observation(id);
    if(!from_final&&claimed&&claimed->music_claimed&&lk_now_ms()-claimed->at<30000)
        return claimed;
    if(!lx06_scripts_allowed()){music_note("music-scripts-disabled",0,0);return NULL;}
    char binding[65],marker[128];
    if(lx06_official_bind_read(binding,sizeof(binding))!=0){music_note("music-binding-refused",0,0);return NULL;}
    if(lx06_session_busy()){music_note("music-session-busy",0,0);return NULL;}
    if(!snapshot(marker,sizeof(marker))){music_note("music-wake-marker-missing",0,0);return NULL;}
    for(unsigned i=0;i<32;i++) {
        struct observation *obs=&observations[i];
        if(strcmp(obs->id,id)||!obs->final||!obs->music_word[0])continue;
        if(strcmp(obs->marker,marker)||lk_now_ms()-obs->at>30000){music_note("music-observation-stale",0,0);return NULL;}
        if(obs->music_claimed)return obs;
        if(obs->music_attempted)return NULL;
        if(!select_music_provider(provider)){music_note("music-provider-unavailable",0,0);return NULL;}
        struct lk_request req={.magic=LK_MAGIC,.action=LK_START,.flags=LK_ROOT,.timeout_sec=240,.argc=5};
        struct lk_reply reply={0};
        strcpy(req.name,provider->name);
        strcpy(req.argv[0],"/bin/sh");
        int path_len=snprintf(req.argv[1],sizeof(req.argv[1]),"%s/%s",OR_APPS,provider->name);
        if(path_len<0||(size_t)path_len>=sizeof(req.argv[1]))return NULL;
        strcpy(req.argv[2],"--official-music");
        strcpy(req.argv[3],obs->music_query[0]?obs->music_query:obs->music_word);
        long long start=lk_now_ms();
        if(start<0)return NULL;
        snprintf(token,160,"%s:%ld:%lld:%u",id,(long)getpid(),start,++music_launch_sequence);
        strcpy(req.argv[4],token);
        /* A missing reply does not mean the child wasn't started. Never
         * retry the same dialog against an ambiguous Keeper result. */
        obs->music_attempted=1;
        obs->music_busy=0;
        if(lk_call(&req,&reply,OR_MUSIC_KEEPER_MS)) {
            int err=errno;
            /* A definite busy reply did not launch this job. A subsequent
             * gate event may still take it as the previous launch exits. */
            obs->music_busy=reply.magic==LK_MAGIC&&reply.error==EBUSY;
            if(from_final&&obs->music_busy)obs->music_attempted=0;
            music_note(reply.magic==LK_MAGIC&&reply.error?"music-keeper-rejected":"music-keeper-rpc-failed",
                       err,lk_now_ms()-start);
            return NULL;
        }
        music_note("music-worker-accepted",0,lk_now_ms()-start);
        return obs;
    }
    music_note("music-final-not-matched",0,0);
    return NULL;
}

static int prepare_music(const char *token) {
    /* Keeper serializes jobs of this exact script name (EBUSY). Only the
     * one live worker may consume a permit, and only if its token matches. */
    struct stat st;
    if(!lstat(OR_MUSIC_PERMIT,&st)) {
        if(!S_ISREG(st.st_mode)||st.st_uid!=0||(st.st_mode&0777)!=0600) {
            note("music-permit-invalid","existing-file");return 0;
        }
    } else if(errno!=ENOENT) {
        music_note("music-permit-stat-failed",errno,0);return 0;
    }
    int fd=open(OR_MUSIC_PERMIT ".new",O_WRONLY|O_CREAT|O_TRUNC|O_CLOEXEC|O_NOFOLLOW,0600);
    if(fd<0){music_note("music-permit-prepare-failed",errno,0);return 0;}
    size_t len=strlen(token);
    int ok=write(fd,token,len)==(ssize_t)len&&write(fd,"\n",1)==1;
    int err=errno;
    if(close(fd)&&ok){ok=0;err=errno;}
    if(ok)return 1;
    unlink(OR_MUSIC_PERMIT ".new");
    music_note("music-permit-write-failed",err,0);
    return 0;
}
static int commit_music(struct observation *obs,const struct music_provider *provider) {
    char marker[128],binding[65];
    struct music_provider current;
    if(!select_music_provider(&current)||strcmp(current.name,provider->name)||
       strcmp(current.ready,provider->ready)||!music_identity_equal(&current.script,&provider->script)||
       !music_identity_equal(&current.credential,&provider->credential)) {
        note("music-permit-canceled","provider-changed");
        unlink(OR_MUSIC_PERMIT ".new");
        return 0;
    }
    if(!snapshot(marker,sizeof(marker))||strcmp(obs->marker,marker)||
       !lx06_scripts_allowed()||lx06_session_busy()||
       lx06_official_bind_read(binding,sizeof(binding))!=0) {
        note("music-permit-canceled","wake-or-owner-changed");
        unlink(OR_MUSIC_PERMIT ".new");
        return 0;
    }
    if(!rename(OR_MUSIC_PERMIT ".new",OR_MUSIC_PERMIT)) {
        obs->music_claimed=1;music_note("music-permit-committed",0,0);return 1;
    }
    music_note("music-permit-commit-failed",errno,0);
    unlink(OR_MUSIC_PERMIT ".new");
    return 0;
}
static int dispatch(struct route route,const char *wake,const char *marker) {
    if(route.phone) {
        if(!route.chat||!wake[0]||strlen(wake)>96)return 1;
        for(const unsigned char *p=(const unsigned char *)wake;*p;p++)if(*p<32||*p==127)return 1;
    }
    if(!lx06_scripts_allowed()) {note("scripts-disabled",route.name);return 1;}
    char current[128];
    snapshot(current,sizeof(current));if(strcmp(marker,current))return 1;
    struct lx06_session_record owner;
    if(lx06_session_read(&owner)) {
        if(lx06_session_preempt_expected(&owner)<0)return 1;
        long long end=lk_now_ms()+2500;
        while(lx06_session_busy()&&lk_now_ms()<end)usleep(20000);
        if(lx06_session_busy())return 1;
    }
    /* No unbounded player waits. Never use VOIP, global mute or engine restart. */
    if(run_stop()) {note("stop-failed",route.name);return 1;}
    snapshot(current,sizeof(current));if(strcmp(marker,current)){note("new-wake-canceled",route.name);return 1;}
    if(!lx06_scripts_allowed())return 1;
    registry();struct route *fresh=match(wake);struct route again;
    if(!fresh){int tr=template_resolve(wake,&again);if(tr==1)fresh=&again;}
    if(!fresh||strcmp(fresh->name,route.name)||fresh->chat!=route.chat||fresh->root!=route.root||fresh->managed!=route.managed||fresh->phone!=route.phone)return 1;
    struct lk_request q={.magic=LK_MAGIC,.action=LK_STATUS};struct lk_reply reply;
    if(lk_call(&q,&reply,300)||reply.safe_mode)return 1;
    for(unsigned i=0;i<reply.jobs;i++)if(!strcmp(reply.job[i].name,route.name)) {
        if(!route.chat){note("action-already-running",route.name);return 1;}
        char dst[192],tmp[208],event[192];
        snprintf(dst,sizeof(dst),"/tmp/lx06-wake-%s.event",route.name);
        snprintf(tmp,sizeof(tmp),"%s.router",dst);
        if(route.phone)snprintf(event,sizeof(event),"%s\t0\t%.2f\tofficial_asr\n",wake,lk_now_ms()/1000.0);
        else snprintf(event,sizeof(event),"%s 0 %.2f\n",wake,lk_now_ms()/1000.0);
        int f=open(tmp,O_WRONLY|O_CREAT|O_TRUNC|O_CLOEXEC|O_NOFOLLOW,0600);if(f<0)return 1;
        int ok=write(f,event,strlen(event))==(ssize_t)strlen(event);close(f);
        if(!ok||rename(tmp,dst))return 1;
        note("mailbox",route.name);return 0;
    }
    memset(&q,0,sizeof(q));q.magic=LK_MAGIC;q.action=LK_START;q.flags=route.root?LK_ROOT:0;
    /* Managed conversation scripts enforce their configurable deadline inside
     * session-run (including owned group cleanup). A competing keeper timeout
     * would quarantine unrelated scripts and cap user-selected long sessions. */
    q.timeout_sec=route.chat?(route.managed?0:960):30;
    strcpy(q.name,route.name);q.argc=4;strcpy(q.argv[0],"/bin/sh");
    snprintf(q.argv[1],sizeof(q.argv[1]),OR_APPS "/%s",route.name);
    if(route.phone) {
        q.argc=5;strcpy(q.argv[2],"--phone-wakeup");strcpy(q.argv[3],"official_asr");strcpy(q.argv[4],wake);
    } else {strcpy(q.argv[2],route.chat?"--wakeup":"--official-command");strcpy(q.argv[3],wake);}
    if(lk_call(&q,&reply,500)){note("start-failed",route.name);return 1;}
    note("started",route.name);return 0;
}
static struct observation *find_observation(const char *id) {
    for(unsigned i=0;i<32;i++)
        if(observations[i].id[0] && !strcmp(observations[i].id,id))return &observations[i];
    return NULL;
}

static int preview_speech(const char *speech) {
    return (!strncmp(speech,"请听",strlen("请听")) ||
            !strncmp(speech,"一起听",strlen("一起听")) ||
            !strncmp(speech,"为你播放",strlen("为你播放"))) &&
           strstr(speech,"试听") && strstr(speech,"会员") && strstr(speech,"全曲");
}

static void instruction(const char *text,size_t len) {
    static xz_json_doc j;
    if(xz_json_parse(&j,text,len))return;
    int h=xz_json_object_get(&j,j.root,"header"),p=xz_json_object_get(&j,j.root,"payload");
    char ns[64],name[64],id[96],speech[512],word[128];
    if(xz_json_get_string(&j,h,"namespace",ns,sizeof(ns))||
       xz_json_get_string(&j,h,"name",name,sizeof(name))||
       xz_json_get_string(&j,h,"dialog_id",id,sizeof(id))||!*id)return;
    /* Auxiliary ASR is never an official command, even if a diagnostic SDK
     * build exposes its lifecycle events in the instruction log. */
    if(!strncmp(id,"lx06-ctrl-",10))return;
    struct observation *seen=find_observation(id);
    if(!strcmp(ns,"SpeechSynthesizer") && !strcmp(name,"Speak")) {
        if(!seen || !seen->final)return;
        seen->speech_at=lk_now_ms();
        seen->speech_id[0]=0;
        (void)xz_json_get_string(&j,h,"id",seen->speech_id,sizeof(seen->speech_id));
        seen->preview=seen->music_word[0]&&!seen->music_control&&
            !xz_json_get_string(&j,p,"text",speech,sizeof(speech))&&preview_speech(speech);
        return;
    }
    if(strcmp(ns,"SpeechRecognizer")||strcmp(name,"RecognizeResult"))return;
    if(!seen){seen=&observations[observation_next++%32];memset(seen,0,sizeof(*seen));strcpy(seen->id,id);snapshot(seen->marker,sizeof(seen->marker));seen->at=lk_now_ms();}
    int f=xz_json_object_get(&j,p,"is_final");
    if(f<0 || j.tokens[f].end-j.tokens[f].start!=4 || memcmp(text+j.tokens[f].start,"true",4))return;
    char current_marker[128];snapshot(current_marker,sizeof(current_marker));
    if(seen->final||strcmp(seen->marker,current_marker)||lk_now_ms()-seen->at>30000)return;
    seen->final=1;
    /* Deduplicate every final, including unmatched finals. Corrections/partials
     * never execute a physical action and never provisionally discard audio. */
    struct dialog *old=find_dialog(id,0);if(old&&old->final)return;
    int results=xz_json_object_get(&j,p,"results");
    if(results<0||j.tokens[results].type!=XZ_JSON_ARRAY)return;
    if(xz_json_get_string(&j,j.tokens[results].first_child,"text",speech,sizeof(speech))||!normalize(speech,word))return;
    if(!strcmp(word,"小爱同学")) {
        seen->wake_only=1;
        return;
    }
    /* Stock ASR sometimes includes the activation phrase in its final
     * transcript. Omit it from music requests while preserving exact and
     * template matching for other extensions. */
    static const char activation[]="小爱同学";
    const char *music=music_strip_polite(word);
    if(!strncmp(music,activation,sizeof(activation)-1))
        music=music_strip_polite(music+sizeof(activation)-1);
    struct route synthesized,*r=match(word);
    if(!r && template_count) {
        int tr=template_resolve(word,&synthesized);
        if(tr<0) {
            note("prompt","reject");
            /* Block the official reply without starting a script. A dead gate
             * must not record a cancel it cannot enforce. */
            if(lx06_scripts_allowed() && gate_ready()) {
                struct dialog *blocked=find_dialog(id,1);
                if(blocked) {
                    blocked->final=1;blocked->canceled=1;
                    if(!save_canceled()){blocked->canceled=0;note("gate-state-failed","reject");}
                }
            }
            return;
        }
        if(tr==1) r=&synthesized;
    }
    if(!r) {
        /* Recognized playlist controls and unambiguous listening requests
         * can reach the configured provider while native NLP prepares its reply. */
        const char *spoken=music_strip_polite(speech);
        if(!strncmp(spoken,activation,sizeof(activation)-1))spoken+=sizeof(activation)-1;
        while(*spoken==' '||*spoken==','||!strncmp(spoken,"，",3))
            spoken+=*spoken==' '||*spoken==','?1:3;
        spoken=music_strip_polite(spoken);
        const char *music_control=NULL;
        int channel=configured_official_music(spoken,seen->music_query,&music_control);
        if(!channel)music_control=lx06_music_control(music);
        int set_mode=music_control&&(!strcmp(music_control,"single")||!strcmp(music_control,"cancel"));
        int music_mode=music_mode_phrase(music)&&(!channel||!lx06_music_is_configurable_control(music));
        if(!music_control&&!music_mode&&(channel>0||(!channel&&music_phrase(music)))) {
            strcpy(seen->music_word,music);
            seen->music_configured=channel>0;
            if(strcmp(pending_music.id,id))pending_music.id[0]=0;
        }
        int managed=(music_control||music_mode||(seen->music_word[0]&&music_explicit_pick(music)))&&managed_music_slot();
        int open_listening=(!channel||music_mode)&&music_open_listening(music);
        if((managed||(!music_control&&channel>0)||open_listening)&&gate_ready()) {
            if(music_control||music_mode) {
                seen->music_control=music_control&&!set_mode?music_control:"mode";
                strcpy(seen->music_word,music_control?music_control:music);
                seen->music_query[0]=0;
            }
            char token[160];
            struct music_provider provider;
            struct observation *obs=accept_music(id,token,&provider,1);
            if(obs&&!obs->music_claimed&&prepare_music(token))commit_music(obs,&provider);
        }
        return;
    }
    /* A bound official keyword does not forward other scripts. An empty
     * channel on the bound script is passthrough at wake time, so a later
     * ASR final is not a second sentence for anyone else. */
    {
        char bind_id[65];
        int bind_state=lx06_official_bind_decide_at(LX06_OFFICIAL_BIND_PATH,OR_APPS,bind_id,sizeof(bind_id));
        if(bind_state==LX06_BIND_ARMED &&
           (strcmp(r->name,bind_id) || !lx06_local_channel_armed_at(OR_APPS,bind_id)))
            return;
    }
    snprintf(matched_name,sizeof(matched_name),"%s",r->name);
    /* Reject BEFORE canceling official playback or preempting a conversation. */
    if(!lx06_scripts_allowed()){note("scripts-disabled",r->name);return;}
    if(worker||!gate_ready()){note("unavailable",r->name);return;}
    struct dialog *d=find_dialog(id,1);if(!d){note("dialog-capacity",r->name);return;}
    d->final=1;d->canceled=1;
    if(!save_canceled()){d->canceled=0;note("gate-state-failed",r->name);return;}
#ifdef OR_TEST
    note("matched",r->name);
#else
    worker=fork();
    if(worker==0){if(logfd>=0)close(logfd);if(notifyfd>=0)close(notifyfd);_exit(dispatch(*r,word,current_marker));}
    if(worker<0){worker=0;d->canceled=0;note("fork-failed",r->name);}
#endif
}

static int matching_control(const char *control,const char *native) {
    if(!control)return 0;
    return !strcmp(control,native) ||
        (!strcmp(control,"previous")&&!strcmp(native,"prev")) ||
        (!strcmp(control,"resume")&&!strcmp(native,"play")) ||
        (!strcmp(control,"stop")&&!strcmp(native,"pause"));
}

/* A repeated title can follow a recognizer's first full mention. Only use the
 * explicit title when it also appears in the first mention. */
static void music_announcement_repeated_title(char label[128]) {
    static const char *const markers[]={"这首歌的歌名叫","这首歌叫","歌名叫"};
    static const char *const filler[]={"这首歌","，",",","。"," "};
    for(size_t i=0;i<sizeof(markers)/sizeof(*markers);++i) {
        const char *marker=strstr(label,markers[i]);
        if(!marker)continue;
        const char *title=marker+strlen(markers[i]),*end=marker;
        size_t length=strlen(title);
        if(!length)continue;
        for(;;) {
            const char *previous=end;
            for(size_t j=0;j<sizeof(filler)/sizeof(*filler);++j) {
                size_t n=strlen(filler[j]);
                if((size_t)(end-label)>=n&&!memcmp(end-n,filler[j],n)) {
                    end-=n;
                    break;
                }
            }
            if(end==previous)break;
        }
        if((size_t)(end-label)<length||memcmp(end-length,title,length))continue;
        const char *first=end-length;
        if(first==label||((size_t)(first-label)>=strlen("的")&&
                          !memcmp(first-strlen("的"),"的",strlen("的")))) {
            memmove(label,title,length+1);
            return;
        }
    }
}

static const char *music_announcement_label(const struct observation *obs,char label[128]) {
    if(strncmp(obs->music_query,"@lx06:",6))return obs->music_word;
    const char *artist=obs->music_query+6;
    const char *song=strchr(artist,'|');
    if(!song)return obs->music_word;
    size_t artist_length=(size_t)(song-artist);
    ++song;
    const char *album=strchr(song,'|');
    if(!album)return obs->music_word;
    size_t song_length=(size_t)(album-song);
    if(artist_length&&song_length&&!album[1]) {
        /* A single "的" can also belong to the title. Keep the complete
         * request for the acknowledgement while the catalog resolves it. */
        int length=snprintf(label,128,"%.*s的%.*s",(int)artist_length,artist,(int)song_length,song);
        if(length<=0||length>=128)return obs->music_word;
        music_announcement_repeated_title(label);
        return label;
    }
    const char *part=song;
    size_t length=song_length;
    if(!length){part=album+1;length=strlen(part);}
    if(!length){part=artist;length=artist_length;}
    if(!length||length>=128)return obs->music_word;
    memcpy(label,part,length);label[length]=0;
    return label;
}

static void music_announcement(const struct observation *obs,int unavailable) {
    char label[128];
    const char *word=music_announcement_label(obs,label);
    music_speaker=fork();
    if(music_speaker==0) {
        if(logfd>=0)close(logfd);
        if(notifyfd>=0)close(notifyfd);
        int null=open("/dev/null",O_WRONLY);
        if(null>=0){dup2(null,1);dup2(null,2);close(null);}
        execl("/bin/wakeup.sh","wakeup.sh",unavailable?"--lx06-music-unavailable":"--lx06-music-announce",word,(char *)NULL);
        _exit(127);
    }
    if(music_speaker<0)music_speaker=0;
}
static int routed_music_pick(const struct observation *seen) {
    struct music_provider provider;
    char binding[65],marker[128];
    return seen&&seen->final&&seen->music_word[0]&&!seen->music_control&&
        lk_now_ms()-seen->at<12000&&(seen->music_configured||managed_music_slot())&&
        lx06_scripts_allowed()&&!lx06_session_busy()&&
        lx06_official_bind_read(binding,sizeof(binding))==0&&
        snapshot(marker,sizeof(marker))&&!strcmp(seen->marker,marker)&&
        select_music_provider(&provider);
}
/* A definite busy reply means the song worker never ran. Keep one exact
 * request while the previous job clears and use the usual launch permit. */
static void queue_music_retry(const struct observation *seen) {
    if(!seen->music_configured||!seen->music_busy||pending_music.id[0])return;
    long long now=lk_now_ms();
    strcpy(pending_music.id,seen->id);
    pending_music.next=now+180;
    pending_music.deadline=now+1800;
}

static void retry_music(void) {
    if(!pending_music.id[0])return;
    long long now=lk_now_ms();
    if(now<pending_music.next)return;
    struct observation *seen=find_observation(pending_music.id);
    if(!routed_music_pick(seen)||seen->music_claimed) {
        pending_music.id[0]=0;
        return;
    }
    if(now<pending_music.deadline) {
        char token[160];
        struct music_provider provider;
        seen->music_attempted=0;
        struct observation *obs=accept_music(pending_music.id,token,&provider,0);
        if(obs&&prepare_music(token)&&commit_music(obs,&provider)) {
            pending_music.id[0]=0;
            if(seen->music_speech_claimed&&!music_speaker)music_announcement(seen,0);
            return;
        }
        if(!obs&&seen->music_busy) {
            pending_music.next=now+180;
            return;
        }
    }
    pending_music.id[0]=0;
    seen->music_busy=0;
    if(seen->music_speech_claimed&&!music_speaker)music_announcement(seen,1);
}

/* Start at EOF. Rotation/truncation starts a new stream, never replay the
 * previous boot's command log. Limit work per event-loop iteration. */
static void readlog(void) {
    struct stat st;if(stat(OR_LOG,&st))return;
    if(logfd<0||st.st_ino!=logino) {
        if(logfd>=0)close(logfd);
        logfd=open(OR_LOG,O_RDONLY|O_CLOEXEC|O_NOFOLLOW);if(logfd<0)return;
        logino=st.st_ino;used=0;discard_line=0;
        if(!started){lseek(logfd,0,SEEK_END);started=1;}
    }
    off_t pos=lseek(logfd,0,SEEK_CUR);if(pos>st.st_size){lseek(logfd,0,SEEK_SET);used=0;discard_line=0;}
    char buf[4096];int budget=65536;ssize_t n;
    while(budget>0 && (n=read(logfd,buf,sizeof(buf)))>0) {
        budget-=(int)n;
        for(ssize_t i=0;i<n;i++) {
            if(buf[i]=='\n') {if(!discard_line&&used)instruction(linebuf,used);used=0;discard_line=0;}
            else if(!discard_line) {if(used<sizeof(linebuf))linebuf[used++]=buf[i];else{used=0;discard_line=1;}}
        }
    }
}
/* Consume denied FIFO via its existing HTTP server. nano_httpd retains FIFO
 * ownership and emits its normal fifo_finished notification; no renames or
 * unlink, no PCM buffers, and no extra long-lived process per reply. */
struct drain {int fd;long long until;};static struct drain drains[4];
static int drain_url(const char *url) {
    const char *path=NULL;
    const char *prefix[]={"http://localhost:8888/","http://127.0.0.1:8888/"};
    for(unsigned i=0;i<2;i++)if(!strncmp(url,prefix[i],strlen(prefix[i])))path=url+strlen(prefix[i])-1;
    if(!path || (strncmp(path,"/tmp/tts/",9)&&strncmp(path,"//tmp/tts/",10)) ||
       strstr(path,"..")||strpbrk(path,"\r\n "))return 0;
    int slot;for(slot=0;slot<4;slot++)if(drains[slot].fd<0)break;if(slot==4)return 0;
    int s=socket(AF_INET,SOCK_STREAM|SOCK_CLOEXEC|SOCK_NONBLOCK,0);if(s<0)return 0;
    struct sockaddr_in sa={.sin_family=AF_INET,.sin_port=htons(8888),.sin_addr={htonl(INADDR_LOOPBACK)}};
    if(connect(s,(void *)&sa,sizeof(sa)) && errno!=EINPROGRESS){close(s);return 0;}
    struct pollfd poller={s,POLLOUT,0};
    char req[640];int n=snprintf(req,sizeof(req),"GET %s HTTP/1.0\r\nHost: localhost\r\nConnection: close\r\n\r\n",path);
    if(poll(&poller,1,30)<=0 || send(s,req,(size_t)n,MSG_NOSIGNAL)!=n){close(s);return 0;}
    drains[slot]=(struct drain){s,lk_now_ms()+120000};return 1;
}
static void drain_poll(void) {
    char discard[4096];long long now=lk_now_ms();
    for(int i=0;i<4;i++)if(drains[i].fd>=0) {
        ssize_t n=recv(drains[i].fd,discard,sizeof(discard),MSG_DONTWAIT);
        if(n==0 || (n<0&&errno!=EAGAIN&&errno!=EWOULDBLOCK&&errno!=EINTR)||now>=drains[i].until){close(drains[i].fd);drains[i].fd=-1;}
    }
}
static int capture_dialog(const char *id) {
    long long stop_at=lk_now_ms()+45;
    if(!*id)return 0;
    do {
        int fd=open(OR_NATIVE_QUERY,O_RDONLY|O_CLOEXEC|O_NOFOLLOW|O_NONBLOCK);
        if(fd<0)return 0;
        struct stat st;
        char raw[112],dialog[81],trailing;
        unsigned long long expiry;
        ssize_t n=-1;
        if(!fstat(fd,&st)&&S_ISREG(st.st_mode)&&st.st_uid==0&&
           (st.st_mode&0777)==0600&&st.st_nlink==1)n=read(fd,raw,sizeof(raw)-1);
        close(fd);
        if(n<=0)return 0;
        raw[n]=0;
        long long now=lk_now_ms()/1000;
        if(sscanf(raw,"%llu %80s %c",&expiry,dialog,&trailing)!=2||
           now<0||expiry<=(unsigned long long)now||expiry>(unsigned long long)now+15)return 0;
        if(!strcmp(dialog,id))return 1;
        if(strcmp(dialog,"-")||lk_now_ms()>=stop_at)return 0;
        /* ai_service returns the local dialogue ID before cloud synthesis.
         * Allow for a nearby scheduler turn without suppressing other IDs. */
        usleep(5000);
    } while(lk_now_ms()<stop_at);
    return 0;
}

static void query(int server) {
    int fd=accept4(server,NULL,NULL,SOCK_CLOEXEC|SOCK_NONBLOCK);if(fd<0)return;
    struct ucred peer;socklen_t size=sizeof(peer);struct or_query q;struct or_reply r={OR_MAGIC,0};
    struct pollfd p={fd,POLLIN,0};
    if(getsockopt(fd,SOL_SOCKET,SO_PEERCRED,&peer,&size)||peer.uid!=0||poll(&p,1,10)<=0||
       recv(fd,&q,sizeof(q),MSG_TRUNC)!=sizeof(q)||q.magic!=OR_MAGIC||
       !memchr(q.dialog,0,sizeof(q.dialog))||!memchr(q.url,0,sizeof(q.url))){close(fd);return;}
    readlog(); /* Close the watcher-versus-player race before answering. */
    struct dialog *d=find_dialog(q.dialog,0);
    struct observation *seen=find_observation(q.dialog);
    if((q.action==OR_PLAY||q.action==OR_STOCK_SPEECH)&&capture_dialog(q.dialog)) {
        r.blocked=q.action==OR_PLAY?1:2;
        const char *fifo=q.action==OR_PLAY?q.url:q.url+96;
        if(*fifo&&memchr(fifo,0,q.url+sizeof(q.url)-fifo)&&!drain_url(fifo))
            note("capture-drain-failed","");
        note("native-query-speech-suppressed","");
        (void)send(fd,&r,sizeof(r),MSG_NOSIGNAL);
        close(fd);return;
    }
    if(q.action==OR_STOCK_SPEECH&&q.url[96]&&memchr(q.url+96,0,sizeof(q.url)-96)&&d&&d->canceled) {
        /* A typed stock TTS query carries the FIFO as well as the speech ID.
         * Resolve cancellation here, without a second synchronous gate RPC. */
        r.blocked=2;
        if(!drain_url(q.url+96))note("drain-failed",q.dialog);
        (void)send(fd,&r,sizeof(r),MSG_NOSIGNAL);
        close(fd);return;
    }
    if(q.action==OR_MUSIC_CONTROL&&seen&&seen->music_claimed&&
       matching_control(seen->music_control,q.url)&&lk_now_ms()-seen->at<30000) {
        r.blocked=1;
    }
    if(q.action==OR_STOCK_SPEECH&&seen&&seen->wake_only&&lk_now_ms()-seen->at<30000) {
        /* Wake-only recognizer results are never a second command. */
        r.blocked=2;
    }
    if(q.action==OR_STOCK_SPEECH&&seen&&
       (seen->music_claimed||!strcmp(pending_music.id,seen->id))&&lk_now_ms()-seen->at<12000&&
       (seen->music_control||(seen->music_speech_claimed&&seen->preview&&
          seen->speech_id[0]&&!strcmp(q.url,seen->speech_id)))) {
        /* The managed player owns this exact music response. Keep native
         * preview prompts out of controls and any later preview Speak. */
        r.blocked=2;
        music_note("music-stock-speech-suppressed",0,0);
    }
    /* The stock SDK may submit audio before appending its Speak log. The
     * first typed speech payload for the exact, admitted song dialogue is
     * its playback acknowledgement. Preserve later speech and fail open
     * when the provider cannot take ownership. */
    int music_feedback=q.action==OR_STOCK_SPEECH&&seen&&q.url[0]&&
        seen->music_word[0]&&!seen->music_control&&!seen->music_speech_claimed&&
        (!seen->speech_id[0]||!strcmp(q.url,seen->speech_id))&&lk_now_ms()-seen->at<12000;
    if(q.action==OR_STOCK_SPEECH) {
        char detail[96];
        snprintf(detail,sizeof(detail),"seen=%d final=%d song=%d id=%d match=%d",
            !!seen,seen&&seen->final,seen&&!!seen->music_word[0],!!q.url[0],music_feedback);
        note("speech-admission",detail);
    }
    if(q.action==OR_MUSIC||music_feedback) {
        char token[160];
        struct music_provider provider;
        struct observation *obs=accept_music(q.dialog,token,&provider,0);
        int prepared=obs&&!obs->music_claimed&&prepare_music(token);
        r.blocked=obs&&(obs->music_claimed||prepared);
        if(!r.blocked&&routed_music_pick(seen)) {
            /* An explicitly routed request also belongs to the configured
             * provider between tracks, when no managed slot exists yet. */
            r.blocked=OR_MUSIC_RESELECT_UNAVAILABLE;
            music_note("music-reselect-unavailable",0,0);
        }
        int sent=send(fd,&r,sizeof(r),MSG_NOSIGNAL)==sizeof(r);
        if(r.blocked==OR_MUSIC_RESELECT_UNAVAILABLE&&sent)queue_music_retry(seen);
        if(r.blocked==OR_MUSIC_RESELECT_UNAVAILABLE&&sent&&music_feedback) {
            seen->music_speech_claimed=1;
            if(q.url[96]&&memchr(q.url+96,0,sizeof(q.url)-96))(void)drain_url(q.url+96);
            if(strcmp(pending_music.id,seen->id)&&!music_speaker)music_announcement(seen,1);
        }
        if(r.blocked==1) {
            uint32_t ack=0;
            /* No ready permit if the gate timed out and used stock music. */
            if(sent&&!lk_wait(fd,POLLIN,lk_now_ms()+OR_MUSIC_ACK_MS)&&
               recv(fd,&ack,sizeof(ack),MSG_TRUNC)==sizeof(ack)&&ack==OR_MUSIC_ACK) {
                r.blocked=prepared?commit_music(obs,&provider):1;
                (void)send(fd,&r,sizeof(r),MSG_NOSIGNAL);
                if(r.blocked&&music_feedback) {
                    obs->music_speech_claimed=1;
                    if(q.url[96]&&memchr(q.url+96,0,sizeof(q.url)-96))(void)drain_url(q.url+96);
                    if(!music_speaker)music_announcement(obs,0);
                    note("music-feedback-replaced","accepted");
                }
            }
            else if(prepared) {
                music_note("music-permit-canceled-no-ack",0,0);
                unlink(OR_MUSIC_PERMIT ".new");
            }
        }
        close(fd);return;
    }
    if(r.blocked==2&&q.url[96]&&memchr(q.url+96,0,sizeof(q.url)-96))(void)drain_url(q.url+96);
    if(q.action==OR_PLAY&&d&&d->canceled) {
        /* Deny even on drain failure: never leak a canceled response. Log the
         * resource failure so the failed transfer can be diagnosed. */
        r.blocked=1;if(!drain_url(q.url))note("drain-failed",q.dialog);
        note("blocked",q.dialog);
    }
    (void)send(fd,&r,sizeof(r),MSG_NOSIGNAL);close(fd);
}
#ifndef OR_TEST
int main(void) {
    signal(SIGTERM,stop);signal(SIGINT,stop);signal(SIGPIPE,SIG_IGN);
    int lock=open(OR_SOCKET ".lock",O_CREAT|O_RDWR|O_CLOEXEC|O_NOFOLLOW,0600);
    if(lock<0||flock(lock,LOCK_EX|LOCK_NB))return 2;
    int server=socket(AF_UNIX,SOCK_SEQPACKET|SOCK_CLOEXEC|SOCK_NONBLOCK,0);if(server<0)return 2;
    struct sockaddr_un sa={.sun_family=AF_UNIX};strcpy(sa.sun_path,OR_SOCKET);
    unlink(OR_SOCKET);umask(077);if(bind(server,(void *)&sa,sizeof(sa))||listen(server,8))return 2;
    struct stat query_dir;
    (void)mkdir("/tmp/lx06-native-query",0700);
    int valid_query_dir=!lstat("/tmp/lx06-native-query",&query_dir)&&S_ISDIR(query_dir.st_mode)&&
        query_dir.st_uid==0&&(query_dir.st_mode&0777)==0700;
    int capture_ready=valid_query_dir?
        open(OR_NATIVE_QUERY_READY,O_WRONLY|O_CREAT|O_TRUNC|O_CLOEXEC|O_NOFOLLOW,0600):-1;
    if(capture_ready>=0) {
        char pid[20];
        int n=snprintf(pid,sizeof(pid),"%ld\n",(long)getpid());
        if(n>0&&n<(int)sizeof(pid))(void)write(capture_ready,pid,(size_t)n);
        close(capture_ready);
    }
    for(int i=0;i<4;i++)drains[i].fd=-1;
    load_canceled();registry();
    /* A log created after service startup contains new events, not history. */
    started=access(OR_LOG,F_OK)!=0;
    readlog();notifyfd=inotify_init1(IN_CLOEXEC|IN_NONBLOCK);
    if(notifyfd>=0) {inotify_add_watch(notifyfd,"/tmp/mico_aivs_lab",IN_MODIFY|IN_CREATE|IN_MOVED_TO|IN_DELETE_SELF);inotify_add_watch(notifyfd,OR_APPS,IN_CLOSE_WRITE|IN_MOVED_TO|IN_DELETE);}
    note("ready","shared official command routing");
    while(!quit) {
        struct pollfd fds[6]={{server,POLLIN,0},{notifyfd,POLLIN,0}};
        for(int i=0;i<4;i++)fds[i+2]=(struct pollfd){drains[i].fd,POLLIN,0};
        poll(fds,6,100);
        if(fds[1].revents){char events[4096];while(read(notifyfd,events,sizeof(events))>0){};registry();}
        if(lk_now_ms()>=next_refresh){registry();next_refresh=lk_now_ms()+2000;}
        readlog();if(fds[0].revents)query(server);retry_music();drain_poll();
        if(worker&&waitpid(worker,NULL,WNOHANG)==worker)worker=0;
        if(music_speaker&&waitpid(music_speaker,NULL,WNOHANG)==music_speaker)music_speaker=0;
    }
    if(worker){kill(worker,SIGTERM);waitpid(worker,NULL,0);}
    if(music_speaker){kill(music_speaker,SIGTERM);waitpid(music_speaker,NULL,0);}
    if(valid_query_dir)unlink(OR_NATIVE_QUERY_READY);
    unlink(OR_SOCKET);return 0;
}
#endif
