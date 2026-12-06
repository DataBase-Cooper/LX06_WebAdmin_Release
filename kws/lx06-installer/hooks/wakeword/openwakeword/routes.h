#ifndef LX06_OWW_ROUTES_H
#define LX06_OWW_ROUTES_H

#include "openwakeword.h"
#include <errno.h>
#include <fcntl.h>
#include <stdio.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>

#define OWW_ROUTE_FILE "openwakeword-routes"
#define OWW_EXTRA_ROUTE_FILE "openwakeword-extra-routes"
#define OWW_ADDITIONAL_ROUTE_FILE "openwakeword-additional-routes"
#ifndef OWW_ROUTE_DIR
#define OWW_ROUTE_DIR "/data/wakeword"
#endif
enum { OWW_TARGET_SIZE = 80 };
struct oww_routes { char target[OWW_MODELS][OWW_TARGET_SIZE]; };

static inline int oww_managed(void) {
#ifdef LX06_OWW_ROM_ONLY
    return 1;
#else
    return access(OWW_MANAGED_FILE,R_OK)==0;
#endif
}

static inline int oww_target_valid(const char *target) {
    if (!strcmp(target,"official") || !strcmp(target,"disabled")) return 1;
    if (strncmp(target,"script:",7)) return 0;
    const char *script=target+7;
    size_t n=strspn(script,"abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_.-");
    return n && n<=64 && script[0]!='.' && !script[n];
}

static inline void oww_read_route_file(const char *path, char targets[][OWW_TARGET_SIZE], unsigned count) {
    int fd=open(path,O_RDONLY|O_NOFOLLOW|O_CLOEXEC|O_NONBLOCK);
    if (fd<0) {
        for (unsigned i=0;i<count;++i) strcpy(targets[i],"disabled");
        return;
    }
    struct stat st;
    if (fstat(fd,&st) || !S_ISREG(st.st_mode) || st.st_uid!=geteuid() ||
        (st.st_mode&0022) || st.st_size>(off_t)(count*OWW_TARGET_SIZE)) {
        close(fd);
        for (unsigned i=0;i<count;++i) strcpy(targets[i],"disabled");
        return;
    }
    FILE *f=fdopen(fd,"r");
    int valid=f!=NULL;
    for (unsigned i=0;i<count && valid;++i) {
        char *line=targets[i];
        if (!fgets(line,OWW_TARGET_SIZE,f)) { valid=0; break; }
        char *lf=strchr(line,'\n');
        if (!lf) { valid=0; break; }
        *lf=0;
        valid=oww_target_valid(line);
    }
    if (f) {
        if (valid) valid=fgetc(f)==EOF && !ferror(f);
        fclose(f);
    } else close(fd);
    if (!valid)
        for (unsigned i=0;i<count;++i) strcpy(targets[i],"disabled");
}

static inline void oww_read_routes(struct oww_routes *routes) {
    oww_read_route_file(OWW_ROUTE_DIR "/" OWW_ROUTE_FILE,routes->target,OWW_CORE_MODELS);
#ifdef LX06_OWW_EXTRA
    oww_read_route_file(OWW_ROUTE_DIR "/" OWW_EXTRA_ROUTE_FILE,
                        routes->target+OWW_CORE_MODELS,OWW_ORIGINAL_EXTRA_END-OWW_CORE_MODELS);
#ifdef LX06_OWW_EXTENDED
    oww_read_route_file(OWW_ROUTE_DIR "/" OWW_ADDITIONAL_ROUTE_FILE,
                        routes->target+OWW_ADDITIONAL_FIRST,OWW_MODELS-OWW_ADDITIONAL_FIRST);
#endif
#endif
}

#define OWW_THRESHOLD_FILE "openwakeword-thresholds"
#define OWW_EXTRA_THRESHOLD_FILE "openwakeword-extra-thresholds"
#define OWW_ADDITIONAL_THRESHOLD_FILE "openwakeword-additional-thresholds"

static inline int oww_threshold_parse(const char *text)
{
    if (!text[0] || text[0]<'1' || text[0]>'9') return 0;
    int value=text[0]-'0';
    if (!text[1]) return value;
    if (text[1]<'0' || text[1]>'9' || text[2]) return 0;
    return value*10+text[1]-'0';
}

static inline void oww_read_threshold_file(const char *path, int *values, unsigned count)
{
    int fd=open(path,O_RDONLY|O_NOFOLLOW|O_CLOEXEC|O_NONBLOCK);
    if (fd<0) return;
    struct stat st;
    if (fstat(fd,&st) || !S_ISREG(st.st_mode) || st.st_uid!=geteuid() ||
        (st.st_mode&0022) || st.st_size>(off_t)(count*3)) {
        close(fd);
        return;
    }
    FILE *f=fdopen(fd,"r");
    if (!f) { close(fd); return; }
    int next[OWW_MODELS], ok=1;
    for (unsigned i=0;i<count;++i) {
        char line[4];
        if (!fgets(line,sizeof(line),f)) { ok=0; break; }
        char *end=strchr(line,'\n');
        if (!end) { ok=0; break; }
        *end=0;
        if (!(next[i]=oww_threshold_parse(line))) { ok=0; break; }
    }
    if (ok && fgetc(f)==EOF && !ferror(f)) memcpy(values,next,count*sizeof(*next));
    fclose(f);
}

static inline void oww_read_thresholds(int values[OWW_MODELS])
{
    for (unsigned i=0;i<OWW_MODELS;++i) values[i]=(int)(100.f*oww_threshold(i)+0.5f);
    oww_read_threshold_file(OWW_ROUTE_DIR "/" OWW_THRESHOLD_FILE,values,OWW_CORE_MODELS);
#ifdef LX06_OWW_EXTRA
    oww_read_threshold_file(OWW_ROUTE_DIR "/" OWW_EXTRA_THRESHOLD_FILE,
                            values+OWW_CORE_MODELS,OWW_ORIGINAL_EXTRA_END-OWW_CORE_MODELS);
#ifdef LX06_OWW_EXTENDED
    oww_read_threshold_file(OWW_ROUTE_DIR "/" OWW_ADDITIONAL_THRESHOLD_FILE,
                            values+OWW_ADDITIONAL_FIRST,OWW_MODELS-OWW_ADDITIONAL_FIRST);
#endif
#endif
}

#define OWW_NEAR_FILE "openwakeword-near"
#define OWW_EXTRA_NEAR_FILE "openwakeword-extra-near"
#define OWW_ADDITIONAL_NEAR_FILE "openwakeword-additional-near"

static inline unsigned oww_read_near_file(const char *path, unsigned size)
{
    int fd=open(path,O_RDONLY|O_NOFOLLOW|O_CLOEXEC|O_NONBLOCK);
    if (fd<0) return errno==ENOENT ? (1u<<size)-1u : 0;
    struct stat st;
    char values[OWW_MODELS+1];
    ssize_t count=-1;
    if (!fstat(fd,&st) && S_ISREG(st.st_mode) && st.st_uid==geteuid() &&
        !(st.st_mode&0022) && size<sizeof(values) && st.st_size==(off_t)(size+1))
        count=read(fd,values,size+1);
    close(fd);
    if (count!=(ssize_t)(size+1) || values[size]!='\n') return 0;
    unsigned mask=0;
    for (unsigned i=0;i<size;++i) {
        if (values[i]!='0' && values[i]!='1') return 0;
        if (values[i]=='1') mask|=1u<<i;
    }
    return mask;
}

static inline unsigned oww_read_near_mask(void)
{
    unsigned mask=oww_read_near_file(OWW_ROUTE_DIR "/" OWW_NEAR_FILE,OWW_CORE_MODELS);
#if defined(LX06_OWW_EXTRA) && defined(LX06_OWW_EXTRA_VERIFIERS)
    mask|=oww_read_near_file(OWW_ROUTE_DIR "/" OWW_EXTRA_NEAR_FILE,
                            OWW_ORIGINAL_EXTRA_END-OWW_CORE_MODELS)<<OWW_CORE_MODELS;
#ifdef LX06_OWW_EXTENDED
    mask|=oww_read_near_file(OWW_ROUTE_DIR "/" OWW_ADDITIONAL_NEAR_FILE,
                            OWW_MODELS-OWW_ADDITIONAL_FIRST)<<OWW_ADDITIONAL_FIRST;
#endif
#endif
    return mask;
}

static inline unsigned oww_enabled_mask(void) {
    int managed=oww_managed();
    struct oww_routes routes;
    if (managed) oww_read_routes(&routes);
    unsigned result=0;
    for (unsigned i=0;i<OWW_MODELS;++i)
        if (oww_model_active(i) && (!managed || strcmp(routes.target[i],"disabled"))) result|=1u<<i;
    return result;
}

#endif

