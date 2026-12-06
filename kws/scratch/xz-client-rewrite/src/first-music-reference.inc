#include "../../../lx06-installer/runtime/common/local_music_reference.h"

typedef struct {
    db_echo reference;
    int fd;
    uint32_t producer, expected, received;
} xz_first_music_reference;

static int first_reference_bound;

__attribute__((destructor)) static void remove_first_music_reference(void) {
    if (first_reference_bound) unlink(LX06_MUSIC_REFERENCE_PATH);
    first_reference_bound = 0;
}

static void open_first_music_reference(xz_first_music_reference *music) {
    static const struct sockaddr_un address = {.sun_family=AF_UNIX,.sun_path=LX06_MUSIC_REFERENCE_PATH};
    int fd=socket(AF_UNIX,SOCK_DGRAM|SOCK_NONBLOCK|SOCK_CLOEXEC,0);
    if (fd<0) return;
    struct stat status;
    if (!lstat(LX06_MUSIC_REFERENCE_PATH,&status) && S_ISSOCK(status.st_mode) && status.st_uid==geteuid()) {
        int old=socket(AF_UNIX,SOCK_DGRAM|SOCK_CLOEXEC,0);
        if (old>=0) {
            if (connect(old,(const struct sockaddr *)&address,sizeof(address))<0 && errno==ECONNREFUSED)
                unlink(LX06_MUSIC_REFERENCE_PATH);
            close(old);
        }
    }
    if (bind(fd,(const struct sockaddr *)&address,sizeof(address))<0) {close(fd);return;}
    first_reference_bound=1;
    if (pthread_mutex_init(&music->reference.lock,NULL)) {
        remove_first_music_reference();
        close(fd);
        return;
    }
    music->fd=fd;
    (void)chmod(LX06_MUSIC_REFERENCE_PATH,0600);
}

static void close_first_music_reference(xz_first_music_reference *music) {
    if (music->fd<0) return;
    close(music->fd);
    music->fd=-1;
    remove_first_music_reference();
    pthread_mutex_destroy(&music->reference.lock);
}

static void receive_first_music_reference(xz_first_music_reference *music,uint64_t now) {
    if (!music || music->fd<0) return;
    for (unsigned i=0;i<12;++i) {
        struct lx06_music_reference packet;
        ssize_t bytes=recv(music->fd,&packet,sizeof(packet),MSG_TRUNC|MSG_DONTWAIT);
        if (bytes<0) return;
        if (bytes<(ssize_t)offsetof(struct lx06_music_reference,pcm) ||
            packet.magic!=LX06_MUSIC_REFERENCE_MAGIC || !packet.samples ||
            packet.samples>LX06_MUSIC_REFERENCE_SAMPLES ||
            (size_t)bytes!=offsetof(struct lx06_music_reference,pcm)+packet.samples*sizeof(packet.pcm[0]))
            continue;
        if (music->producer!=packet.producer || music->expected!=packet.sequence) {
            music->reference.used=0;
            music->reference.phase=0;
            music->reference.sum=0;
        }
        music->producer=packet.producer;
        music->expected=packet.sequence+1;
        ++music->received;
        db_echo_reference_rate(&music->reference,(unsigned char *)packet.pcm,packet.samples*sizeof(packet.pcm[0]),
                               now,LX06_MUSIC_REFERENCE_RATE);
    }
}
