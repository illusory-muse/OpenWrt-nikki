#!/bin/sh

# Nikki's feed

# check env
if [[ ! -x "/bin/opkg" && ! -x "/usr/bin/apk" || ! -x "/sbin/fw4" ]]; then
	echo "only supports OpenWrt build with firewall4!"
	exit 1
fi

# include openwrt_release
. /etc/openwrt_release

# get branch/arch
arch="$DISTRIB_ARCH"
branch=
case "$DISTRIB_RELEASE" in
	*"24.10"*)
		branch="openwrt-24.10"
		;;
	*"25.12"*)
		branch="openwrt-25.12"
		;;
	"SNAPSHOT")
		branch="SNAPSHOT"
		;;
	*)
		echo "unsupported release: $DISTRIB_RELEASE"
		exit 1
		;;
esac

# feed url
repository_url="https://illusory-muse.github.io/OpenWrt-nikki"
feed_url="$repository_url/$branch/$arch/nikki"

if [ -x "/bin/opkg" ]; then
	# add key
	echo "add key"
	key_build_pub_file="key-build.pub"
	# signing is optional in this fork; only add a key if one is published
	if wget -q -O "$key_build_pub_file" "$repository_url/key-build.pub" && [ -s "$key_build_pub_file" ]; then
		opkg-key add "$key_build_pub_file"
	fi
	rm -f "$key_build_pub_file"
	# add feed
	echo "add feed"
	if grep -q nikki /etc/opkg/customfeeds.conf; then
		sed -i '/nikki/d' /etc/opkg/customfeeds.conf
	fi
	echo "src/gz nikki $feed_url" >> /etc/opkg/customfeeds.conf
	# update feeds
	echo "update feeds"
	if ! opkg update; then
		echo "opkg update failed: the feed may be published unsigned and signature checking is enabled." >&2
		echo "Use install.sh instead: wget -O - https://github.com/illusory-muse/OpenWrt-nikki/raw/refs/heads/concord/install.sh | ash" >&2
		exit 1
	fi
elif [ -x "/usr/bin/apk" ]; then
	# add key
	echo "add key"
	wget -q -O "/etc/apk/keys/nikki.pem" "$repository_url/public-key.pem" || rm -f "/etc/apk/keys/nikki.pem"
	# add feed
	echo "add feed"
	if grep -q nikki /etc/apk/repositories.d/customfeeds.list; then
		sed -i '/nikki/d' /etc/apk/repositories.d/customfeeds.list
	fi
	echo "$feed_url/packages.adb" >> /etc/apk/repositories.d/customfeeds.list
	# update feeds
	echo "update feeds"
	if ! apk update; then
		echo "apk update failed: the feed may be published unsigned and apk does not trust its index." >&2
		echo "Use install.sh instead: wget -O - https://github.com/illusory-muse/OpenWrt-nikki/raw/refs/heads/concord/install.sh | ash" >&2
		exit 1
	fi
fi

echo "success"
