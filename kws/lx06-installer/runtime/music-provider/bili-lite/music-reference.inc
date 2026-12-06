/* Inspect accepted, scaled playback blocks for the first-turn voice gate.
 * This never feeds or changes the stock AEC's hardware playback reference. */
#include "../../common/local_music_reference.h"

static void offer_music_reference(const int16_t *pcm, unsigned frames)
{
    static const struct sockaddr_un address={
        .sun_family=AF_UNIX, .sun_path=LX06_MUSIC_REFERENCE_PATH
    };
    static int fd=-1, subscribed;
    static int64_t check_at;
    static unsigned phase, accumulated, previous_rate;
    static int32_t sum;
    static uint32_t sequence;
    int64_t now=millis();
    if (now>=check_at) {
        if (fd<0) fd=socket(AF_UNIX,SOCK_DGRAM|SOCK_NONBLOCK|SOCK_CLOEXEC,0);
        subscribed=fd>=0 && connect(fd,(const struct sockaddr *)&address,sizeof(address))==0;
        check_at=now+200;
    }
    if (!subscribed || sample_rate<LX06_MUSIC_REFERENCE_RATE || !channels) {
        phase=accumulated=0;
        sum=0;
        previous_rate=0;
        return;
    }
    if (previous_rate!=sample_rate) {
        previous_rate=sample_rate;
        phase=accumulated=0;
        sum=0;
    }
    struct lx06_music_reference packet={
        .magic=LX06_MUSIC_REFERENCE_MAGIC, .producer=(uint32_t)getpid()
    };
    while (frames--) {
        int32_t mono=0;
        for (unsigned i=0;i<channels;++i) mono+=*pcm++;
        sum+=mono/(int32_t)channels;
        ++accumulated;
        phase+=LX06_MUSIC_REFERENCE_RATE;
        if (phase<sample_rate) continue;
        phase-=sample_rate;
        packet.pcm[packet.samples++]=(int16_t)(sum/(int32_t)accumulated);
        sum=0;
        accumulated=0;
        if (packet.samples<LX06_MUSIC_REFERENCE_SAMPLES) continue;
        packet.sequence=sequence++;
        size_t bytes=offsetof(struct lx06_music_reference,pcm)+packet.samples*sizeof(packet.pcm[0]);
        if (send(fd,&packet,bytes,MSG_DONTWAIT|MSG_NOSIGNAL)!=(ssize_t)bytes) {
            subscribed=0;
            break;
        }
        packet.samples=0;
    }
    if (packet.samples && subscribed) {
        packet.sequence=sequence++;
        size_t bytes=offsetof(struct lx06_music_reference,pcm)+packet.samples*sizeof(packet.pcm[0]);
        if (send(fd,&packet,bytes,MSG_DONTWAIT|MSG_NOSIGNAL)!=(ssize_t)bytes) subscribed=0;
    }
}
