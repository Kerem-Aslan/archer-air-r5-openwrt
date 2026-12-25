#
# DNS over HTTPS for the clients of the R5, as a router or a bridged access
# point: https-dns-proxy, and plain DNS (port 53) from clients is handed to it.
#

include $(TOPDIR)/rules.mk

PKG_NAME:=ap-doh
PKG_VERSION:=4
PKG_RELEASE:=1
PKG_LICENSE:=GPL-2.0-only

include $(INCLUDE_DIR)/package.mk

define Package/ap-doh
  SECTION:=net
  CATEGORY:=Network
  TITLE:=Redirect plain DNS of clients to a local DoH proxy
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
	$(INSTALL_DATA) ./files/ap-doh.hotplug $(1)/etc/hotplug.d/iface/95-ap-doh
endef

$(eval $(call BuildPackage,ap-doh))
