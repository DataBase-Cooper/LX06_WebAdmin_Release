"""WT1 files the next firmware image and hot overlay install.

Frozen rc25.12 (`build_rc2512_image.py`) keeps its five-file allowlist.
`scripts/online_upgrade_package.py` is unchanged: it still packs whatever
rootfs it is given. This map is the file list for the wake-channel candidate.
"""
from __future__ import annotations

# Install path inside the rootfs -> path relative to kws/lx06-installer.
FIRMWARE_FILES = {
    "usr/lib/lx06/xiaoai/lx06-listen-window": "hooks/xiaoai/build/lx06-listen-window",
    "usr/lib/lx06/xiaoai/official-router": "hooks/xiaoai/build/official-router",
    "usr/lib/lx06/xiaoai/processed-mic-tap.so": "hooks/xiaoai/build/processed-mic-tap.so",
    "usr/sbin/lx06webd": "hooks/webd/build/lx06webd",
    "usr/lib/lx06/web/index.html": "hooks/webd/index.html",
}
