/* Synthetic offline observations only: NOT real device qualification. */
#include <assert.h>
#include <stdio.h>
#include <string.h>
#include "../hooks/upgrade/ota-transaction.h"

static ota_tx_evidence fixture;
static int observations, observation_failure, stale_event;
static int observe(void *ctx, ota_tx_event event, const ota_tx_binding *binding,
                   ota_tx_evidence *out) {
    (void)ctx; (void)event; (void)binding;
    ++observations;
    *out = fixture;
    out->event=stale_event?(ota_tx_event)(event+1):event;
    return observation_failure;
}
static ota_tx_binding binding(void) {
    ota_tx_binding b = { .transaction_id=17, .lock_epoch=23,
        .source_slot=0, .target_slot=1, .source_boot_id=31,
        .kernel_bytes=1024, .rootfs_bytes=2048 };
    memset(b.package_digest, 0x5a, sizeof(b.package_digest));
    strcpy(b.target_version, "synthetic-test-only");
    memset(b.mapping_digest, 0x6b, sizeof(b.mapping_digest));
    return b;
}
static void reset_fixture(ota_tx_binding b) {
    memset(&fixture, 0, sizeof(fixture));
    fixture.binding=b;
    fixture.policy=(ota_policy){ .model="LX06", .root_slot=b.source_slot,
        .boot_slot=b.source_slot, .shared_data=1, .safety_known=1,
        .health_window_complete=1, .geometry_known=1,
        .kernel_capacity=6291456, .rootfs_capacity=41943040,
        .package_bytes=4096+1024+2048, .tmp_free=64u*1024*1024,
        .mem_available=64u*1024*1024,
        .writer_verified=1, .rollback_verified=1, .reset_verified=1,
        .preserve_data_verified=1 };
    fixture.lock_held=1;
    fixture.package_authenticated=1;
    fixture.package_compatible=1;
    fixture.images_verified=1;
    fixture.environment_write_ok=1;
    fixture.environment_read_ok=1;
    fixture.environment_read_slot=b.source_slot;
    fixture.observed_boot_id=b.source_boot_id;
    fixture.running_slot=b.source_slot;
    strcpy(fixture.running_version, "synthetic-old");
    fixture.services_verified=OTA_TX_SERVICES_REQUIRED;
    observations=0;
    observation_failure=0;
    stale_event=0;
}
static void step(ota_transaction *t, ota_tx_event e, ota_tx_state expected) {
    ota_tx_state actual=ota_tx_step(t,e);
    if (actual!=expected) fprintf(stderr,"event=%d expected=%d actual=%d reason=%s\n",
        (int)e,(int)expected,(int)actual,t->reason?t->reason:"none");
    assert(actual==expected);
    assert(t->state==expected);
    /* Model an external operation only AFTER intent was accepted. No I/O. */
    if (expected==OTA_TX_ENV_PENDING)
        fixture.environment_read_slot=t->binding.target_slot;
}
static void happy_path(int source) {
    ota_tx_binding b=binding();
    ota_transaction t;
    b.source_slot=source; b.target_slot=1-source;
    reset_fixture(b);
    fixture.policy.bad_rootfs=1; /* known bad block is not a blanket ban */
    ota_tx_init(&t,&b,observe,NULL);
    step(&t,OTA_TX_PREFLIGHT,OTA_TX_LOCKED);
    step(&t,OTA_TX_IMAGES,OTA_TX_IMAGES_VERIFIED);
    step(&t,OTA_TX_ENV_BEGIN,OTA_TX_ENV_PENDING);
    step(&t,OTA_TX_ENV_RESULT,OTA_TX_REBOOT_PENDING);
    assert(t.running_slot==b.source_slot); /* pending != booted */
    fixture.running_slot=b.target_slot;
    fixture.policy.root_slot=b.target_slot;
    fixture.policy.boot_slot=b.target_slot;
    fixture.observed_boot_id=47;
    strcpy(fixture.running_version,b.target_version);
    step(&t,OTA_TX_BOOT_HEALTH,OTA_TX_COMMITTED);
    assert(t.running_slot==b.target_slot);
    assert(observations==5);
    step(&t,OTA_TX_PREFLIGHT,OTA_TX_COMMITTED);
    assert(observations==5);
}
static void binding_mismatch(void) {
    int i, phase;
    for (phase=0;phase<5;++phase) for (i=0;i<10;++i) {
        ota_tx_binding b=binding();
        ota_transaction t;
        int prior;
        reset_fixture(b);
        ota_tx_init(&t,&b,observe,NULL);
        for (prior=0;prior<phase;++prior)
            step(&t,(ota_tx_event)prior,(ota_tx_state)(prior+1));
        switch(i) {
        case 0: fixture.binding.transaction_id++; break;
        case 1: fixture.binding.lock_epoch++; break;
        case 2: fixture.binding.source_boot_id++; break;
        case 3: fixture.binding.source_slot=1; break;
        case 4: fixture.binding.target_slot=0; break;
        case 5: fixture.binding.kernel_bytes++; break;
        case 6: fixture.binding.rootfs_bytes++; break;
        case 7: fixture.binding.package_digest[0]^=1; break;
        case 8: fixture.binding.mapping_digest[31]^=1; break;
        case 9: fixture.binding.target_version[0]='X'; break;
        }
        step(&t,(ota_tx_event)phase,phase>=3?OTA_TX_RECOVERY_REQUIRED:OTA_TX_REJECTED);
        assert(!strcmp(t.reason,"binding_mismatch"));
        assert(t.running_slot==(phase==0?-1:b.source_slot));
    }
}
static void fresh_preconditions(void) {
    int phase, bad;
    for (phase=0;phase<3;++phase) for (bad=0;bad<22;++bad) {
        ota_tx_binding b=binding();
        ota_transaction t;
        reset_fixture(b);
        ota_tx_init(&t,&b,observe,NULL);
        if (phase>0) step(&t,OTA_TX_PREFLIGHT,OTA_TX_LOCKED);
        if (phase>1) step(&t,OTA_TX_IMAGES,OTA_TX_IMAGES_VERIFIED);
        switch (bad) {
        case 0: fixture.lock_held=0; break;
        case 1: fixture.package_authenticated=0; break;
        case 2: fixture.package_authenticated=-1; break;
        case 3: fixture.package_compatible=0; break;
        case 4: fixture.running_slot=1; break;
        case 5: fixture.observed_boot_id++; break;
        case 6: fixture.policy.root_slot=1; fixture.policy.boot_slot=1; break;
        case 7: fixture.policy.writer_verified=0; break;
        case 8: fixture.policy.rollback_verified=0; break;
        case 9: fixture.policy.preserve_data_verified=0; break;
        case 10: fixture.policy.safety_known=0; break;
        case 11: fixture.policy.safe_mode=1; break;
        case 12: fixture.policy.health_window_complete=0; break;
        case 13: fixture.policy.new_critical_errors=1; break;
        case 14: fixture.policy.ecc_rootfs=1; break;
        case 15: fixture.policy.rootfs_capacity=100; break;
        case 16: fixture.policy.wipe_data=1; fixture.policy.wipe_confirmed=1; break;
        case 17: fixture.lock_held=-1; break;
        case 18: fixture.package_compatible=2; break;
        case 19: fixture.environment_read_slot=b.target_slot; break;
        case 20: fixture.environment_read_ok=0; break;
        case 21: fixture.environment_read_slot=-1; break;
        }
        step(&t,(ota_tx_event)phase,OTA_TX_REJECTED);
        assert(t.reason!=NULL);
    }
}
static void failed_image_readback(void) {
    int bad, phase;
    for (phase=1;phase<4;++phase) for (bad=0;bad<3;++bad) {
        ota_tx_binding b=binding(); ota_transaction t;
        int i;
        reset_fixture(b); ota_tx_init(&t,&b,observe,NULL);
        for (i=0;i<phase;++i) step(&t,(ota_tx_event)i,(ota_tx_state)(i+1));
        fixture.images_verified=bad==0?0:(bad==1?-1:2);
        step(&t,(ota_tx_event)phase,phase>=3?OTA_TX_RECOVERY_REQUIRED:OTA_TX_REJECTED);
        assert(!strcmp(t.reason,"images_not_verified"));
    }
}
static void ordered_events(void) {
    int phase, wrong;
    for (phase=0;phase<5;++phase) for (wrong=-1;wrong<=5;++wrong) {
        ota_tx_binding b=binding(); ota_transaction t; int i, before;
        if (wrong==phase) continue;
        reset_fixture(b); ota_tx_init(&t,&b,observe,NULL);
        for (i=0;i<phase;++i) step(&t,(ota_tx_event)i,(ota_tx_state)(i+1));
        before=observations;
        step(&t,(ota_tx_event)wrong,phase>=3?OTA_TX_RECOVERY_REQUIRED:OTA_TX_REJECTED);
        assert(observations==before);
        assert(!strcmp(t.reason,"invalid_transition"));
        step(&t,OTA_TX_PREFLIGHT,t.state); /* failure is latched */
        step(&t,OTA_TX_ENV_RESULT,t.state);
        assert(observations==before);
    }
}
static void environment_failures(void) {
    int bad;
    for (bad=0;bad<13;++bad) {
        ota_tx_binding b=binding(); ota_transaction t; int before;
        reset_fixture(b); ota_tx_init(&t,&b,observe,NULL);
        step(&t,OTA_TX_PREFLIGHT,OTA_TX_LOCKED);
        step(&t,OTA_TX_IMAGES,OTA_TX_IMAGES_VERIFIED);
        step(&t,OTA_TX_ENV_BEGIN,OTA_TX_ENV_PENDING);
        switch(bad) {
        case 0: fixture.environment_write_ok=0; break;
        case 1: fixture.environment_write_ok=-1; break;
        case 2: fixture.environment_write_ok=2; break;
        case 3: fixture.environment_read_slot=b.source_slot; break;
        case 4: fixture.environment_read_slot=-1; break;
        case 5: fixture.binding.transaction_id++; break;
        case 6: fixture.lock_held=0; break;
        case 7: fixture.policy.safe_mode=1; break;
        case 8: observation_failure=-1; break;
        case 9: fixture.observed_boot_id++; break;
        case 10: fixture.environment_read_ok=0; break;
        case 11: fixture.environment_read_ok=-1; break;
        case 12: fixture.environment_read_ok=2; break;
        }
        step(&t,OTA_TX_ENV_RESULT,OTA_TX_RECOVERY_REQUIRED);
        assert(t.reason!=NULL);
        assert(t.running_slot==b.source_slot);
        before=observations;
        step(&t,OTA_TX_ENV_RESULT,OTA_TX_RECOVERY_REQUIRED);
        step(&t,OTA_TX_BOOT_HEALTH,OTA_TX_RECOVERY_REQUIRED);
        assert(before==observations);
    }
}
static void boot_health_evidence(void) {
    int bad;
    for (bad=0;bad<18;++bad) {
        ota_tx_binding b=binding(); ota_transaction t; int i;
        reset_fixture(b); ota_tx_init(&t,&b,observe,NULL);
        for (i=0;i<4;++i) step(&t,(ota_tx_event)i,(ota_tx_state)(i+1));
        fixture.running_slot=b.target_slot;
        fixture.policy.root_slot=b.target_slot;
        fixture.policy.boot_slot=b.target_slot;
        fixture.observed_boot_id=47;
        strcpy(fixture.running_version,b.target_version);
        switch(bad) {
        case 0: fixture.running_slot=b.source_slot; break;
        case 1: fixture.policy.root_slot=b.source_slot; break;
        case 2: fixture.observed_boot_id=b.source_boot_id; break;
        case 3: fixture.observed_boot_id=0; break;
        case 4: fixture.running_version[0]='X'; break;
        case 5: memset(fixture.running_version,'X',sizeof(fixture.running_version)); break;
        case 6: fixture.services_verified=0; break;
        case 7: fixture.services_verified=3; break;
        case 8: fixture.services_verified=15; break;
        case 9: fixture.policy.new_critical_errors=1; break;
        case 10: fixture.policy.health_window_complete=0; break;
        case 11: fixture.binding.target_slot=b.source_slot; break;
        case 12: fixture.policy.preserve_data_verified=0; break;
        case 13: fixture.environment_read_slot=b.source_slot; break;
        case 14: fixture.environment_read_ok=0; break;
        case 15: fixture.images_verified=0; break;
        case 16: fixture.images_verified=-1; break;
        case 17: fixture.images_verified=2; break;
        }
        step(&t,OTA_TX_BOOT_HEALTH,OTA_TX_RECOVERY_REQUIRED);
        assert(t.running_slot==b.source_slot); /* no unverified runtime claim */
    }
}
static void invalid_bindings(void) {
    int bad;
    for (bad=0;bad<10;++bad) {
        ota_tx_binding b=binding(); ota_transaction t;
        switch(bad) {
        case 0: b.transaction_id=0; break;
        case 1: b.lock_epoch=0; break;
        case 2: b.source_boot_id=0; break;
        case 3: b.source_slot=-1; break;
        case 4: b.target_slot=2; break;
        case 5: b.target_slot=b.source_slot; break;
        case 6: b.target_version[0]=0; break;
        case 7: memset(b.target_version,'X',sizeof(b.target_version)); break;
        case 8: memset(b.package_digest,0,sizeof(b.package_digest)); break;
        case 9: memset(b.mapping_digest,0,sizeof(b.mapping_digest)); break;
        }
        reset_fixture(b); ota_tx_init(&t,&b,observe,NULL);
        assert(t.state==OTA_TX_REJECTED);
        step(&t,OTA_TX_PREFLIGHT,OTA_TX_REJECTED);
        assert(observations==0);
    }
    {
        ota_tx_binding b=binding(); ota_transaction t;
        ota_tx_init(&t,&b,NULL,NULL);
        step(&t,OTA_TX_PREFLIGHT,OTA_TX_REJECTED);
        ota_tx_init(&t,NULL,observe,NULL);
        step(&t,OTA_TX_PREFLIGHT,OTA_TX_REJECTED);
    }
}
static void stale_event_receipts(void) {
    int phase;
    for (phase=0;phase<5;++phase) {
        ota_tx_binding b=binding(); ota_transaction t; int i;
        reset_fixture(b); ota_tx_init(&t,&b,observe,NULL);
        for (i=0;i<phase;++i) step(&t,(ota_tx_event)i,(ota_tx_state)(i+1));
        stale_event=1;
        step(&t,(ota_tx_event)phase,phase>=3?OTA_TX_RECOVERY_REQUIRED:OTA_TX_REJECTED);
        assert(!strcmp(t.reason,"stale_event_evidence"));
    }
}
static void missing_adapter(void) {
    ota_transaction t={0};
    step(&t,OTA_TX_PREFLIGHT,OTA_TX_REJECTED);
    assert(!strcmp(t.reason,"missing_adapter"));
}
int main(void) {
    happy_path(0);
    happy_path(1);
    binding_mismatch();
    fresh_preconditions();
    failed_image_readback();
    ordered_events();
    environment_failures();
    boot_health_evidence();
    invalid_bindings();
    stale_event_receipts();
    missing_adapter();
    puts("OTA transaction offline fixtures passed; no hardware qualification");
    return 0;
}
