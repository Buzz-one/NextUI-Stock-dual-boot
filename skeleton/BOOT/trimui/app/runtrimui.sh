#!/bin/sh

# becomes /usr/trimui/bin/runtrimui.sh on tg5040/tg3040/tg5050/tg4040
# NEXTUI_STOCK_SELECTOR_DISPATCHER

#wait for SDCARD mounted
BOOT_TIME_LOG=${BOOT_TIME_LOG:-/tmp/nextui_boottime}
echo before mount `cat /proc/uptime` >> "$BOOT_TIME_LOG"
MOUNT_WAIT_COUNT=${MOUNT_WAIT_COUNT:-6}
MOUNT_WAIT_DELAY=${MOUNT_WAIT_DELAY:-0.5}
cnt=0
while ! grep -qi ' /mnt/SDCARD ' /proc/mounts && [ "$cnt" -lt "$MOUNT_WAIT_COUNT" ]; do
	sleep "$MOUNT_WAIT_DELAY"
	cnt=$((cnt + 1))
done
echo after mount `cat /proc/uptime` >> "$BOOT_TIME_LOG"

SDCARD_PATH=${SDCARD_PATH:-/mnt/SDCARD}
UPDATER_PATH=${UPDATER_PATH:-$SDCARD_PATH/.tmp_update/updater}
BOOT_SELECTOR_PATH=${BOOT_SELECTOR_PATH:-$SDCARD_PATH/.tmp_update/boot-selector}
STOCK_PATH=${STOCK_PATH:-/usr/trimui/bin/runtrimui-original.sh}
SELECTOR_MAX_SECONDS=${SELECTOR_MAX_SECONDS:-12}
export LD_LIBRARY_PATH="/usr/trimui/lib:${LD_LIBRARY_PATH:-}"

launch_stock() {
	if [ -x "$STOCK_PATH" ]; then
		exec "$STOCK_PATH"
	fi

	echo "Stock startup script is missing or not executable: $STOCK_PATH" >&2
	exit 127
}

if [ -x "$BOOT_SELECTOR_PATH" ]; then
	if [ -x "$UPDATER_PATH" ]; then
		selector_option=--nextui-available
	else
		selector_option=--nextui-unavailable
	fi

	if command -v timeout >/dev/null 2>&1; then
		timeout "$SELECTOR_MAX_SECONDS" "$BOOT_SELECTOR_PATH" "$selector_option"
	else
		"$BOOT_SELECTOR_PATH" "$selector_option"
	fi
	selector_status=$?

	if [ "$selector_status" -eq 10 ] && [ -x "$UPDATER_PATH" ]; then
		if "$UPDATER_PATH"; then
			exit 0
		fi
		echo "NextUI updater failed; starting Stock." >&2
	fi
fi

launch_stock
