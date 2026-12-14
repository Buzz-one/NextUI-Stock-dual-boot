#!/bin/sh

SDCARD_PATH=${SDCARD_PATH:-/mnt/SDCARD}
DISPATCHER=${DISPATCHER_PATH:-/usr/trimui/bin/runtrimui.sh}
STOCK_BACKUP=${STOCK_BACKUP_PATH:-/usr/trimui/bin/runtrimui-original.sh}
SOURCE_DISPATCHER=${SOURCE_DISPATCHER_PATH:-$SDCARD_PATH/.tmp_update/runtrimui.sh}

if [ -e "$STOCK_BACKUP" ]; then
	if [ ! -s "$STOCK_BACKUP" ] || [ ! -x "$STOCK_BACKUP" ]; then
		echo "Existing Stock backup is not executable; leaving it untouched." >&2
		exit 1
	fi
elif [ -s "$DISPATCHER" ] && [ -x "$DISPATCHER" ] \
	&& ! grep -Fq 'NEXTUI_STOCK_SELECTOR_DISPATCHER' "$DISPATCHER" \
	&& ! grep -Fq '/.tmp_update/updater' "$DISPATCHER"; then
	cp -p "$DISPATCHER" "$STOCK_BACKUP" || exit 1
	if [ ! -s "$STOCK_BACKUP" ] || ! cmp -s "$DISPATCHER" "$STOCK_BACKUP"; then
		echo "Could not verify the Stock startup backup." >&2
		exit 1
	fi
else
	echo "No unmodified Stock startup script is available to back up; leaving the dispatcher untouched." >&2
	exit 1
fi

if [ ! -s "$SOURCE_DISPATCHER" ]; then
	echo "New dispatcher is missing: $SOURCE_DISPATCHER" >&2
	exit 1
fi

temporary=$DISPATCHER.next.$$
trap 'rm -f "$temporary"' 0 HUP INT TERM
if ! cp "$SOURCE_DISPATCHER" "$temporary" || ! chmod 0755 "$temporary" \
	|| ! mv -f "$temporary" "$DISPATCHER"; then
	echo "Could not install the startup dispatcher." >&2
	exit 1
fi
trap - 0 HUP INT TERM
sync
exit 0
