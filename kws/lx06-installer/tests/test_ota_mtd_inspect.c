/* Real inspector + CLI with syscall seams: never access any real MTD node. */
#include <assert.h>
#include <errno.h>
#include <fcntl.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <sys/ioctl.h>
#include <unistd.h>
#include <mtd/mtd-user.h>
enum {
    CLEAN, OPEN_FAIL, NOT_CHAR, ZERO_ERASE, ECC_BEFORE_FAIL, ECC_OLD_FAILED,
    BAD_QUERY_FAIL, COUNT_MISMATCH, ECC_NEW_FAILED, POSITION_SWAP,
    CORRECTED_UP, CORRECTED_DOWN, GEOMETRY_CHANGE, INFO_AFTER_FAIL,
    FSTAT_FAIL, INFO_BEFORE_FAIL, ECC_AFTER_FAIL, BAD_QUERY_SECOND_FAIL,
    BBT_CHANGE, BAD_COUNT_CHANGE, CORRECTED_WRAP, BAD_QUERY_LAST_FAIL,
    FAULT_COUNT
};
static int fault, opens, closes, writable, info_queries, ecc_queries;
static unsigned queries, test_count;
static struct mtd_info_user geometry;
static unsigned bad_mode; /* 0: middle; 1: first/middle/last; 2: all; 3: none */
static void reset_fixture(void) {
    opens=closes=writable=info_queries=ecc_queries=0;queries=0;
    fault=CLEAN;bad_mode=0;memset(&geometry,0,sizeof(geometry));
    geometry.type=MTD_NANDFLASH;geometry.size=42074112;
    geometry.erasesize=131072;geometry.writesize=2048;
}
static unsigned blocks(void) {return geometry.erasesize ? geometry.size/geometry.erasesize : 0;}
static int expected_bad(unsigned b) {
    unsigned n=blocks();
    if(bad_mode==3)return 0;
    if(bad_mode==2)return 1;
    if(bad_mode==1)return b==0 || b==n/2 || b==n-1;
    return b==n/2;
}
static unsigned expected_count(void) {
    unsigned count=0;
    for(unsigned b=0;b<blocks();b++)count+=(unsigned)expected_bad(b);
    return count;
}
static int fixture_open(const char *path,int flags) {
    assert(!strcmp(path,"/dev/mtd2") || !strcmp(path,"/dev/mtd3") ||
           !strcmp(path,"/dev/mtd4") || !strcmp(path,"/dev/mtd5"));
    opens++;queries=0;info_queries=ecc_queries=0;
    if((flags&O_ACCMODE)!=O_RDONLY)writable++;
    assert(flags==(O_RDONLY|O_CLOEXEC|O_NOFOLLOW));
    return fault==OPEN_FAIL ? -1 : 9;
}
static int fixture_close(int fd) {assert(fd==9);closes++;return 0;}
static int fixture_fstat(int fd,struct stat *st) {
    assert(fd==9);memset(st,0,sizeof(*st));
    st->st_mode=fault==NOT_CHAR ? S_IFREG : S_IFCHR;
    return fault==FSTAT_FAIL ? -1 : 0;
}
static int fixture_ioctl(int fd,unsigned long request,void *arg) {
    assert(fd==9);
    if(request==MEMGETINFO) {
        struct mtd_info_user *m=arg;*m=geometry;info_queries++;
        if(fault==ZERO_ERASE)m->erasesize=0;
        if(fault==GEOMETRY_CHANGE && info_queries==2)m->writesize=4096;
        if(fault==INFO_BEFORE_FAIL || (fault==INFO_AFTER_FAIL && info_queries==2))return -1;
        return 0;
    }
    if(request==ECCGETSTATS) {
        struct mtd_ecc_stats *e=arg;memset(e,0,sizeof(*e));ecc_queries++;
        e->badblocks=expected_count();e->corrected=fault==CORRECTED_WRAP ? UINT32_MAX : 7;
        if(fault==ECC_BEFORE_FAIL || (fault==ECC_AFTER_FAIL && ecc_queries==2))return -1;
        if(fault==ECC_OLD_FAILED || (fault==ECC_NEW_FAILED && ecc_queries==2))e->failed=1;
        if(ecc_queries==2) {
            if(fault==CORRECTED_UP)e->corrected=8;
            if(fault==CORRECTED_DOWN || fault==CORRECTED_WRAP)e->corrected=0;
            if(fault==BBT_CHANGE)e->bbtblocks=1;
            if(fault==BAD_COUNT_CHANGE)e->badblocks++;
        }
        return 0;
    }
    assert(request==MEMGETBADBLOCK); /* No write/erase or data read ioctl allowed. */
    int64_t offset=*(int64_t *)arg;
    unsigned n=blocks(), b=queries%n, pass=queries/n;
    assert(pass<2 && offset==(int64_t)((uint64_t)b*geometry.erasesize));
    queries++;
    if(fault==BAD_QUERY_FAIL || (fault==BAD_QUERY_SECOND_FAIL && pass==1 && b==n/2) ||
       (fault==BAD_QUERY_LAST_FAIL && pass==1 && b==n-1))return -1;
    if(fault==POSITION_SWAP)return b==(pass ? n/2+1 : n/2);
    if(fault==COUNT_MISMATCH)return 0;
    return expected_bad(b) ? 7 : 0; /* Any positive ioctl return means bad. */
}
#define open fixture_open
#define close fixture_close
#define fstat fixture_fstat
#define ioctl fixture_ioctl
#define main inspector_cli_main
#include "../hooks/upgrade/ota-mtd-inspect.c"
#undef main
#undef open
#undef close
#undef fstat
#undef ioctl
static struct ota_mtd_result inspect_case(int success) {
    struct ota_mtd_result r;
    memset(&r,0xa5,sizeof(r)); /* No stale evidence survives reuse/failure. */
    int rc=ota_mtd_inspect("/dev/mtd5",&r);
    assert(opens==1 && writable==0 && closes==(fault==OPEN_FAIL ? 0 : 1));
    assert((rc==0)==success);test_count++;
    if(success) {
        assert(r.error==NULL && r.positions_stable==1 && r.scans_completed==2);
        assert(r.block_count==blocks() && r.bitmap_bytes==(blocks()+7)/8);
        assert(queries==2*blocks() && info_queries==2 && ecc_queries==2);
        assert(r.bad==expected_count());
        assert(r.usable==(uint64_t)geometry.size-(uint64_t)r.bad*geometry.erasesize);
        assert(r.ecc_before_valid && r.ecc_after_valid);
        assert(r.ecc_before.corrected==7 && r.ecc.corrected==7 && r.corrected_delta==0);
        for(unsigned b=0;b<OTA_MTD_MAX_BLOCKS;b++)
            assert(!!(r.bad_bitmap[b/8]&(1U<<(b%8)))==(b<blocks() && expected_bad(b)));
    } else {
        assert(r.error && r.usable==0 && r.positions_stable==0 && r.bitmap_bytes==0);
        for(unsigned b=0;b<sizeof(r.bad_bitmap);b++)assert(r.bad_bitmap[b]==0);
    }
    return r;
}
struct output_limit {size_t remaining;};
static ssize_t limited_output(void *cookie,const char *data,size_t size) {
    struct output_limit *limit=cookie;(void)data;
    if(size>limit->remaining) {errno=ENOSPC;return -1;}
    limit->remaining-=size;return (ssize_t)size;
}
static void test_output_truncation(void) {
    const size_t limits[]={0,128,65536};
    for(unsigned i=0;i<sizeof(limits)/sizeof(limits[0]);i++) {
        reset_fixture();geometry.size=2147483648U;geometry.erasesize=32768;bad_mode=1;
        struct output_limit limit={limits[i]};
        cookie_io_functions_t io={.write=limited_output};
        FILE *sink=fopencookie(&limit,"w",io), *saved=stdout;
        assert(sink);stdout=sink;
        char *args[]={"inspector","--read-only",NULL};
        int rc=inspector_cli_main(2,args);
        (void)fflush(sink);assert(ferror(sink));
        stdout=saved;fclose(sink);
        assert(rc!=0);test_count++;
    }
}
int main(int argc,char **argv) {
    reset_fixture();
    if(argc==3 && !strcmp(argv[1],"--json")) {
        if(!strcmp(argv[2],"max")) {
            geometry.size=2147483648U;geometry.erasesize=32768;bad_mode=1;
        } else if(!strcmp(argv[2],"failure"))fault=POSITION_SWAP;
        else if(!strcmp(argv[2],"ecc-failure"))fault=ECC_AFTER_FAIL;
        else if(!strcmp(argv[2],"ecc-before-failure"))fault=ECC_BEFORE_FAIL;
        else if(!strcmp(argv[2],"corrected-up"))fault=CORRECTED_UP;
        else if(!strcmp(argv[2],"corrected-wrap"))fault=CORRECTED_WRAP;
        else assert(!strcmp(argv[2],"normal"));
        char *args[]={"inspector","--read-only",NULL};
        return inspector_cli_main(2,args);
    }
    assert(argc==1);
    assert(sizeof(struct ota_mtd_result)<8704); /* Result storage, no heap. */
    for(int f=CLEAN;f<FAULT_COUNT;f++) {
        reset_fixture();fault=f;
        struct ota_mtd_result r=inspect_case(f==CLEAN);
        if(f==POSITION_SWAP) {
            assert(!strcmp(r.error,"bad_block_positions_changed"));
            assert(r.bad==1 && r.scans_completed==2 && r.ecc_after_valid);
        }
        if(f==ECC_OLD_FAILED || f==ECC_NEW_FAILED)assert(r.ecc.failed==1);
        if(f==CORRECTED_UP || f==CORRECTED_DOWN || f==CORRECTED_WRAP) {
            assert(r.ecc_before_valid && r.ecc_after_valid);
            assert(r.corrected_delta==(f==CORRECTED_UP ? 1 : f==CORRECTED_DOWN ? -7 : -(int64_t)UINT32_MAX));
        }
        if(f==ECC_BEFORE_FAIL)assert(!r.ecc_before_valid && !r.ecc_after_valid);
        if(f==ECC_AFTER_FAIL)assert(r.ecc_before_valid && !r.ecc_after_valid);
    }
    /* First/middle/tail, all-bad (valid zero capacity), none, and partial byte. */
    for(unsigned mode=0;mode<4;mode++) {
        reset_fixture();bad_mode=mode;inspect_case(1);
    }
    const unsigned counts[]={1,7,8,9,65535,65536};
    for(unsigned i=0;i<sizeof(counts)/sizeof(counts[0]);i++) {
        reset_fixture();geometry.erasesize=32768;geometry.size=counts[i]*32768U;
        bad_mode=1;inspect_case(1);
    }
    /* Upper address range stays 64-bit even on the 32-bit ARM build. */
    reset_fixture();geometry.size=0xffff0000U;geometry.erasesize=65536;bad_mode=1;inspect_case(1);
    reset_fixture();geometry.size=UINT32_MAX;geometry.erasesize=UINT32_MAX;
    geometry.writesize=1;inspect_case(1);
    reset_fixture();geometry.type=MTD_MLCNANDFLASH;inspect_case(1);
    /* Oversized geometries fail before ECC and traversal, never truncate. */
    for(unsigned i=0;i<2;i++) {
        reset_fixture();geometry.size=i ? UINT32_MAX : 65537U;
        geometry.erasesize=geometry.writesize=1;
        struct ota_mtd_result r=inspect_case(0);
        assert(!strcmp(r.error,"bad_block_bitmap_limit") && queries==0 && ecc_queries==0);
    }
    for(unsigned i=0;i<6;i++) {
        reset_fixture();
        if(i==0)geometry.size=0;
        if(i==1)geometry.writesize=0;
        if(i==2)geometry.size--;
        if(i==3)geometry.writesize=3000;
        if(i==4)geometry.type=MTD_NORFLASH;
        if(i==5)geometry.erasesize=geometry.size+1;
        inspect_case(0);assert(queries==0 && ecc_queries==0);
    }
    test_output_truncation();
    printf("Read-only MTD inspector: %u cases passed; sizeof(result)=%zu; bitmap_bound=%u\n",
           test_count,sizeof(struct ota_mtd_result),OTA_MTD_BITMAP_BYTES);
    return 0;
}

