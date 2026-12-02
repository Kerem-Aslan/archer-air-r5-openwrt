#!/bin/bash
# A-04: diagnose why UBIFS extraction produced zero files (compression support)
python3 -I -c "import lzo;print('lzo ok')" 2>&1
python3 -I -c "import zstandard;print('zstd ok')" 2>&1
which ubireader_extract_files ubireader_display_info; ubireader_extract_files --help 2>&1 | head -5
head -c 64 ~/r5work/extracted/v1.2.2/rootfs.sqsh | xxd
python3 -I - <<'PY'
import os,struct
p=os.path.expanduser('~/r5work/extracted/v1.2.2/rootfs.sqsh')
d=open(p,'rb').read(4096*4)
# UBIFS superblock node at offset 0: common hdr 24 bytes; sb node: ... default_compr at offset 24+? 
# struct ubifs_sb_node: ch(24) padding[2] key_hash(1) key_fmt(1) flags(4) min_io_size(4) leb_size(4) leb_cnt(4) max_leb_cnt(4) max_bud_bytes(8) log_lebs(4) lpt_lebs(4) orph_lebs(4) jhead_cnt(4) fanout(4) lsave_cnt(4) fmt_version(4) default_compr(2)
off=24+2+1+1+4+4+4+4+4+8+4*7
print('min_io',struct.unpack_from('<I',d,32)[0],'leb',struct.unpack_from('<I',d,36)[0],'leb_cnt',struct.unpack_from('<I',d,40)[0])
print('default_compr',struct.unpack_from('<H',d,off)[0],'(0=none 1=lzo 2=zlib 3=zstd)')
PY
