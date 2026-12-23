#!/usr/bin/env python3
"""Check that a sysupgrade image fits the device and will keep its settings."""

import os
import struct
import sys

FIRMWARE_SIZE = 0x5E0000  # "firmware" partition
ERASE_SIZE = 0x1000
MIN_SETTINGS = 128 * 1024
# os-image size recorded in the partition table of a TL-WPA8630P(EU) v2.0.
# Whether U-Boot enforces it is unknown, so exceeding it is only a warning.
RECORDED_KERNEL_SIZE = 0x20965F
JFFS2_EOF = b"\xde\xad\xc0\xde"
BOARD = b'"tplink,tl-wpa8630p-v2.0-eu"'


def check(image: bytes) -> tuple[int, int]:
    """Return (kernel size, settings space), or raise ValueError."""
    if image[:4] != b"\x01\x00\x00\x00":
        raise ValueError("no TP-Link v1 header")
    # kernel offset, kernel length, rootfs offset
    _, _, rootfs = struct.unpack_from(">III", image, 0x80)
    if image[rootfs : rootfs + 4] != b"hsqs":
        raise ValueError(f"no squashfs at {rootfs:#x}")
    (used,) = struct.unpack_from("<Q", image, rootfs + 40)

    # Where the kernel will put rootfs_data...
    data = -(-(rootfs + used) // ERASE_SIZE) * ERASE_SIZE
    # ...and where sysupgrade will write the saved settings.
    marker = next(
        (o for o in range(0, len(image), ERASE_SIZE) if image[o : o + 4] == JFFS2_EOF),
        None,
    )
    if marker != data:
        found = "missing" if marker is None else f"at {marker:#x}"
        raise ValueError(f"settings marker {found}, rootfs_data starts at {data:#x}")

    if len(image) > FIRMWARE_SIZE or FIRMWARE_SIZE - data < MIN_SETTINGS:
        raise ValueError(f"only {FIRMWARE_SIZE - data} bytes left for settings")
    if BOARD not in image[data:]:
        raise ValueError("metadata does not list the device")
    return rootfs, FIRMWARE_SIZE - data


def main() -> int:
    with open(sys.argv[1], "rb") as f:
        image = f.read()
    try:
        kernel, settings = check(image)
    except ValueError as e:
        print(f"::error::{e}", file=sys.stderr)
        return 1

    fits = kernel <= RECORDED_KERNEL_SIZE
    print(f"OK: image {len(image)}, kernel {kernel}, settings space {settings} bytes")
    if not fits:
        print(f"::warning::kernel exceeds the recorded size {RECORDED_KERNEL_SIZE}")
    if output := os.environ.get("GITHUB_OUTPUT"):
        with open(output, "a", encoding="utf-8") as f:
            f.write(f"kernel_fits={str(fits).lower()}\n")
    return 0


if __name__ == "__main__":
    sys.exit(main())
