#
# DNS over HTTPS for a bridged access point: https-dns-proxy on the R5, and
# plain DNS (port 53) from clients bridged through the R5 is handed to it.
#

include $(TOPDIR)/rules.mk

PKG_NAME:=ap-doh
PKG_VERSION:=3
PKG_RELEASE:=1
PKG_LICENSE:=GPL-2.0-only

include $(INCLUDE_DIR)/package.mk

define Package/ap-doh
  SECTION:=net
  CATEGORY:=Network
  TITLE:=Redirect bridged plain DNS to a local DoH proxy
  DEPENDS:=+https-dns-proxy +dnsmasq +curl +nftables +kmod-nft-nat +kmod-nft-bridge
  PKGARCH:=all
endef

define Package/ap-doh/conffiles
/etc/config/ap-doh
/etc/ap-doh/allow.txt
endef

define Build/Compile
endef

define Package/ap-doh/install
	$(INSTALL_DIR) $(1)/etc/init.d $(1)/etc/config $(1)/etc/uci-defaults $(1)/etc/hotplug.d/iface \
		$(1)/etc/ap-doh $(1)/usr/sbin
	$(INSTALL_BIN) ./files/ap-doh.init $(1)/etc/init.d/ap-doh
	$(INSTALL_BIN) ./files/ap-doh-cache.init $(1)/etc/init.d/ap-doh-cache
	$(INSTALL_BIN) ./files/ap-doh-blocklist.sh $(1)/usr/sbin/ap-doh-blocklist
	$(INSTALL_DATA) ./files/allow.txt $(1)/etc/ap-doh/allow.txt
	$(INSTALL_CONF) ./files/ap-doh.config $(1)/etc/config/ap-doh
	$(INSTALL_BIN) ./files/ap-doh.uci-defaults $(1)/etc/uci-defaults/95-ap-doh
	$(INSTALL_BIN) ./files/ap-doh-dnsmasq.uci-defaults $(1)/etc/uci-defaults/96-ap-doh-dnsmasq
	$(INSTALL_DATA) ./files/ap-doh.hotplug $(1)/etc/hotplug.d/iface/95-ap-doh
endef

$(eval $(call BuildPackage,ap-doh))
