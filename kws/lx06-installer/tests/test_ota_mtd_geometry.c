/* Pure metadata fixtures. No hardware, files or ioctl calls. */
#include <assert.h>
#include <stdint.h>
#include <stdio.h>
#include "../hooks/upgrade/ota-mtd-geometry.h"
int main(void) {
    uint64_t usable=0;
    assert(!ota_mtd_usable(42074112,131072,2048,1,&usable));
    assert(usable==41943040);
    assert(!ota_mtd_usable(6291456,131072,2048,0,&usable));
    assert(usable==6291456);
    assert(!ota_mtd_usable(6291456,131072,2048,1,&usable));
    assert(usable==6160384);
    assert(ota_mtd_usable(1,0,0,0,&usable));
    assert(ota_mtd_usable(131073,131072,2048,0,&usable));
    assert(ota_mtd_usable(131072,131072,0,0,&usable));
    assert(ota_mtd_usable(131072,131072,4097,0,&usable));
    assert(ota_mtd_usable(131072,131072,2048,-1,&usable));
    assert(ota_mtd_usable(131072,131072,2048,2,&usable));
    assert(!ota_mtd_usable(131072,131072,2048,1,&usable));
    assert(usable==0); /* not bootable, but valid physical accounting */
    assert(ota_mtd_usable(UINT64_MAX,131072,2048,0,&usable));
    assert(ota_mtd_usable(131072,131072,2048,0,NULL));
    puts("MTD usable-capacity fixtures passed (no hardware operations)");
    return 0;
}
