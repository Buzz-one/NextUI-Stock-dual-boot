#!/bin/sh

SDCARD_PATH=${SDCARD_PATH:-/mnt/SDCARD}
DISPATCHER=${DISPATCHER_PATH:-/usr/trimui/bin/runtrimui.sh}
STOCK_BACKUP=${STOCK_BACKUP_PATH:-/usr/trimui/bin/runtrimui-original.sh}

if [ ! -s "$STOCK_BACKUP" ] || [ ! -x "$STOCK_BACKUP" ]; then
	echo "Valid Stock startup backup not found; nothing was changed." >&2
	exit 1
fi

temporary=$DISPATCHER.next.$$
trap 'rm -f "$temporary"' 0 HUP INT TERM
if ! cp -p "$STOCK_BACKUP" "$temporary" || ! chmod 0755 "$temporary" \
	|| ! mv -f "$temporary" "$DISPATCHER"; then
	echo "Could not restore the Stock startup script." >&2
	exit 1
fi
trap - 0 HUP INT TERM
sync

if [ -f "$SDCARD_PATH/.tmp_update/boot-selector" ]; then
	rm -f "$SDCARD_PATH/.tmp_update/boot-selector"
fi
echo "Stock startup restored. The NextUI updater and Stock backup were left in place."
