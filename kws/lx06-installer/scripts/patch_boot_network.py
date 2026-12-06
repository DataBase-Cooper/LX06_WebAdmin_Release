
"""Keep diagnostics and DNS service restarts outside the Wi-Fi startup deadline."""
import argparse
from pathlib import Path


BOOT_DELAY_OLD = b"( sleep 75; sh /usr/lib/lx06/ssh-diag.sh boot >/dev/null 2>&1 & )"
BOOT_DELAY_BACKGROUND = b"( sleep 75; exec sh /usr/lib/lx06/ssh-diag.sh boot ) </dev/null >/dev/null 2>&1 &"
DNS_RESTART = b"        /etc/init.d/dnsmasq  restart 1>/dev/null 2>&1\n"
BOUND_READY = b'        miio_wireless_connected_event "bound"\n'
BOUND_MARKER = b"        # Report the configured lease before restarting DNS.\n"


def patch_boot(path: Path) -> None:
    data = path.read_bytes()
    for hook in (BOOT_DELAY_OLD, BOOT_DELAY_BACKGROUND):
        line = b"    " + hook + b"\n"
        if data.count(line) > 1:
            raise ValueError("unexpected duplicate boot diagnostics hook")
        data = data.replace(line, b"", 1)
    if b"ssh-diag.sh boot" in data:
        raise ValueError("unexpected boot diagnostics invocation")
    if data != path.read_bytes():
        path.write_bytes(data)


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


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", type=Path)
    root = parser.parse_args().root
    patch_boot(root / "etc/init.d/boot")
    patch_dhcp(root / "bin/simple_dhcp.sh")


if __name__ == "__main__":
    main()
