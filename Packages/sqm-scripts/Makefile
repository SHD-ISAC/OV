#
# Copyright (C) 2014 OpenWrt.org
#
# This is free software, licensed under the GNU General Public License v2.
# See /LICENSE for more information.
#

include $(TOPDIR)/rules.mk

PKG_NAME:=sqm-scripts
PKG_SOURCE_VERSION:=87d74a881c96cdcb57c8a976f487cc98f4a2ac6f
PKG_VERSION:=1.8.0.20261129
PKG_SOURCE:=$(PKG_NAME)-$(PKG_VERSION).tar.xz
PKG_RELEASE:=1

PKG_SOURCE_PROTO:=git
PKG_SOURCE_URL:=https://github.com/JuliusBairaktaris/sqm-scripts.git
PKG_MIRROR_HASH:=371c23946b8b58166813101f03622c0749a024352ca0c737e664498b2071fa80

PKG_MAINTAINER:=Toke Høiland-Jørgensen <toke@toke.dk>
PKG_LICENSE:=GPL-2.0-only

include $(INCLUDE_DIR)/package.mk

define Package/sqm-scripts
  SECTION:=net
  CATEGORY:=Base system
  DEPENDS:=+tc +ip +devlink +kmod-sched-core +kmod-sched-cake +kmod-ifb +nftables \
	+TARGET_qualcommax:kmod-sched-flower +TARGET_qualcommax:kmod-sched-mqprio
  TITLE:=SQM Scripts (QoS)
  PKGARCH:=all
endef

define Package/sqm-scripts/description
 A set of scripts that does simple SQM configuration.
endef

define Package/sqm-scripts/conffiles
/etc/config/sqm
/etc/sqm/sqm.conf
endef

define Package/sqm-scripts/install
	$(MAKE) -C $(PKG_BUILD_DIR) DESTDIR=$(1) PLATFORM=openwrt install
	cd $(1)/usr/lib/sqm && sha256sum -c $(CURDIR)/profiles.sha256
endef

$(eval $(call BuildPackage,sqm-scripts))
