"""Build the LX06 LED status leak fix from a verified stock executable."""

import argparse
from hashlib import sha256
from pathlib import Path
from struct import pack


STOCK_SHA256 = "8dcd6c107f00b11c87212c200080489509c1825e4c4efa73d9b87876796dfc80"
TEXT_BASE = 0x10000
STATUS_ALLOCATIONS = 0x147E0


def branch(at: int, target: int, opcode: int) -> int:
    return opcode | (((target - (at + 8)) // 4) & 0xFFFFFF)


def patch(stock: bytes) -> bytes:
    if sha256(stock).hexdigest() != STOCK_SHA256:
        raise ValueError("unsupported LX06 stock ledserver executable")

    # The empty-list return already returns NULL, which the RPC handler
    # serializes as an empty string. Check the list before creating the JSON
    # object and array. The nonempty path still builds and releases its JSON.
    replacement = pack(
        "<7I",
        0xE59F310C,  # ldr r3, [pc, #0x10c]  (effect list pointer address)
        0xE5934000,  # ldr r4, [r3]
        0xE3540000,  # cmp r4, #0
        branch(0x147EC, 0x148E8, 0x0A000000),  # beq return
        branch(0x147F0, 0x11468, 0xEB000000),  # bl json_object_new_object
        0xE1A06000,  # mov r6, r0
        branch(0x147F8, 0x11378, 0xEB000000),  # bl json_object_new_array
    )
    offset = STATUS_ALLOCATIONS - TEXT_BASE
    return stock[:offset] + replacement + stock[offset + len(replacement):]


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("stock", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    data = patch(args.stock.read_bytes())
    with args.output.open("xb") as output:
        output.write(data)
    args.output.chmod(0o755)
    print(sha256(data).hexdigest())


if __name__ == "__main__":
    main()
