#!/bin/sh

SDCARD_PATH=${SDCARD_PATH:-/mnt/SDCARD}
INSTALLER=${INSTALLER_PATH:-$SDCARD_PATH/.tmp_update/install-dispatcher.sh}
SOURCE_DISPATCHER_PATH=$SDCARD_PATH/.tmp_update/runtrimui-legacy.sh

if [ ! -f "$INSTALLER" ]; then
	echo "Dispatcher installer is missing: $INSTALLER" >&2
	exit 1
fi

SOURCE_DISPATCHER_PATH="$SOURCE_DISPATCHER_PATH" sh "$INSTALLER"
