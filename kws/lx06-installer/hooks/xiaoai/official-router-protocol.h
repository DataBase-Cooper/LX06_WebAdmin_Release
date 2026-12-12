/* Local, root-only command router protocol. No shell text or network listener. */
#ifndef LX06_OFFICIAL_ROUTER_PROTOCOL_H
#define LX06_OFFICIAL_ROUTER_PROTOCOL_H
#include <stdint.h>
#include <string.h>
#include <unistd.h>
#include <sys/socket.h>
#include <sys/un.h>
#include <poll.h>
#ifndef OR_SOCKET
#define OR_SOCKET "/tmp/lx06-official-router.sock"
#endif
#define OR_MAGIC 0x4f523031U
#ifndef OR_CANCELED
#define OR_CANCELED "/tmp/lx06-official-canceled"
#endif
#define OR_MAX_CANCELED 4096
struct or_canceled { uint32_t magic,count;char ids[OR_MAX_CANCELED][96]; };
/* A mixed-version gate/router falls back to stock music. */
enum { OR_PLAY=1, OR_PING=2, OR_MUSIC=4, OR_STOCK_SPEECH=5, OR_MUSIC_CONTROL=6,
       OR_MEDIA_WITHOUT_DIALOG=7 };
#define OR_MUSIC_ACK 0x4f524143U
#define OR_CANCELED_MEDIA 2
#define OR_MUSIC_RESELECT_UNAVAILABLE 3
/* Keeper persists the launch record before its own 250 ms exec window.
 * Allow that write and exec acknowledgement to finish during playback. */
#define OR_MUSIC_KEEPER_MS 650
#define OR_MUSIC_REPLY_MS 800
#define OR_MUSIC_ACK_MS 60
#define OR_MUSIC_COMMIT_MS 80
struct or_query { uint32_t magic, action; char dialog[96], url[512]; };
struct or_reply { uint32_t magic; int32_t blocked; };
/* Fail open before acknowledging a prepared handoff. After sending the ACK,
 * only an explicit refusal can return ownership to the stock player. */
static inline int or_call(const struct or_query *q) {
    int fd=socket(AF_UNIX,SOCK_SEQPACKET|SOCK_CLOEXEC|SOCK_NONBLOCK,0);
    if(fd<0) return -1;
    struct sockaddr_un sa={.sun_family=AF_UNIX};
    strncpy(sa.sun_path,OR_SOCKET,sizeof(sa.sun_path)-1);
    int result=-1;
    if(connect(fd,(void *)&sa,sizeof(sa))==0) {
        struct ucred peer; socklen_t n=sizeof(peer);
        if(!getsockopt(fd,SOL_SOCKET,SO_PEERCRED,&peer,&n) && peer.uid==0 &&
           send(fd,q,sizeof(*q),MSG_NOSIGNAL)==sizeof(*q)) {
            struct pollfd p={fd,POLLIN,0};
            struct or_reply r;
            int takes_music = q->action==OR_MUSIC || q->action==OR_STOCK_SPEECH;
            int wait_ms=takes_music||q->action==OR_MUSIC_CONTROL||
                q->action==OR_MEDIA_WITHOUT_DIALOG?OR_MUSIC_REPLY_MS:120;
            if(poll(&p,1,wait_ms)>0 &&
               recv(fd,&r,sizeof(r),MSG_TRUNC)==sizeof(r) && r.magic==OR_MAGIC) {
                result=r.blocked;
                if(takes_music && result==1) {
                    uint32_t ack=OR_MUSIC_ACK;
                    result=-1;
                    p.revents=0;
                    if(send(fd,&ack,sizeof(ack),MSG_NOSIGNAL)==sizeof(ack)) {
                        /* A missing reply cannot prove the worker did not start. */
                        result=1;
                        if(poll(&p,1,OR_MUSIC_COMMIT_MS)>0&&
                           recv(fd,&r,sizeof(r),MSG_TRUNC)==sizeof(r)&&r.magic==OR_MAGIC&&
                           r.blocked==0) result=0;
                    }
                }
            }
        }
    }
    close(fd);return result;
}
#endif
