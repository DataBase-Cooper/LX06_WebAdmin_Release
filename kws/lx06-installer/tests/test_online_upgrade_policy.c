/* Pure fixture tests: never open real flash or execute a command. */
#include <assert.h>
#include <stdio.h>
#include <string.h>
#include "../hooks/upgrade/ota-policy.h"
int main(void) {
    ota_policy base = { .model="LX06", .root_slot=0, .boot_slot=0, .shared_data=1,
        .safety_known=1, .health_window_complete=1,
        .geometry_known=1, .kernel_capacity=6291456, .rootfs_capacity=41943040,
        .package_bytes=4096+1024+2048, .tmp_free=64u*1024*1024, .mem_available=64u*1024*1024,
        .writer_verified=1, .rollback_verified=1, .reset_verified=1,
        .preserve_data_verified=1 };
    ota_policy p=base;
    assert(ota_policy_block(&p,1024,2048)==NULL);
    /* Known bad blocks are supported by the qualified logical mapping.
     * Capacity fields describe usable bytes, not raw partition sizes. */
    p.bad_rootfs=1;
    assert(ota_policy_block(&p,1024,2048)==NULL);
    p.bad_kernel=1;
    assert(ota_policy_block(&p,1024,2048)==NULL);
    p.writer_verified=0;
    assert(!strcmp(ota_policy_block(&p,1024,2048),"writer_not_verified"));
    p.writer_verified=1; p.rootfs_capacity=1024;
    assert(!strcmp(ota_policy_block(&p,1024,2048),"image_exceeds_partition"));
    p=base; p.boot_slot=1;
    assert(!strcmp(ota_policy_block(&p,1024,2048),"slot_mismatch"));
    p=base; p.wipe_data=1;
    assert(!strcmp(ota_policy_block(&p,1024,2048),"shared_data_confirmation_required"));
    p.wipe_confirmed=1; p.reset_verified=0;
    assert(!strcmp(ota_policy_block(&p,1024,2048),"reset_not_verified"));
    p=base; p.mem_available=4096;
    assert(!strcmp(ota_policy_block(&p,1024,2048),"insufficient_staging_memory"));
    p=base; p.bad_rootfs=-1;
    assert(!strcmp(ota_policy_block(&p,1024,2048),"unknown_mtd_health"));
    p=base; p.model="LX05A";
    assert(!strcmp(ota_policy_block(&p,1024,2048),"unsupported_model"));
    p=base; p.shared_data=0;
    assert(!strcmp(ota_policy_block(&p,1024,2048),"unknown_data_layout"));
    p=base; p.ecc_rootfs=1;
    assert(!strcmp(ota_policy_block(&p,1024,2048),"inactive_slot_ecc_errors"));
    p=base; p.rootfs_capacity=1024;
    assert(!strcmp(ota_policy_block(&p,1024,2048),"image_exceeds_partition"));
    p=base; p.package_bytes++;
    assert(!strcmp(ota_policy_block(&p,1024,2048),"package_size_mismatch"));
    p=base; p.writer_verified=0;
    assert(!strcmp(ota_policy_block(&p,1024,2048),"writer_not_verified"));
    p=base; p.rollback_verified=0;
    assert(!strcmp(ota_policy_block(&p,1024,2048),"rollback_not_verified"));
    p=base; p.safety_known=0;
    const char *reason=ota_policy_block(&p,1024,2048);
    assert(reason && !strcmp(reason,"unknown_safety_state"));
    p=base; p.safe_mode=1;
    reason=ota_policy_block(&p,1024,2048);
    assert(reason && !strcmp(reason,"device_in_safe_mode"));
    p=base; p.health_window_complete=0;
    reason=ota_policy_block(&p,1024,2048);
    assert(reason && !strcmp(reason,"health_window_incomplete"));
    p=base; p.new_critical_errors=1;
    reason=ota_policy_block(&p,1024,2048);
    assert(reason && !strcmp(reason,"recent_critical_errors"));
    p.new_critical_errors=-1;
    reason=ota_policy_block(&p,1024,2048);
    assert(reason && !strcmp(reason,"recent_critical_errors"));
    /* Unknown/sentinel qualification values must never grant permission. */
    p=base; p.writer_verified=-1;
    reason=ota_policy_block(&p,1024,2048);
    assert(reason && !strcmp(reason,"writer_not_verified"));
    p=base; p.rollback_verified=2;
    reason=ota_policy_block(&p,1024,2048);
    assert(reason && !strcmp(reason,"rollback_not_verified"));
    p=base; p.wipe_data=1; p.wipe_confirmed=1; p.reset_verified=-1;
    reason=ota_policy_block(&p,1024,2048);
    assert(reason && !strcmp(reason,"reset_not_verified"));
    p=base; p.geometry_known=-1;
    reason=ota_policy_block(&p,1024,2048);
    assert(reason && !strcmp(reason,"unknown_mtd_health"));
    p=base; p.wipe_data=-1;
    reason=ota_policy_block(&p,1024,2048);
    assert(reason && !strcmp(reason,"invalid_data_choice"));
    p=base; p.wipe_data=1; p.wipe_confirmed=2;
    reason=ota_policy_block(&p,1024,2048);
    assert(reason && !strcmp(reason,"invalid_data_choice"));
    /* Mount failure in either trial or rollback boot must not format shared DATA. */
    for (int unknown=-1; unknown<=2; ++unknown) {
        if (unknown==1) continue;
        p=base; p.preserve_data_verified=unknown;
        reason=ota_policy_block(&p,1024,2048);
        assert(reason && !strcmp(reason,"data_preservation_not_verified"));
    }
    p=base; p.preserve_data_verified=0; p.wipe_data=1; p.wipe_confirmed=1;
    assert(ota_policy_block(&p,1024,2048)==NULL); /* separate qualified reset path */
    p.reset_verified=0;
    reason=ota_policy_block(&p,1024,2048);
    assert(reason && !strcmp(reason,"reset_not_verified"));
    puts("OTA policy fixtures passed (no hardware operations)");
    return 0;
}
