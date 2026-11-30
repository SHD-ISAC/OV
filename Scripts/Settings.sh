#!/bin/bash
# SPDX-License-Identifier: MIT
# Copyright (C) 2026 VIKINGYFY

#移除luci-app-attendedsysupgrade
find ./feeds/luci/collections/ -type f -name "Makefile" -exec sed -i "/attendedsysupgrade/d" {} +
#修改默认主题
find ./feeds/luci/collections/ -type f -name "Makefile" -exec sed -i "s/luci-theme-bootstrap/luci-theme-$WRT_THEME/g" {} +
#修改immortalwrt.lan关联IP
find ./feeds/luci/modules/luci-mod-system/ -type f -name "flash.js" -exec sed -i "s/192\.168\.[0-9]*\.[0-9]*/$WRT_IP/g" {} +
#添加编译日期标识
find ./feeds/luci/modules/luci-mod-status/ -type f -name "10_system.js" -exec sed -i "s/(\(luciversion || ''\))/(\1) + (' \/ $WRT_MARK-$WRT_DATE')/g" {} +

#修改默认WIFI账号密码
WIFI_UC="./package/network/config/wifi-scripts/files/lib/wifi/mac80211.uc"
ROUTER_TOOL="./package/emortal/luci-app-router-tool/root/etc/config/router-tool"
# 保留 mac80211 的赋值写法，同时支持新版 Router Tool 的 UCI 写法。
WIFI_SSID_SED=$(printf '%s' "$WRT_SSID" | sed 's/[\\&|]/\\&/g')
WIFI_WORD_SED=$(printf '%s' "$WRT_WORD" | sed 's/[\\&|]/\\&/g')
for file in "$ROUTER_TOOL" "$WIFI_UC"; do
	[ -f "$file" ] || continue
	sed -i -E \
		-e "s|(\bssid[=[:blank:]]+)'.*'|\1'$WIFI_SSID_SED'|" \
		-e "s|(\bkey[=[:blank:]]+)'.*'|\1'$WIFI_WORD_SED'|" "$file"
done

CFG_FILE="./package/base-files/files/bin/config_generate"
#修改默认IP地址
sed -i "s/192\.168\.[0-9]*\.[0-9]*/$WRT_IP/g" $CFG_FILE
#修改默认主机名
sed -i "s/hostname='.*'/hostname='$WRT_NAME'/g" $CFG_FILE

#配置文件修改
echo "CONFIG_PACKAGE_luci=y" >> ./.config
echo "CONFIG_LUCI_LANG_zh_Hans=y" >> ./.config
echo "CONFIG_PACKAGE_luci-theme-$WRT_THEME=y" >> ./.config
echo "CONFIG_PACKAGE_luci-app-$WRT_THEME=y" >> ./.config
echo "CONFIG_PACKAGE_luci-app-$WRT_THEME-config=y" >> ./.config

#引入私有扩展配置
if [ -f "$GITHUB_WORKSPACE/Config/PRIVATE.txt" ]; then
	echo "Applying private configurations from PRIVATE.txt..."
	cat $GITHUB_WORKSPACE/Config/PRIVATE.txt >> ./.config
fi

#手动调整的插件
if [ -n "$WRT_PACKAGE" ]; then
	echo -e "$WRT_PACKAGE" >> ./.config
fi

# SQM ships on every target, including a full build using the TEST profile.
cat >> .config <<'EOF'
CONFIG_PACKAGE_luci-app-sqm=y
CONFIG_PACKAGE_sqm-scripts=y
CONFIG_PACKAGE_devlink=y
EOF

#高通平台调整
DTS_PATH="./target/linux/qualcommax/dts/"
if [[ "${WRT_TARGET^^}" == *"QUALCOMMAX"* ]]; then
	if [[ "${WRT_AX_PPE:-false}" == true ]]; then
		cat >> .config <<'EOF'
CONFIG_PACKAGE_qca-ppe-qos=y
CONFIG_PACKAGE_luci-app-qca-ppe-qos=y
CONFIG_PACKAGE_dcb=y
# CONFIG_PACKAGE_sqm-scripts-nss is not set
EOF
	else
		# Keep the original NSS profiles on legacy Qualcomm firmware.
		echo "CONFIG_PACKAGE_sqm-scripts-nss=y" >> .config
	fi
	#无WIFI配置调整Q6大小
	if [[ "${WRT_WIFI,,}" == "wifi-no" ]]; then
		find $DTS_PATH -type f ! -iname '*nowifi*' -exec sed -i 's/ipq\(6018\|8074\).dtsi/ipq\1-nowifi.dtsi/g' {} +
		echo "qualcommax set up nowifi successfully!"
	fi

	# AP8220 1G NAND 参数
	if grep -qx 'CONFIG_TARGET_DEVICE_qualcommax_ipq807x_DEVICE_aliyun_ap8220=y' .config; then
		bash "$GITHUB_WORKSPACE/.github/scripts/apply-ap8220-1g.sh" || exit 1
	fi
fi
