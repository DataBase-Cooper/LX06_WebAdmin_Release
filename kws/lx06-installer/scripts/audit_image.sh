#!/bin/bash
# Audit the NEW image: boot chain completeness + no user-code bypass + vendor services intact.
set -u
rm -rf /tmp/lx06-audit
mkdir -p /tmp/lx06-audit/root
unsquashfs -f -d "${AUDIT_DIR:-/tmp/lx06-audit}/root" "${AUDIT_IMG:-/tmp/lx06-newimg/root.squashfs}" >/dev/null 2>&1
R="${AUDIT_DIR:-/tmp/lx06-audit}/root"
echo "=== rc.d (sorted) ==="
ls "$R/etc/rc.d/" | sort
echo "=== init.d (sorted) ==="
ls "$R/etc/init.d/" | sort
echo "=== cron presence ==="
ls "$R/etc/crontab" 2>/dev/null && echo "--- crontab content ---" && cat "$R/etc/crontab"
ls "$R/etc/cron.d/" 2>/dev/null
echo "=== /data refs in init.d (which files) ==="
grep -ln '/data' "$R"/etc/init.d/* 2>/dev/null || echo NONE
echo "=== /data refs in rc.d ==="
grep -rn '/data' "$R/etc/rc.d/" 2>/dev/null || echo NONE
echo "=== boot tail (hook) ==="
tail -12 "$R/etc/init.d/boot"
echo "=== rc.local ==="
cat "$R/etc/rc.local" 2>/dev/null || echo NO_RC_LOCAL
echo "=== /lx06-init.d baked dir ==="
ls "$R/lx06-init.d/" 2>/dev/null || echo NONE
echo "=== our 4 services + binaries ==="
ls -la "$R/usr/bin/lx06-keeper" "$R/etc/init.d/lx06-keeper" "$R/etc/init.d/lx06-user" "$R/etc/init.d/lx06-watchdog" "$R/usr/lib/lx06/lx06-watchdog.sh" "$R/etc/init.d/xiaoai-recovery" "$R/usr/lib/lx06/xiaoai-recovery.sh" "$R/etc/rc.d/S71xiaoai-recovery" 2>&1
echo "=== vendor alarm/timer related (stock) ==="
find "$R" -maxdepth 3 \( -iname '*alarm*' -o -iname '*timer*' -o -iname '*clock*' \) 2>/dev/null | head -20
echo "AUDIT_DONE"
