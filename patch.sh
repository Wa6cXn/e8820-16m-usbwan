#!/bin/bash
set -e
cd lede
D=target/linux/ath79/dts/qca9563_zte_e8820.dts
M=target/linux/ath79/image/generic.mk

# ---- 32MB flash layout: u-boot 0x0/0x40000, env 0x40000/0x10000,
#      firmware 0x50000/0x1FA0000, art 0x1FF0000/0x10000 ----
sed -i 's/reg = <0x050000 0xfa0000>/reg = <0x050000 0x1fa0000>/' "$D"
sed -i 's/art: partition@ff0000 {/art: partition@1ff0000 {/' "$D"
sed -i 's/reg = <0xff0000 0x010000>/reg = <0x1ff0000 0x010000>/' "$D"
sed -i '/art: partition@1ff0000 {/,/};/ { /read-only;/d }' "$D"
awk '/define Device\/zte_e8820/{f=1} f && /IMAGE_SIZE := 16000k/{sub("16000k","32384k")} /^endef/{f=0} {print}' "$M" > "$M.tmp"
mv "$M.tmp" "$M"

# ---- FIX 1: mdio -16 EBUSY ----
# of_syscon_register() 会排他获取 syscon 节点(&eth0)的 resets，
# 而 ag71xx 已独占持有同一根 rst(mac) -> -EBUSY -> mdio 注册失败。
# 内核已有 820-mfd-syscon-...-patch 提供 syscon-no-reset 开关，这里加上。
grep -q 'syscon-no-reset' "$D" || sed -i 's/^&eth0 {$/\&eth0 {\n\tsyscon-no-reset;/' "$D"

# ---- FIX 2: USB PHY -ENOENT ----
# dtsi 里 reset-names 是 "usb-phy"/"usb-suspend-override"，
# ar7200-usb-phy 驱动要 "phy"/"suspend-override" -> probe -ENOENT。
for n in 0 1; do
	sed -n "/^&usb_phy$n {/,/^};/p" "$D" | grep -q 'reset-names' && continue
	sed -i "s/^&usb_phy$n {$/\&usb_phy$n {\n\treset-names = \"phy\", \"suspend-override\";/" "$D"
done

# ---- packages: USB WWAN + USB storage + usbutils ----
for p in kmod-usb-net kmod-usb-net-cdc-ether kmod-usb-net-cdc-mbim kmod-usb-net-cdc-ncm kmod-usb-net-rndis kmod-usb-net-qmi-wwan kmod-usb-serial kmod-usb-serial-option usb-modeswitch usb-modeswitch-data uqmi comgt kmod-usb-storage kmod-usb-storage-uas usbutils; do
	grep -q "^CONFIG_PACKAGE_$p=y$" .config || echo "CONFIG_PACKAGE_$p=y" >> .config
done

echo PATCH_DTS
sed -n '/^&eth0 {/,/^};/p' "$D"
sed -n '/^&usb_phy0 {/,/^};/p' "$D"
sed -n '/^&usb_phy1 {/,/^};/p' "$D"
grep -n "1fa0000\|1ff0000\|read-only" "$D"
echo PATCH_MK
grep -A6 "define Device/zte_e8820" "$M" | grep IMAGE_SIZE
echo PATCH_CFG
grep -c "CONFIG_PACKAGE_kmod-usb-net" .config
