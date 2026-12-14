# TrimUI Stock / NextUI boot selector

This selector targets the `tg5040` platform, shared by the original TrimUI
Brick and TrimUI Smart Pro. It runs from the startup dispatcher after the SD
card mount wait and before either the saved Stock startup script or the NextUI
updater is started. Other TrimUI models continue to use their prior non-selector
startup path.

## Build

Use the repository's documented Docker toolchain from the repository root to
build only the selector:

```sh
make boot-selector
```

The cross-compiled binary is `workspace/tg5040/bootselector/build/boot-selector`.
To stage a standalone copy-to-SD folder, run `make selector-package`. It writes
the `.tmp_update` files to `build/stock-nextui-selector/SDCARD/`.
The normal `make tg5040` release flow also compiles it and includes it in
`build/BASE/trimui/app/.tmp_update/boot-selector` and in the startup payload.

## Desktop tests

Run the shell-level dispatcher and installer tests on Linux/macOS:

```sh
sh tests/boot-selector/test-runtrimui.sh
```

These tests use fake selector, updater, and Stock processes. They cover explicit
Stock/NextUI choices, NextUI missing, selector missing/error/timeout, updater
failure, preserving an existing Stock backup, and restoring Stock. They do not
emulate SDL rendering, device input, or TrimUI firmware.

## SD installation and recovery

For a new NextUI installation, install from the normal `build/BASE` package.
The existing TrimUI `MainUI` installation step copies the selector and helper
scripts to `.tmp_update`, saves the original startup script only when no saved
copy exists, and installs the new dispatcher.

For an already installed card, copy the contents of
`build/stock-nextui-selector/SDCARD/` to the SD root, merging `.tmp_update`
and `Tools` without removing existing contents. This includes:

- `.tmp_update/boot-selector`
- `.tmp_update/runtrimui.sh`
- `.tmp_update/install-selector.sh`
- `.tmp_update/install-dispatcher.sh`
- `.tmp_update/uninstall-selector.sh`
- `Tools/tg5040/Stock Selector Install.pak`
- `Tools/tg5040/Stock Selector Uninstall.pak`

In NextUI, open Tools and launch **Stock Selector Install**. This runs the
installer as root and saves its log to
`/mnt/SDCARD/.tmp_update/selector-install.log`. Then power-cycle to enter the
selector; changing the choice itself does not reboot. Alternatively, run as
root on the console:

```sh
sh /mnt/SDCARD/.tmp_update/install-selector.sh
```

Then power-cycle to enter the selector. The choice itself does not reboot.
Stock is the five-second default; use left/right and A to choose, or B for
Stock. If NextUI is absent, its option is visibly disabled.

To uninstall, launch **Stock Selector Uninstall** from Tools. It restores the
preserved startup script, removes only the selector binary, and leaves its log
at `/mnt/SDCARD/.tmp_update/selector-uninstall.log`. Then power-cycle. The
same operation can be run directly as root:

```sh
sh /mnt/SDCARD/.tmp_update/uninstall-selector.sh
```

The uninstaller leaves `.tmp_update/updater` and
`/usr/trimui/bin/runtrimui-original.sh` untouched. If startup selection fails,
the dispatcher falls back to Stock. If needed, use the uninstaller from the
NextUI Tools menu or run its command from a root console.

No bootloader, firmware partition, or flashing process is modified. Physical
TrimUI hardware was not available for verification.
