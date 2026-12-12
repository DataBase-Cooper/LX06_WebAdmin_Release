set -eu
export PATH=/usr/sbin:/usr/bin:/sbin:/bin LC_ALL=C
umask 077
web=/usr/sbin/lx06webd
service=/etc/init.d/lx06webd
stage=/tmp/lx06-rc54-pc-bridge
file=$stage/lx06webd
orig=f1ca83cffdc8a7bb32360156f782f39235fb443456a0dc660c518e3af8b83419
patch=c02685fb6d6346c4929eeb2d1887105d86fdb1547fa26953453c3b70b767bfaa
fail() { echo "ERROR $*" >&2; exit 1; }
digest() { sha256sum "$1" | awk '{print $1}'; }
serving() {
    inode=$(awk '$2 ~ /:0058$/ && $4=="0A" {print $10; exit}' /proc/net/tcp)
    [ -n "$inode" ] || return 1
    for p in $(pidof lx06webd); do
        [ "$(digest "/proc/$p/exe")" = "$patch" ] || continue
        for fd in /proc/"$p"/fd/*; do
            [ "$(readlink "$fd" 2>/dev/null)" = "socket:[$inode]" ] && return 0
        done
    done
    return 1
}
[ "$(id -u)" = 0 ] || fail 'administrator SSH required'
[ "$(cat /lx06-firmware-version)" = V20261201.1-rc54 ] || fail 'source version mismatch'
[ "$(fw_env -g boot_part)" = boot0 ] || fail 'configured boot slot mismatch'
awk '$1=="/dev/mtdblock4" && $2=="/" && $3=="squashfs"{n++} END{exit(n!=1)}' /proc/mounts || fail 'running root mismatch'
board=$(fw_env -g board_id) || fail 'board_id unavailable'
layout=$(awk '$4 ~ /^"(boot[01]|system[01])"$/{print $1,$2,$3,$4}' /proc/mtd)
layout6='mtd2: 00600000 00020000 "boot0"
mtd3: 00600000 00020000 "boot1"
mtd4: 02840000 00020000 "system0"
mtd5: 02800000 00020000 "system1"'
layout625='mtd2: 00600000 00020000 "boot0"
mtd3: 00640000 00020000 "boot1"
mtd4: 02840000 00020000 "system0"
mtd5: 02800000 00020000 "system1"'
case "$board" in
    1)
        [ "$layout" = "$layout6" ] || fail "board_id=1 partition layout mismatch: $layout"
        dt=$(tr '\000' '\n' </proc/device-tree/amlogic-dt-id) || fail 'device tree unavailable'
        [ "$dt" = xiaomi_lx06_v01 ] || fail "device tree mismatch: $dt"
        data_layout=$(awk '$4=="\"data\""{print $1,$2,$3,$4}' /proc/mtd)
        [ "$data_layout" = 'mtd6: 013c0000 00020000 "data"' ] || fail "DATA layout mismatch: $data_layout"
        echo 'board_id=1 boot_policy=preserve-active'
        ;;
    3|5|6|10)
        [ "$layout" = "$layout6" ] || [ "$layout" = "$layout625" ] || fail "partition layout mismatch: $layout"
        echo "board_id=$board boot_policy=packaged"
        ;;
    *) fail "device model unsupported: board_id=$board";;
esac
[ ! -e /data/.lx06-deepwipe ] || fail 'pending DATA wipe'
[ ! -L /tmp/lx06-ota.lock ] || fail 'invalid OTA lock'
exec 9>>/tmp/lx06-ota.lock
flock -n 9 || fail 'upgrade already active'
current=$(digest "$web")
if [ "$current" = "$patch" ] && serving; then cat >/dev/null; echo 'BRIDGE_READY'; exit 0; fi
[ "$current" = "$orig" ] || fail "unrecognized Web88 hash $current"
step=mkdir
mkdir "$stage" || fail 'temporary bridge directory already exists'
mounted=0
rollback() {
    rc=$?
    trap - EXIT HUP INT TERM
    echo "ERROR bridge stage=$step exit=$rc" >&2
    if [ "$mounted" = 1 ]; then
        umount "$web" || { echo 'ERROR could not remove temporary mount' >&2; exit 1; }
        "$service" restart 9>&- || echo 'ERROR original Web88 restart failed' >&2
    fi
    rm -f "$file"
    rmdir "$stage"
    exit 1
}
trap rollback EXIT
trap 'exit 1' HUP INT TERM
step=transfer
echo "Web88 transfer: limit=$(ulimit -f) tmp_available_KiB=$(df -k /tmp | awk 'END{print $4}')"
cat >"$file"
step=checksum
[ "$(digest "$file")" = "$patch" ] || fail 'transferred Web88 checksum mismatch'
chmod 700 "$file"
step=mount
mount -o bind "$file" "$web"
mounted=1
step=restart
"$service" restart 9>&-
step=listener
n=0
while [ "$n" -lt 25 ]; do
    if serving; then
        trap - EXIT HUP INT TERM
        echo BRIDGE_READY
        exit 0
    fi
    sleep 1
    n=$((n+1))
done
fail "Web88 listening process did not match; pids=$(pidof lx06webd || :)"
