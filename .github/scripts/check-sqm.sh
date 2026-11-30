#!/usr/bin/env bash
# SPDX-License-Identifier: MIT
set -euo pipefail

die() { echo "ERROR: $*" >&2; exit 1; }
case "${1:-}" in
  config)
    required=(sqm-scripts luci-app-sqm devlink kmod-sched-core kmod-sched-cake kmod-ifb)
    if [[ "${WRT_AX_PPE:-false}" == true ]]; then
      required+=(qca-ppe-qos luci-app-qca-ppe-qos dcb kmod-sched-mqprio kmod-sched-flower)
      if grep -Eq '^CONFIG_PACKAGE_sqm-scripts-nss=[ym]$' .config; then
        die "old NSS profiles selected for a qca_ppe build"
      fi
    fi
    for p in "${required[@]}"; do
      grep -Fxq "CONFIG_PACKAGE_$p=y" .config || die "$p not selected after defconfig"
    done
    ;;
  rootfs)
    # OpenWrt builds per-device images from linux-*/target-dir-*, otherwise
    # from root-$BOARD. Do not accept a package build directory as evidence.
    shopt -s nullglob
    roots=()
    for path in build_dir/target-*/linux-*/target-dir-*; do
      if [[ -d "$path" && "$path" != *.opkg ]]; then roots+=("$path"); fi
    done
    if (( ! ${#roots[@]} )); then roots=(build_dir/target-*/root-"${WRT_TARGET:?}"); fi
    (( ${#roots[@]} )) || die "no firmware root filesystem found"
    sums="${GITHUB_WORKSPACE:?}/Packages/sqm-scripts/profiles.sha256"
    for path in "${roots[@]}"; do
      echo "Checking SQM in $path"
      [[ -x "$path/usr/sbin/devlink" ]] || die "devlink missing in $path"
      [[ -s "$path/www/luci-static/resources/view/network/sqm.js" ]] || die "LuCI SQM view missing in $path"
      (cd "$path/usr/lib/sqm" && sha256sum -c "$sums") || die "wrong or missing SQM profiles/help in $path"
    done
    ;;
  *) die "usage: ${0##*/} config|rootfs" ;;
esac
