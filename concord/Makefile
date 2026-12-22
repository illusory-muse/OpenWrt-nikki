include $(TOPDIR)/rules.mk

PKG_NAME:=concord
# Pinned concord release. The core binary is compiled from this exact
# source by this repository's CI (see docs/upstream-divergence.md);
# it is never the concord project's official prebuilt binary.
CONCORD_VERSION:=0.1.1+3
CONCORD_COMMIT:=fcd534e14290150415c52bff02509ad330499105
PKG_VERSION:=0.1.1
PKG_RELEASE:=3

PKG_LICENSE:=GPL-3.0-or-later
PKG_MAINTAINER:=illusory-muse

# Two ways the self-compiled core reaches this package:
#  1. files/concord present (CI injects the binary it just compiled
#     from CONCORD_COMMIT, or a firmware builder drops in their own
#     build of the same source);
#  2. otherwise the tarball this repository's release workflow built
#     from the same pinned source is downloaded. PKG_HASH is "skip"
#     because a Rust release build is not bit-reproducible across
#     runners; the release also publishes SHA256SUMS for the asset.
CONCORD_LOCAL_CORE:=$(wildcard $(CURDIR)/files/concord)
ifeq ($(CONCORD_LOCAL_CORE),)
  PKG_SOURCE:=concord-$(PKG_VERSION)-aarch64-unknown-linux-musl.tar.gz
  PKG_SOURCE_URL:=https://github.com/illusory-muse/OpenWrt-nikki/releases/download/concord-core-v$(CONCORD_VERSION)
  PKG_HASH:=skip
endif

include $(INCLUDE_DIR)/package.mk

define Package/concord
  SECTION:=net
  CATEGORY:=Network
  TITLE:=Concord proxy core (Rust, Mihomo-compatible profiles).
  URL:=https://github.com/concord-net/concord
  DEPENDS:=@aarch64 +ca-bundle +ip-full +kmod-inet-diag +kmod-tun
endef

define Package/concord/description
  Concord is a Rust proxy core reading Clash/Mihomo-style profiles.
  This package ships a static aarch64 musl build compiled by this
  repository's CI from the pinned concord source, without the
  EasyTier/Tailscale plugin libraries.
endef

define Build/Prepare
	mkdir -p $(PKG_BUILD_DIR)
ifneq ($(CONCORD_LOCAL_CORE),)
	$(CP) $(CURDIR)/files/concord $(PKG_BUILD_DIR)/concord
else
	$(TAR) -xzf $(DL_DIR)/$(PKG_SOURCE) -C $(PKG_BUILD_DIR)
endif
	chmod +x $(PKG_BUILD_DIR)/concord
endef

define Build/Compile
endef

define Package/concord/install
	$(INSTALL_DIR) $(1)/usr/bin
	$(INSTALL_BIN) $(PKG_BUILD_DIR)/concord $(1)/usr/bin/concord
endef

$(eval $(call BuildPackage,concord))
