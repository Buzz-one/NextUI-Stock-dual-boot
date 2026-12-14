#!/bin/sh

sh /mnt/SDCARD/.tmp_update/uninstall-selector.sh \
	> /mnt/SDCARD/.tmp_update/selector-uninstall.log 2>&1
exit $?
