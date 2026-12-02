#!/bin/bash
# A-27: sanity: coordinator's re-extracted tree vs A-work tree; rootfs_data creation; fs_common ubi helpers
md5sum ~/r5work/A-work/rootfs122/usr/bin/nvrammanager ~/r5work/extracted/v1.2.2/rootfs-ubifs/usr/bin/nvrammanager
cd ~/r5work/A-work/rootfs122
grep -rIn -E 'ubi_rootfs_data|rootfs_data' lib/fs/fs_common.sh etc/init.d/* lib/preinit/* 2>/dev/null | head -10
grep -n -E 'ubiattach|ubimkvol|mount_ubi_fs\(\)|tp_data|radio' lib/fs/fs_common.sh | head -20
