#!/bin/sh

sh /mnt/SDCARD/.tmp_update/install-selector.sh \
	> /mnt/SDCARD/.tmp_update/selector-install.log 2>&1
exit $?
