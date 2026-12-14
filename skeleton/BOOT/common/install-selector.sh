#!/bin/sh

SDCARD_PATH=${SDCARD_PATH:-/mnt/SDCARD}
SOURCE_DISPATCHER=${SOURCE_DISPATCHER_PATH:-$SDCARD_PATH/.tmp_update/runtrimui.sh}
SELECTOR=${SELECTOR_PATH:-$SDCARD_PATH/.tmp_update/boot-selector}
INSTALLER=${INSTALLER_PATH:-$SDCARD_PATH/.tmp_update/install-dispatcher.sh}
TRIMUI_MODEL=${TRIMUI_MODEL:-`strings /usr/trimui/bin/MainUI 2>/dev/null | grep '^Trimui'`}

if [ "$TRIMUI_MODEL" != "Trimui Brick" ] && [ "$TRIMUI_MODEL" != "Trimui Smart Pro" ]; then
	echo "The selector supports the original Brick and Smart Pro only; detected: ${TRIMUI_MODEL:-unknown}." >&2
	exit 1
fi

if [ ! -x "$SELECTOR" ]; then
	echo "Boot selector is missing or not executable: $SELECTOR" >&2
	exit 1
fi

if [ ! -f "$INSTALLER" ]; then
	echo "Dispatcher installer is missing: $INSTALLER" >&2
	exit 1
fi

SOURCE_DISPATCHER_PATH=$SOURCE_DISPATCHER sh "$INSTALLER"
