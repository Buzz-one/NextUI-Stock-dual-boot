#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname "$0")/../.." && pwd)
DISPATCHER=$ROOT/skeleton/BOOT/trimui/app/runtrimui.sh
INSTALLER=$ROOT/skeleton/BOOT/common/install-selector.sh
UNINSTALLER=$ROOT/skeleton/BOOT/common/uninstall-selector.sh
DISPATCHER_INSTALLER=$ROOT/skeleton/BOOT/common/install-dispatcher.sh
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT HUP INT TERM

SD="$TMP/sd"
BIN="$TMP/bin"
LOG="$TMP/launch.log"
mkdir -p "$SD/.tmp_update" "$BIN" "$TMP/firmware"

cat > "$BIN/stock" <<'STOCK'
#!/bin/sh
echo stock >> "$BOOT_TEST_LOG"
STOCK
cat > "$BIN/updater" <<'UPDATER'
#!/bin/sh
echo updater >> "$BOOT_TEST_LOG"
exit "${BOOT_TEST_UPDATER_STATUS:-0}"
UPDATER
cat > "$BIN/selector" <<'SELECTOR'
#!/bin/sh
echo "selector:$1" >> "$BOOT_TEST_LOG"
case "$BOOT_TEST_MODE" in
	stock) exit 0 ;;
	nextui) exit 10 ;;
	unavailable)
		[ "$1" = "--nextui-unavailable" ] || exit 3
		exit 10
		;;
	error) exit 3 ;;
	timeout) sleep 5 ;;
esac
exit 0
SELECTOR
chmod +x "$BIN/stock" "$BIN/updater" "$BIN/selector"
cp "$BIN/updater" "$SD/.tmp_update/updater"
cp "$BIN/selector" "$SD/.tmp_update/boot-selector"
chmod +x "$SD/.tmp_update/updater" "$SD/.tmp_update/boot-selector"

fail() {
	echo "FAIL: $*" >&2
	exit 1
}

run_dispatcher() {
	: > "$LOG"
	BOOT_TIME_LOG="$TMP/boot-time" \
	SDCARD_PATH="$SD" \
	UPDATER_PATH="${TEST_UPDATER_PATH:-$SD/.tmp_update/updater}" \
	BOOT_SELECTOR_PATH="${TEST_SELECTOR_PATH:-$SD/.tmp_update/boot-selector}" \
	STOCK_PATH="$BIN/stock" \
	SELECTOR_MAX_SECONDS="${TEST_TIMEOUT:-3}" \
	MOUNT_WAIT_COUNT=0 \
	BOOT_TEST_LOG="$LOG" \
	BOOT_TEST_MODE="$1" \
	BOOT_TEST_UPDATER_STATUS="${TEST_UPDATER_STATUS:-0}" \
	sh "$DISPATCHER"
}

run_dispatcher stock
grep -q '^selector:--nextui-available$' "$LOG" || fail "Stock choice was not shown as available"
grep -q '^stock$' "$LOG" || fail "Stock choice did not start Stock"
grep -q '^updater$' "$LOG" && fail "Stock choice unexpectedly started NextUI"

run_dispatcher nextui
grep -q '^updater$' "$LOG" || fail "NextUI choice did not start the updater"
grep -q '^stock$' "$LOG" && fail "Successful NextUI choice unexpectedly started Stock"

TEST_UPDATER_PATH="$SD/.tmp_update/missing-updater" run_dispatcher unavailable
grep -q '^selector:--nextui-unavailable$' "$LOG" || fail "Missing NextUI was not marked unavailable"
grep -q '^stock$' "$LOG" || fail "Unavailable NextUI did not fall back to Stock"

TEST_SELECTOR_PATH="$SD/.tmp_update/missing-selector" run_dispatcher stock
grep -q '^stock$' "$LOG" || fail "Missing selector did not start Stock"

run_dispatcher error
grep -q '^stock$' "$LOG" || fail "Selector error did not start Stock"

TEST_TIMEOUT=1 run_dispatcher timeout
grep -q '^stock$' "$LOG" || fail "Selector timeout did not start Stock"

TEST_UPDATER_STATUS=1 run_dispatcher nextui
grep -q '^stock$' "$LOG" || fail "Updater error did not fall back to Stock"

# A pre-existing valid Stock backup must not be overwritten during reinstall.
mkdir -p "$SD/.tmp_update" "$TMP/firmware"
printf '%s\n' '#!/bin/sh' 'echo stock' > "$TMP/firmware/runtrimui.sh"
printf '%s\n' '#!/bin/sh' 'echo original-stock' > "$TMP/firmware/runtrimui-original.sh"
cp "$DISPATCHER" "$SD/.tmp_update/runtrimui.sh"
cp "$BIN/selector" "$SD/.tmp_update/boot-selector"
cp "$BIN/updater" "$SD/.tmp_update/updater"
cp "$DISPATCHER_INSTALLER" "$SD/.tmp_update/install-dispatcher.sh"
chmod +x "$TMP/firmware/runtrimui.sh" "$TMP/firmware/runtrimui-original.sh" \
	"$SD/.tmp_update/boot-selector"
DISPATCHER_PATH="$TMP/firmware/runtrimui.sh" \
STOCK_BACKUP_PATH="$TMP/firmware/runtrimui-original.sh" \
SOURCE_DISPATCHER_PATH="$SD/.tmp_update/runtrimui.sh" \
SELECTOR_PATH="$SD/.tmp_update/boot-selector" \
INSTALLER_PATH="$SD/.tmp_update/install-dispatcher.sh" \
TRIMUI_MODEL="Trimui Smart Pro S" \
sh "$INSTALLER" && fail "Installer accepted a non-target TrimUI model"
grep -q 'original-stock' "$TMP/firmware/runtrimui-original.sh" \
	|| fail "Unsupported model changed the Stock backup"

DISPATCHER_PATH="$TMP/firmware/runtrimui.sh" \
STOCK_BACKUP_PATH="$TMP/firmware/runtrimui-original.sh" \
SOURCE_DISPATCHER_PATH="$SD/.tmp_update/runtrimui.sh" \
SELECTOR_PATH="$SD/.tmp_update/boot-selector" \
INSTALLER_PATH="$SD/.tmp_update/install-dispatcher.sh" \
TRIMUI_MODEL="Trimui Smart Pro" \
sh "$INSTALLER" || fail "Installer rejected an existing valid Stock backup"
grep -q 'NEXTUI_STOCK_SELECTOR_DISPATCHER' "$TMP/firmware/runtrimui.sh" \
	|| fail "Installer did not install the new dispatcher"
grep -q 'original-stock' "$TMP/firmware/runtrimui-original.sh" \
	|| fail "Installer replaced the pre-existing Stock backup"

mkdir -p "$TMP/stale-firmware"
printf '%s\n' '#!/bin/sh' 'UPDATER_PATH=/mnt/SDCARD/.tmp_update/updater' > "$TMP/stale-firmware/runtrimui.sh"
chmod +x "$TMP/stale-firmware/runtrimui.sh"
DISPATCHER_PATH="$TMP/stale-firmware/runtrimui.sh" \
STOCK_BACKUP_PATH="$TMP/stale-firmware/runtrimui-original.sh" \
SOURCE_DISPATCHER_PATH="$SD/.tmp_update/runtrimui.sh" \
SELECTOR_PATH="$SD/.tmp_update/boot-selector" \
INSTALLER_PATH="$SD/.tmp_update/install-dispatcher.sh" \
TRIMUI_MODEL="Trimui Brick" \
sh "$INSTALLER" && fail "Installer backed up an existing NextUI dispatcher as Stock"
[ ! -e "$TMP/stale-firmware/runtrimui-original.sh" ] \
	|| fail "Installer created a false Stock backup"

mkdir -p "$TMP/fresh-firmware"
printf '%s\n' '#!/bin/sh' 'echo first-stock-copy' > "$TMP/fresh-firmware/runtrimui.sh"
chmod +x "$TMP/fresh-firmware/runtrimui.sh"
DISPATCHER_PATH="$TMP/fresh-firmware/runtrimui.sh" \
STOCK_BACKUP_PATH="$TMP/fresh-firmware/runtrimui-original.sh" \
SOURCE_DISPATCHER_PATH="$SD/.tmp_update/runtrimui.sh" \
SELECTOR_PATH="$SD/.tmp_update/boot-selector" \
INSTALLER_PATH="$SD/.tmp_update/install-dispatcher.sh" \
TRIMUI_MODEL="Trimui Brick" \
sh "$INSTALLER" || fail "Installer could not save the initial Stock script"
cmp -s "$TMP/fresh-firmware/runtrimui.sh" "$TMP/fresh-firmware/runtrimui-original.sh" \
	&& fail "Installer did not replace the first Stock file with the dispatcher"
grep -q 'first-stock-copy' "$TMP/fresh-firmware/runtrimui-original.sh" \
	|| fail "Installer did not save the initial Stock script"

DISPATCHER_PATH="$TMP/firmware/runtrimui.sh" \
STOCK_BACKUP_PATH="$TMP/firmware/runtrimui-original.sh" \
SDCARD_PATH="$SD" \
sh "$UNINSTALLER" || fail "Uninstaller could not restore Stock"
cmp -s "$TMP/firmware/runtrimui.sh" "$TMP/firmware/runtrimui-original.sh" \
	|| fail "Uninstaller did not restore the saved Stock script"
[ ! -e "$SD/.tmp_update/boot-selector" ] || fail "Uninstaller left the selector installed"
[ -e "$SD/.tmp_update/updater" ] || fail "Uninstaller removed the NextUI updater"

echo "PASS: boot selector dispatch, fallback, install preservation, and Stock restore"
