#!/bin/bash
# ZTE E8820 (QCA9563) 32MB flash layout patch for ImmortalWrt 25.12
# 用法：进入源码树执行  bash ../patch.sh
set -euo pipefail

D=target/linux/ath79/dts/qca9563_zte_e8820.dts
M=target/linux/ath79/image/generic.mk

test -f "$D" || { echo "FATAL: $D not found"; exit 1; }
test -f "$M" || { echo "FATAL: $M not found"; exit 1; }

echo "== DTS before =="
grep -nE 'partition@|reg = <0x0(5|f)' "$D" | head -20

# firmware 0x050000 + 0xFA0000  ->  0x050000 + 0x1FA0000（正好到 0x1FF0000）
sed -i 's@reg = <0x050000 0xfa0000>;@reg = <0x050000 0x1fa0000>;@' "$D"
# art 0xFF0000 -> 0x1FF0000（32MB 芯片最后一个 64K 块）
sed -i 's#partition@ff0000 {#partition@1ff0000 {#' "$D"
sed -i 's@reg = <0xff0000 0x010000>;@reg = <0x1ff0000 0x010000>;@' "$D"

python3 - "$M" <<'PY'
import sys
p = sys.argv[1]
src = open(p).read().splitlines(True)
out, inside, hit = [], False, False
for ln in src:
    if ln.startswith('define Device/zte_e8820'):
        inside = True
    if inside and 'IMAGE_SIZE :=' in ln:
        out.append('\tIMAGE_SIZE := 32384k\n')
        hit = True
        continue
    out.append(ln)
    if inside and ln.startswith('endef'):
        inside = False
open(p, 'w').write(''.join(out))
print('IMAGE_SIZE patched:', hit)
PY

echo "== DTS after =="
grep -nE 'partition@|reg = <0x0(5|f|1)' "$D" | head -20
echo "== generic.mk after =="
grep -n -A7 'define Device/zte_e8820' "$M"
echo "PATCH_OK"
