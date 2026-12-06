#!/bin/sh
# Read only the four LX06 OTA partitions. Linux reports the sizes in hex.
export LC_ALL=C
if [ ! -r /proc/mtd ]; then
    printf '%s\n' 'OTA slot check: cannot read /proc/mtd'
    exit 1
fi

awk '
$1 ~ /^mtd[0-9]+:$/ && $2 ~ /^[[:xdigit:]]+$/ && $3 ~ /^[[:xdigit:]]+$/ &&
    $4 ~ /^"(boot[01]|system[01])"$/ {
    if (seen[$4]++) duplicate = 1
    else print $1, $2, $3, $4
}
END {
    if (duplicate || !seen["\"boot0\""] || !seen["\"boot1\""] ||
        !seen["\"system0\""] || !seen["\"system1\""]) {
        print "OTA slot check: partition table incomplete or ambiguous"
        exit 1
    }
}
' /proc/mtd
