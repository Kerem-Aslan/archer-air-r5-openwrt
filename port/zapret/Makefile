#
# zapret (nfqws) for the Archer Air R5 used as a bridged access point.
# Upstream: https://github.com/bol-van/zapret (MIT). Only nfqws, mdig, ip2net,
# the fake payloads and blockcheck.sh are installed; the firewall integration
# is replaced by /etc/init.d/zapret-ap, which queues bridged traffic.
#

include $(TOPDIR)/rules.mk

PKG_NAME:=zapret-ap
PKG_VERSION:=2026.11.13
PKG_RELEASE:=1

PKG_SOURCE_PROTO:=git
PKG_SOURCE_URL:=https://github.com/bol-van/zapret.git
PKG_SOURCE_VERSION:=1e1d1e24c2ad5f9def2825e2eac7a89979a8a023
PKG_SOURCE_DATE:=2026-11-13
PKG_MIRROR_HASH:=skip

PKG_LICENSE:=MIT
PKG_BUILD_DEPENDS:=libcap
PKG_LICENSE_FILES:=docs/LICENSE.txt

include $(INCLUDE_DIR)/package.mk

define Package/zapret-ap
  SECTION:=net
  CATEGORY:=Network
  TITLE:=zapret nfqws DPI bypass for a bridged access point
  URL:=https://github.com/bol-van/zapret
  DEPENDS:=+nftables +kmod-nft-queue +kmod-nft-bridge +kmod-nfnetlink-queue \
	+libnetfilter-queue +libnfnetlink +libmnl +zlib +curl
endef

define Package/zapret-ap/description
  nfqws from zapret with an init script that sends the first packets of
  bridged (Wi-Fi <-> LAN) connections to nfqws. For devices without a
  router role; on NSS it delays ECM acceleration so nfqws sees those packets.
endef

define Package/zapret-ap/conffiles
/etc/config/zapret-ap
/etc/zapret-ap/hosts-user.txt
/etc/zapret-ap/hosts-exclude.txt
/etc/zapret-ap/hosts-auto.txt
endef

ZMAKE = $(MAKE) $(TARGET_CONFIGURE_OPTS) \
	CFLAGS="$(TARGET_CFLAGS) $(TARGET_CPPFLAGS) -std=gnu99" \
	LDFLAGS="$(TARGET_LDFLAGS)"

define Build/Compile
	rm -f $(PKG_BUILD_DIR)/nfq/nfqws $(PKG_BUILD_DIR)/mdig/mdig $(PKG_BUILD_DIR)/ip2net/ip2net
	$(ZMAKE) -C $(PKG_BUILD_DIR)/nfq
	$(ZMAKE) -C $(PKG_BUILD_DIR)/mdig
	$(ZMAKE) -C $(PKG_BUILD_DIR)/ip2net
endef

Z:=/opt/zapret

define Package/zapret-ap/install
	$(INSTALL_DIR) $(1)$(Z)/nfq $(1)$(Z)/mdig $(1)$(Z)/ip2net $(1)$(Z)/common $(1)$(Z)/files $(1)$(Z)/ipset
	$(INSTALL_BIN) $(PKG_BUILD_DIR)/nfq/nfqws $(1)$(Z)/nfq/
	$(INSTALL_BIN) $(PKG_BUILD_DIR)/mdig/mdig $(1)$(Z)/mdig/
	$(INSTALL_BIN) $(PKG_BUILD_DIR)/ip2net/ip2net $(1)$(Z)/ip2net/
	$(CP) $(PKG_BUILD_DIR)/common/* $(1)$(Z)/common/
	$(CP) $(PKG_BUILD_DIR)/files/fake $(1)$(Z)/files/
	$(CP) $(PKG_BUILD_DIR)/ipset/* $(1)$(Z)/ipset/
	$(INSTALL_BIN) $(PKG_BUILD_DIR)/blockcheck.sh $(1)$(Z)/
	$(INSTALL_DATA) $(PKG_BUILD_DIR)/docs/LICENSE.txt $(1)$(Z)/
	$(INSTALL_DIR) $(1)/etc/init.d $(1)/etc/config $(1)/etc/zapret-ap $(1)/etc/uci-defaults
	$(INSTALL_BIN) ./files/zapret-ap.init $(1)/etc/init.d/zapret-ap
	$(INSTALL_BIN) ./files/zapret-ap-l2.init $(1)/etc/init.d/zapret-ap-l2
	$(INSTALL_CONF) ./files/zapret-ap.config $(1)/etc/config/zapret-ap
	$(INSTALL_DATA) ./files/hosts-user.txt $(1)/etc/zapret-ap/hosts-user.txt
	$(INSTALL_DATA) ./files/hosts-exclude.txt $(1)/etc/zapret-ap/hosts-exclude.txt
	touch $(1)/etc/zapret-ap/hosts-auto.txt
	$(INSTALL_BIN) ./files/zapret-ap.uci-defaults $(1)/etc/uci-defaults/95-zapret-ap
endef

$(eval $(call BuildPackage,zapret-ap))
