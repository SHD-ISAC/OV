#!/bin/bash
# SPDX-License-Identifier: MIT
# Copyright (C) 2026 VIKINGYFY

set -eo pipefail

printf 'package\trepository\tcommit\n' > ./package-sources.tsv

#安装和更新软件包
UPDATE_PACKAGE() {
	local PKG_NAME=$1
	local PKG_REPO=$2
	local PKG_BRANCH=$3
	local PKG_SPECIAL=${4:-}
	local PKG_LIST=("$PKG_NAME" ${5:-})  # 第5个参数为自定义名称列表
	local REPO_NAME=${PKG_REPO#*/}
	local REPO_PATH="./package/$REPO_NAME"

	echo " "

	# 删除本地可能存在的不同名称的软件包
	for NAME in "${PKG_LIST[@]}"; do
		# 查找匹配的目录
		echo "Search directory: $NAME"
		local FOUND_DIRS=$(find ./feeds/luci/ ./feeds/packages/ -maxdepth 3 -type d -iname "*$NAME*" 2>/dev/null)

		# 删除找到的目录
		if [ -n "$FOUND_DIRS" ]; then
			while read -r DIR; do
				rm -rf "$DIR"
				echo "Delete directory: $DIR"
			done <<< "$FOUND_DIRS"
		else
			echo "Not fonud directory: $NAME"
		fi
	done

	# 克隆 GitHub 仓库
	git clone --depth=1 --single-branch --branch "$PKG_BRANCH" "https://github.com/$PKG_REPO.git" "$REPO_PATH"
	printf '%s\t%s\t%s\n' "$PKG_NAME" "$PKG_REPO" "$(git -C "$REPO_PATH" rev-parse HEAD)" >> ./package-sources.tsv

	# 处理克隆的仓库
	if [[ "$PKG_SPECIAL" == "pkg" ]]; then
		local MATCHES
		MATCHES=$(find "$REPO_PATH" -mindepth 1 -maxdepth 4 -type d -iname "*$PKG_NAME*" -not -path '*/.git/*' -prune)
		[ -n "$MATCHES" ] || { echo "ERROR: $PKG_NAME not found in $PKG_REPO"; return 1; }
		while IFS= read -r DIR; do
			cp -rf "$DIR" ./package/
		done <<< "$MATCHES"
		rm -rf "$REPO_PATH"
	fi
}

# 调用示例
# UPDATE_PACKAGE "OpenAppFilter" "destan19/OpenAppFilter" "master" "" "custom_name1 custom_name2"
# UPDATE_PACKAGE "open-app-filter" "destan19/OpenAppFilter" "master" "" "luci-app-appfilter oaf" 这样会把原有的open-app-filter，luci-app-appfilter，oaf相关组件删除，不会出现coremark错误。

# UPDATE_PACKAGE "包名" "项目地址" "项目分支" "pkg，可选，从大杂烩中单独提取包名插件"
# UPDATE_PACKAGE "argon" "sbwml/luci-theme-argon" "openwrt-25.12"
UPDATE_PACKAGE "aurora" "eamonxg/luci-theme-aurora" "master"
UPDATE_PACKAGE "aurora-config" "eamonxg/luci-app-aurora-config" "master"
#UPDATE_PACKAGE "kucat" "sirpdboy/luci-theme-kucat" "master"
#UPDATE_PACKAGE "kucat-config" "sirpdboy/luci-app-kucat-config" "master"
#UPDATE_PACKAGE "shadcn" "eamonxg/luci-theme-shadcn" "main"
#UPDATE_PACKAGE "fluent" "LazuliKao/luci-theme-fluent" "main"
#UPDATE_PACKAGE "footstrap" "VizzleTF/luci-theme-footstrap" "main"
#UPDATE_PACKAGE "vantage" "anothaDev/luci-theme-vantage" "main"

#UPDATE_PACKAGE "momo" "nikkinikki-org/OpenWrt-momo" "main"
#UPDATE_PACKAGE "nikki" "nikkinikki-org/OpenWrt-nikki" "main"
#UPDATE_PACKAGE "openclash" "vernesong/OpenClash" "dev" "pkg"
#UPDATE_PACKAGE "passwall" "Openwrt-Passwall/openwrt-passwall" "main" "pkg"
UPDATE_PACKAGE "passwall2" "Openwrt-Passwall/openwrt-passwall2" "main" "pkg"
# 使用 PassWall 官方维护的 Xray Core
UPDATE_PACKAGE "xray-core" "Openwrt-Passwall/openwrt-passwall-packages" "main" "pkg"

# 使用 Loyalsoldier/v2ray-rules-dat 的最新 GeoIP/GeoSite 数据替换
# ImmortalWrt v2ray-geodata 包内默认的 v2fly 数据。
UPDATE_LOYALSOLDIER_GEODATA() {
	local GEODATA_MK="./feeds/packages/net/v2ray-geodata/Makefile"
	local RELEASE_API="https://api.github.com/repos/Loyalsoldier/v2ray-rules-dat/releases/latest"
	local RELEASE_BASE="https://github.com/Loyalsoldier/v2ray-rules-dat/releases"
	local RELEASE_JSON RELEASE_TAG="" RELEASE_URL RELEASE_DOWNLOAD ASSET DIGEST HASH
	local -A HASHES=()
	local API_HEADERS=(-H "Accept: application/vnd.github+json")
	local CURL_OPTS=(-fsS --retry 2 --connect-timeout 10 --max-time 30)

	[ -f "$GEODATA_MK" ] || {
		echo "ERROR: v2ray-geodata Makefile not found: $GEODATA_MK"
		return 1
	}

	# 同一份 Release 元数据确定 tag 和两个实际数据文件的 SHA-256。
	# 令牌只发往 API；公开请求也可使用，失败时回退到发布页。
	if [[ -n "${GITHUB_TOKEN:-}" ]]; then
		API_HEADERS+=(-H "Authorization: Bearer $GITHUB_TOKEN")
	fi
	RELEASE_JSON=$(curl "${CURL_OPTS[@]}" "${API_HEADERS[@]}" "$RELEASE_API") || RELEASE_JSON='{}'
	RELEASE_TAG=$(jq -er '.tag_name | strings | select(length > 0)' <<< "$RELEASE_JSON") || RELEASE_TAG=""
	if [ -z "$RELEASE_TAG" ]; then
		RELEASE_JSON='{}'
		echo "Resolving Loyalsoldier tag from the public release page"
		RELEASE_URL="$(curl "${CURL_OPTS[@]}" -IL -o /dev/null \
			-w '%{url_effective}' "$RELEASE_BASE/latest")" || {
			echo "ERROR: failed to resolve the latest Loyalsoldier release"
			return 1
		}
		[[ "$RELEASE_URL" == "$RELEASE_BASE/tag/"* ]] || {
			echo "ERROR: unexpected Loyalsoldier release redirect"
			return 1
		}
		RELEASE_TAG="${RELEASE_URL#"$RELEASE_BASE/tag/"}"
	fi
	[[ "$RELEASE_TAG" =~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ ]] || {
		echo "ERROR: invalid Loyalsoldier release tag"
		return 1
	}
	RELEASE_DOWNLOAD="$RELEASE_BASE/download/$RELEASE_TAG"

	# OpenWrt 软件包版本不能包含任意 tag 字符，只保留数字作为数据版本。
	local DATA_VERSION="${RELEASE_TAG//[^0-9]/}"
	[ -n "$DATA_VERSION" ] || {
		echo "ERROR: invalid Loyalsoldier release tag: $RELEASE_TAG"
		return 1
	}

	for ASSET in geoip.dat geosite.dat; do
		DIGEST=$(jq -r --arg name "$ASSET" \
			'first(.assets[]? | select(.name == $name and .state == "uploaded") | .digest) // ""' <<< "$RELEASE_JSON") || return 1
		case "$DIGEST" in
			sha256:*) HASH=${DIGEST#sha256:} ;;
			"")
				# Older releases may lack an API digest. Retry nonstandard HTTP
				# errors (e.g. 618) too, but never accept data without a hash.
				echo "Fetching $ASSET.sha256sum for $RELEASE_TAG" >&2
				HASH=$(curl "${CURL_OPTS[@]}" --retry-all-errors --retry-max-time 60 -L \
					"$RELEASE_DOWNLOAD/$ASSET.sha256sum" | awk 'NR == 1 { print $1 }') || return 1
				;;
			*) HASH="" ;;
		esac
		[[ "$HASH" =~ ^[0-9A-Fa-f]{64}$ ]] || {
			echo "ERROR: invalid SHA-256 for $ASSET in Loyalsoldier release $RELEASE_TAG" >&2
			return 1
		}
		HASHES[$ASSET]=${HASH,,}
	done
	local GEOIP_HASH=${HASHES[geoip.dat]} GEOSITE_HASH=${HASHES[geosite.dat]}

	sed -i -E \
		-e "s|^GEOIP_VER:=.*|GEOIP_VER:=$DATA_VERSION|" \
		-e "s|^GEOSITE_VER:=.*|GEOSITE_VER:=$DATA_VERSION|" \
		-e "s|^GEOIP_FILE:=.*|GEOIP_FILE:=geoip.dat.\$(GEOIP_VER)|" \
		-e "s|^GEOSITE_FILE:=.*|GEOSITE_FILE:=geosite.dat.\$(GEOSITE_VER)|" \
		-e "s|^  URL:=https://github.com/v2fly/geoip/releases/download/.*|  URL:=$RELEASE_DOWNLOAD/|" \
		-e "s|^  URL:=https://github.com/v2fly/domain-list-community/releases/download/.*|  URL:=$RELEASE_DOWNLOAD/|" \
		-e '/^define Download\/geosite$/,/^endef/ s|^  URL_FILE:=.*|  URL_FILE:=geosite.dat|' \
		-e "/^define Download\\/geoip\$/,/^endef/ s|^  HASH:=.*|  HASH:=$GEOIP_HASH|" \
		-e "/^define Download\\/geosite\$/,/^endef/ s|^  HASH:=.*|  HASH:=$GEOSITE_HASH|" \
		"$GEODATA_MK"

	# 上游 Makefile 格式变动时必须报错，不能静默回退到其他数据源。
	[ "$(grep -Fc "  URL:=$RELEASE_DOWNLOAD/" "$GEODATA_MK")" -eq 2 ]
	grep -Fqx "  HASH:=$GEOIP_HASH" "$GEODATA_MK"
	grep -Fqx "  HASH:=$GEOSITE_HASH" "$GEODATA_MK"
	grep -Fqx '  URL_FILE:=geosite.dat' "$GEODATA_MK"
	if [ -n "${GITHUB_ENV:-}" ]; then
		echo "WRT_GEODATA_TAG=$RELEASE_TAG" >> "$GITHUB_ENV"
	fi

	echo "Loyalsoldier geodata selected: $RELEASE_TAG"
	echo "  geoip.dat:  $GEOIP_HASH"
	echo "  geosite.dat: $GEOSITE_HASH"
}

UPDATE_LOYALSOLDIER_GEODATA

# 在生成 .config 时由 Configure-Passwall2.py 选择仅 Xray。
# 保留完整 Kconfig 定义和软件包源码，避免孤立属性和缺失依赖。

#UPDATE_PACKAGE "luci-app-tailscale" "asvow/luci-app-tailscale" "main"
#UPDATE_PACKAGE "athena-led" "unraveloop/JDC-AX6600-Athena-LED-Controller" "main"
#UPDATE_PACKAGE "ddns-go" "sirpdboy/luci-app-ddns-go" "main"
#UPDATE_PACKAGE "diskman" "lisaac/luci-app-diskman" "master"
#UPDATE_PACKAGE "easytier" "EasyTier/luci-app-easytier" "main"
#UPDATE_PACKAGE "mosdns" "sbwml/luci-app-mosdns" "v5" "" "v2dat"
#UPDATE_PACKAGE "netspeedtest" "sirpdboy/netspeedtest" "main" "" "homebox ookla-speedtest"
#UPDATE_PACKAGE "netwizard" "sirpdboy/luci-app-netwizard" "main"
#UPDATE_PACKAGE "openlist2" "sbwml/luci-app-openlist2" "main"
#UPDATE_PACKAGE "qbittorrent" "sbwml/luci-app-qbittorrent" "master" "" "qt6base qt6tools rblibtorrent"
#UPDATE_PACKAGE "qmodem" "FUjr/QModem" "main"
#UPDATE_PACKAGE "quickfile" "sbwml/luci-app-quickfile" "main"
#UPDATE_PACKAGE "timecontrol" "sirpdboy/luci-app-timecontrol" "main"
#UPDATE_PACKAGE "viking" "VIKINGYFY/packages" "main" "" "diskmanager luci-app-timewol luci-app-wolplus"

# 上游新增组件（本分支保持默认不启用）
#UPDATE_PACKAGE "natmapt" "muink/openwrt-natmapt" "master"
#UPDATE_PACKAGE "stuntman" "muink/openwrt-stuntman" "master"
#UPDATE_PACKAGE "luci-app-natmapt" "muink/luci-app-natmapt" "master"
#UPDATE_PACKAGE "airpi3000m-fancontrol" "LianXia233/luci-app-airpi3000m-fancontrol" "main"
#UPDATE_PACKAGE "chfs" "LianXia233/luci-app-chfs" "main"
#UPDATE_PACKAGE "fm350" "LianXia233/luci-app-fm350" "main"
#UPDATE_PACKAGE "h5000m-netmode" "LianXia233/luci-app-h5000m-netmode" "main"
#UPDATE_PACKAGE "mt5700" "LianXia233/luci-app-mt5700" "main"
#UPDATE_PACKAGE "mt5700m" "LianXia233/luci-app-mt5700m" "main"
#UPDATE_PACKAGE "netmonitor" "LianXia233/luci-app-netmonitor" "main"
#UPDATE_PACKAGE "qmodem-generic" "LianXia233/luci-app-qmodem-generic" "main"

#更新软件包版本
UPDATE_VERSION() {
	local PKG_NAME=$1
	local PKG_MARK=${2:-false}
	local PKG_FILES=$(find ./package/ ./feeds/packages/ -maxdepth 3 -type f -wholename "*/$PKG_NAME/Makefile")

	if [ -z "$PKG_FILES" ]; then
		echo "$PKG_NAME not found!"
		return
	fi

	echo -e "\n$PKG_NAME version update has started!"

	for PKG_FILE in $PKG_FILES; do
		local PKG_REPO=$(grep -Po "PKG_SOURCE_URL:=https://.*github.com/\K[^/]+/[^/]+(?=.*)" $PKG_FILE)
		local PKG_TAG=$(curl -sL "https://api.github.com/repos/$PKG_REPO/releases" | jq -r "map(select(.prerelease == $PKG_MARK)) | first | .tag_name")

		local OLD_VER=$(grep -Po "PKG_VERSION:=\K.*" "$PKG_FILE")
		local OLD_URL=$(grep -Po "PKG_SOURCE_URL:=\K.*" "$PKG_FILE")
		local OLD_FILE=$(grep -Po "PKG_SOURCE:=\K.*" "$PKG_FILE")
		local OLD_HASH=$(grep -Po "PKG_HASH:=\K.*" "$PKG_FILE")

		local PKG_URL=$([[ "$OLD_URL" == *"releases"* ]] && echo "${OLD_URL%/}/$OLD_FILE" || echo "${OLD_URL%/}")

		local NEW_VER=$(echo $PKG_TAG | sed -E 's/[^0-9]+/\./g; s/^\.|\.$//g')
		local NEW_URL=$(echo $PKG_URL | sed "s/\$(PKG_VERSION)/$NEW_VER/g; s/\$(PKG_NAME)/$PKG_NAME/g")
		local NEW_HASH=$(curl -sL "$NEW_URL" | sha256sum | cut -d ' ' -f 1)

		echo "old version: $OLD_VER $OLD_HASH"
		echo "new version: $NEW_VER $NEW_HASH"

		if [[ "$NEW_VER" =~ ^[0-9].* ]] && dpkg --compare-versions "$OLD_VER" lt "$NEW_VER"; then
			sed -i "s/PKG_VERSION:=.*/PKG_VERSION:=$NEW_VER/g" "$PKG_FILE"
			sed -i "s/PKG_HASH:=.*/PKG_HASH:=$NEW_HASH/g" "$PKG_FILE"
			echo "$PKG_FILE version has been updated!"
		else
			echo "$PKG_FILE version is already the latest!"
		fi
	done
}

#UPDATE_VERSION "软件包名" "测试版，true，可选，默认为否"
#UPDATE_VERSION "sing-box"

#引入私有扩展脚本
if [ -f "$GITHUB_WORKSPACE/Scripts/PRIVATE.sh" ]; then
	source "$GITHUB_WORKSPACE/Scripts/PRIVATE.sh"
fi
