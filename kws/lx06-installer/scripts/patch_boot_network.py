"""Keep DNS service restarts outside the Wi-Fi startup deadline.

The S10 boot hook keeps a 75-second diagnostic, but the whole command is
backgrounded. A foreground sleep here stalls every later startup service.
"""
import argparse
from pathlib import Path


BOOT_DELAY_OLD = b"( sleep 75; sh /usr/lib/lx06/ssh-diag.sh boot >/dev/null 2>&1 & )"
BOOT_DELAY_BACKGROUND = b"( sleep 75; exec sh /usr/lib/lx06/ssh-diag.sh boot ) </dev/null >/dev/null 2>&1 &"
DNS_RESTART = b"        /etc/init.d/dnsmasq  restart 1>/dev/null 2>&1\n"
BOUND_READY = b'        miio_wireless_connected_event "bound"\n'
BOUND_MARKER = b"        # Report the configured lease before restarting DNS.\n"
CHECK_ANCHOR = b"miio_internet_check()\n{\n    local from=$1\n"
DNS_WAIT = (
    b"    # lx06-dns-wait: do not probe until DHCP has a default route and a nameserver.\n"
    b"    local dns_wait=0\n"
    b"    while [ \"$dns_wait\" -lt 25 ]; do\n"
    b"        if grep -q '^nameserver' /tmp/resolv.conf.auto 2>/dev/null || grep -q '^nameserver' /tmp/resolv.conf 2>/dev/null; then\n"
    b"            route -n 2>/dev/null | grep -q '^0.0.0.0' && break\n"
    b"        fi\n"
    b"        dns_wait=$((dns_wait + 1))\n"
    b"        sleep 1\n"
    b"    done\n"
)
PREDEF_OLD = b'[ x"$country" == x"CN" ] && {'
PREDEF_NEW = b"[ x\"$country\" == x\"CN\" ] && route -n 2>/dev/null | grep -q '^0.0.0.0' && {"
PREDEF_MARK = b"try use predef DNS"


def patch_boot(path: Path) -> None:
    data = path.read_bytes()
    hook = b"    " + BOOT_DELAY_BACKGROUND + b"\n"
    blocking = b"    " + BOOT_DELAY_OLD + b"\n"
    if blocking in data:
        raise ValueError("blocking S10 boot diagnostic")
    if data.count(hook) != 1:
        raise ValueError("S10 boot diagnostic hook missing or duplicated")


def patch_dhcp(path: Path) -> None:
    data = path.read_bytes()
    start = data.index(b"\n    bound)\n")
    end = data.index(b"\n    ;;", start)
    block = data[start:end]
    if block.count(DNS_RESTART) != 1 or block.count(BOUND_READY) != 1:
        raise ValueError("unexpected DHCP bound handler")
    if BOUND_READY + BOUND_MARKER + DNS_RESTART in block:
        return
    if block.index(DNS_RESTART) >= block.index(BOUND_READY):
        raise ValueError("unexpected DHCP DNS/notification order")
    block = block.replace(DNS_RESTART, b"", 1)
    block = block.replace(BOUND_READY, BOUND_READY + BOUND_MARKER + DNS_RESTART, 1)
    path.write_bytes(data[:start] + block + data[end:])


def patch_wireless(path: Path) -> None:
    data = path.read_bytes()
    if b"lx06-dns-wait" not in data:
        if data.count(CHECK_ANCHOR) != 1:
            raise ValueError("miio_internet_check anchor missing")
        data = data.replace(CHECK_ANCHOR, CHECK_ANCHOR + DNS_WAIT, 1)
    mark = data.find(PREDEF_MARK)
    if mark < 0:
        raise ValueError("predef DNS switch missing")
    window_end = mark + 500
    window = data[mark:window_end]
    if b"route -n" not in window:
        if window.count(PREDEF_OLD) != 1:
            raise ValueError("predef DNS country check missing")
        window = window.replace(PREDEF_OLD, PREDEF_NEW, 1)
        data = data[:mark] + window + data[window_end:]
    path.write_bytes(data)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", type=Path)
    root = parser.parse_args().root
    patch_boot(root / "etc/init.d/boot")
    patch_dhcp(root / "bin/simple_dhcp.sh")
    patch_wireless(root / "etc/init.d/wireless")


if __name__ == "__main__":
    main()
