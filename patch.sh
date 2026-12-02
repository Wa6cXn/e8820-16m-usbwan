#!/bin/bash
set -e
cd lede
D=target/linux/ath79/dts/qca9563_zte_e8820.dts
M=target/linux/ath79/image/generic.mk
sed -i 's/reg = <0x050000 0xfa0000>/reg = <0x050000 0x1fa0000>/' "$D"
sed -i 's/art: partition@ff0000 {/art: partition@1ff0000 {/' "$D"
sed -i 's/reg = <0xff0000 0x010000>/reg = <0x1ff0000 0x010000>/' "$D"
sed -i '/art: partition@1ff0000 {/,/};/ { /read-only;/d }' "$D"
awk '/define Device\/zte_e8820/{f=1} f && /IMAGE_SIZE := 16000k/{sub("16000k","32384k")} /^endef/{f=0} {print}' "$M" > "$M.tmp"
mv "$M.tmp" "$M"
for p in kmod-usb-net kmod-usb-net-cdc-ether kmod-usb-net-cdc-mbim kmod-usb-net-cdc-ncm kmod-usb-net-rndis kmod-usb-net-qmi-wwan kmod-usb-serial kmod-usb-serial-option usb-modeswitch usb-modeswitch-data uqmi comgt; do grep -q "^CONFIG_PACKAGE_$p=y$" .config || echo "CONFIG_PACKAGE_$p=y" >> .config; done
echo PATCH_DTS
grep -n "1fa0000\|1ff0000\|read-only" "$D"
echo PATCH_MK
grep -A6 "define Device/zte_e8820" "$M" | grep IMAGE_SIZE
echo PATCH_CFG
grep -c "CONFIG_PACKAGE_kmod-usb-net" .config
