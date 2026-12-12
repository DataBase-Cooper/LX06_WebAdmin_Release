/* Gate the official client's synchronous TTS and music submissions. Built
 * only for the verified stock mico_aivs_lab/libubus ABI. */
#define _GNU_SOURCE
#include <dlfcn.h>
#include <arpa/inet.h>
#include <stdlib.h>
#include <stdio.h>
#include <syslog.h>
#include <fcntl.h>
#include "official-router-protocol.h"
#include "session-owner.h"
#ifndef OR_GATE_PID
#define OR_GATE_PID "/tmp/lx06-official-gate.pid"
#endif
__attribute__((constructor)) static void gate_loaded(void) {
    char executable[128];ssize_t length=readlink("/proc/self/exe",executable,sizeof(executable)-1);
    if(length<=0)return;
    executable[length]=0;
    const char *base=strrchr(executable,'/');
    if(!base||strcmp(base+1,"mico_aivs_lab"))return;
    char data[96];int n=snprintf(data,sizeof(data),"%u %llu\n",(unsigned)getpid(),
                               (unsigned long long)lx06_process_ticks(getpid()));
    int f=open(OR_GATE_PID,O_WRONLY|O_CREAT|O_TRUNC|O_CLOEXEC|O_NOFOLLOW,0600);
    if(f>=0){(void)write(f,data,(size_t)n);close(f);}
}
static int canceled(const char *id) {
    if(!*id)return 0;
    int f=open(OR_CANCELED,O_RDONLY|O_CLOEXEC|O_NOFOLLOW);if(f<0)return 0;
    uint32_t header[2];char key[96];
    if(read(f,header,sizeof(header))!=sizeof(header)||header[0]!=OR_MAGIC||header[1]>OR_MAX_CANCELED){close(f);return 0;}
    for(unsigned i=0;i<header[1];i++) {
        if(read(f,key,sizeof(key))!=sizeof(key))break;
        if(!strncmp(key,id,96)){close(f);return 1;}
    }
    close(f);
    return 0;
}
#ifdef __arm__
__asm__(".symver dlsym,dlsym@GLIBC_2.4");
#endif
typedef int (*invoke_fn)(void *,uint32_t,const char *,void *,void *,void *,int,int);
/* libubox blobmsg wire format: network-order type/length, padded name header,
 * then value. Read only bounded STRING attributes; no dependency on its ABI. */
static const unsigned char *attribute(const void *blob,const char *key,unsigned type,size_t *length) {
    if(!blob) return 0;
    const unsigned char *b=blob;
    uint32_t raw;memcpy(&raw,b,4);
    size_t total=ntohl(raw)&0xffffff;
    if(total<4 || total>1048576) return 0;
    for(size_t pos=4;pos+6<=total;) {
        memcpy(&raw,b+pos,4);raw=ntohl(raw);
        size_t len=raw&0xffffff;
        if(len<6 || len>total-pos) return 0;
        uint16_t nl;memcpy(&nl,b+pos+4,2);size_t name=ntohs(nl);
        size_t header=(2+name+1+3)&~(size_t)3;
        if((raw>>24&127)==type && header+4<len && name==strlen(key) &&
           !memcmp(b+pos+6,key,name) && b[pos+6+name]==0) {
            *length=len-4-header;
            return b+pos+4+header;
        }
        pos+=(len+3)&~(size_t)3;
    }
    return 0;
}
static int field(const void *blob,const char *key,char *out,size_t cap) {
    size_t length;
    const unsigned char *value=attribute(blob,key,3,&length);
    if(!value)return 0;
    const unsigned char *end=memchr(value,0,length);
    if(!end || (size_t)(end-value)>=cap)return 0;
    memcpy(out,value,(size_t)(end-value)+1);
    return 1;
}
static int stock_speech(const void *blob) {
    size_t length,url_length;
    const unsigned char *url=attribute(blob,"url",3,&url_length);
    char media[32];
    if(!field(blob,"media",media,sizeof(media)) ||
       strcmp(media,"mibrain") || !url || url_length<9 ||
       (memcmp(url,"https://",8) && memcmp(url,"http://",7)))return 0;
    const unsigned char *value=attribute(blob,"type",5,&length);
    if(value && length==4)return !memcmp(value,"\0\0\0\1",4);
    value=attribute(blob,"type",4,&length);
    if(value && length==8)return !memcmp(value,"\0\0\0\0\0\0\0\1",8);
    char type_text[4];
    return field(blob,"type",type_text,sizeof(type_text))&&!strcmp(type_text,"1");
}
static int stock_remote_media(const void *blob,const char *url) {
    char media[32];
    return field(blob,"media",media,sizeof(media)) && !strcmp(media,"mibrain") &&
        (!strncmp(url,"https://",8) || !strncmp(url,"http://",7));
}
int ubus_invoke_fd(void *ctx,uint32_t obj,const char *method,void *msg,
                   void *cb,void *priv,int timeout,int fd) {
    static invoke_fn original;
    invoke_fn invoke=__atomic_load_n(&original,__ATOMIC_ACQUIRE);
    if(!invoke){invoke=(invoke_fn)dlsym(RTLD_NEXT,"ubus_invoke_fd");__atomic_store_n(&original,invoke,__ATOMIC_RELEASE);}
    if(!invoke) return 9;
    if(method && !strcmp(method,"player_play_music")) {
        struct or_query q={.magic=OR_MAGIC,.action=OR_MUSIC};
        if(field(msg,"dialog_id",q.dialog,sizeof(q.dialog))) {
            int route=or_call(&q);
            if(route==1||route==OR_CANCELED_MEDIA||route==OR_MUSIC_RESELECT_UNAVAILABLE||
               (route<0&&canceled(q.dialog)))return 0;
        } else {
            q.action=OR_MEDIA_WITHOUT_DIALOG;
            if(or_call(&q)==1)return 0;
        }
    }
    if(method && !strcmp(method,"player_play_operation")) {
        struct or_query q={.magic=OR_MAGIC,.action=OR_MUSIC_CONTROL};
        if(field(msg,"dialog_id",q.dialog,sizeof(q.dialog)) &&
           field(msg,"action",q.url,sizeof(q.url))) {
            int blocked=or_call(&q);
            if(blocked==1 || (blocked<0 && canceled(q.dialog)))return 0;
        }
    }
    if(method && !strcmp(method,"player_play_url")) {
        struct or_query q={.magic=OR_MAGIC,.action=OR_PLAY};
        field(msg,"dialog_id",q.dialog,sizeof(q.dialog));
        int url_present=field(msg,"url",q.url,sizeof(q.url));
        int is_speech=stock_speech(msg);
        int fifo=url_present && strstr(q.url,"/tmp/tts/");
        int combined_fifo=fifo&&is_speech&&q.dialog[0]&&strlen(q.url)<sizeof(q.url)-96;
        if(!q.dialog[0] && url_present && !fifo && !is_speech && stock_remote_media(msg,q.url)) {
            struct or_query media={.magic=OR_MAGIC,.action=OR_MEDIA_WITHOUT_DIALOG};
            if(or_call(&media)==1)return 0;
        }
        if(fifo&&!combined_fifo) {
            int blocked=or_call(&q);
            syslog(LOG_INFO,"lx06-official-gate: submit dialog=%s blocked=%d",q.dialog,blocked);
            if(blocked==1 || (blocked<0 && canceled(q.dialog))) return 0;
        }
        if(q.dialog[0] && is_speech) {
            struct or_query speech={.magic=OR_MAGIC,.action=OR_STOCK_SPEECH};
            memcpy(speech.dialog,q.dialog,sizeof(speech.dialog));
            (void)field(msg,"instruction_id",speech.url,96);
            if(combined_fifo)strcpy(speech.url+96,q.url);
            int blocked=or_call(&speech);
            if(combined_fifo)syslog(LOG_INFO,"lx06-official-gate: submit dialog=%s blocked=%d",q.dialog,blocked);
            if(blocked>0 || (blocked<0 && canceled(q.dialog)))return 0;
        } else if(q.dialog[0] && url_present && !fifo) {
            /* Stock stories can arrive as ordinary URL playback. The router
             * needs only the dialogue ID for this ownership check. */
            q.url[0]=0;
            int blocked=or_call(&q);
            if(blocked==1 || (blocked<0 && canceled(q.dialog)))return 0;
        }
    }
    return invoke(ctx,obj,method,msg,cb,priv,timeout,fd);
}
