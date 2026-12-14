#!/bin/sh

# Preserve the non-selector startup path for TrimUI models outside the selector target.
mounted=`cat /proc/mounts | grep -i SDCARD`
cnt=0
while [ "$mounted" = "" ] && [ "$cnt" -lt 6 ]; do
	sleep 0.5
	cnt=$((cnt + 1))
	mounted=`cat /proc/mounts | grep -i SDCARD`
done

UPDATER_PATH=/mnt/SDCARD/.tmp_update/updater
if [ -x "$UPDATER_PATH" ]; then
	if "$UPDATER_PATH"; then
		exit 0
	fi
fi

if [ -x /usr/trimui/bin/runtrimui-original.sh ]; then
	exec /usr/trimui/bin/runtrimui-original.sh
fi
exit 127
