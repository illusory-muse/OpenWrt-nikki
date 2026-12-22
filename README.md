![GitHub License](https://img.shields.io/github/license/nikkinikki-org/OpenWrt-nikki?style=for-the-badge&logo=github) ![GitHub Tag](https://img.shields.io/github/v/release/nikkinikki-org/OpenWrt-nikki?style=for-the-badge&logo=github) ![GitHub Downloads (all assets, all releases)](https://img.shields.io/github/downloads/nikkinikki-org/OpenWrt-nikki/total?style=for-the-badge&logo=github) ![GitHub Repo stars](https://img.shields.io/github/stars/nikkinikki-org/OpenWrt-nikki?style=for-the-badge&logo=github) [![Telegram](https://img.shields.io/badge/Telegram-gray?style=for-the-badge&logo=telegram)](https://t.me/nikkinikki_org)

English | [中文](README.zh.md)

# Nikki

Transparent Proxy with Concord on OpenWrt.

> This is the `concord` branch of a fork of
> [nikkinikki-org/OpenWrt-nikki](https://github.com/nikkinikki-org/OpenWrt-nikki):
> the Mihomo core is replaced by [concord](https://github.com/concord-net/concord),
> a Rust core reading the same profiles, compiled from pinned source
> by this repository's CI (never the official prebuilt binary),
> without the EasyTier/Tailscale plugins. `main` tracks upstream
> unchanged; every difference is listed in
> [docs/upstream-divergence.md](docs/upstream-divergence.md).
> Packages are built for arm64 OpenWrt routers
> (`aarch64_cortex-a53`/`a72`/`a76`/`aarch64_generic` ×
> 24.10/25.12/SNAPSHOT).

## Prerequisites

- OpenWrt >= 24.10
- Linux Kernel >= 5.13
- firewall4

## Feature

- Transparent Proxy (Redirect/TPROXY/TUN, IPv4 and/or IPv6)
- Access Control
- Profile Mixin
- Profile Editor
- Scheduled Restart

## Install & Update

### A. Install From Feed (Recommended)

1. Add Feed

```shell
# only needs to be run once
wget -O - https://github.com/illusory-muse/OpenWrt-nikki/raw/refs/heads/concord/feed.sh | ash
```

2. Install

```shell
# you can install from shell or `Software` menu in LuCI
# for opkg
opkg install nikki
opkg install luci-app-nikki
opkg install luci-i18n-nikki-zh-cn
# for apk
apk add nikki
apk add luci-app-nikki
apk add luci-i18n-nikki-zh-cn
```

### B. Install From Release

```shell
wget -O - https://github.com/illusory-muse/OpenWrt-nikki/raw/refs/heads/concord/install.sh | ash
```

> Note: A only works while the feed is signed (the repository's signing
> secrets are configured). Without signing secrets the feed is
> published unsigned, which default opkg (`check_signature`) and apk
> reject; use B, which installs the unsigned packages directly.

## Uninstall & Reset

```shell
wget -O - https://github.com/illusory-muse/OpenWrt-nikki/raw/refs/heads/concord/uninstall.sh | ash
```

## How To Use

See [Wiki](https://github.com/nikkinikki-org/OpenWrt-nikki/wiki)

### Dashboard

concord serves a dashboard from disk but never downloads one. "Open
Dashboard" reads `/etc/nikki/run/ui`; unpack a dashboard's static build
(e.g. zashboard or metacubexd) there, or into
`/etc/nikki/run/ui/<name>/` when UI Name is set to `<name>`.

## How does it work

1. Mixin and Update profile.
2. Run concord.
3. Set scheduled restart.
4. Set ip rule/route
5. Generate nftables and apply it.

Note that the steps above may change base on config.

## Compilation

```shell
# add feed
echo "src-git nikki https://github.com/illusory-muse/OpenWrt-nikki.git;concord" >> "feeds.conf.default"
# update & install feeds
./scripts/feeds update -a
./scripts/feeds install -a
# make package
make package/luci-app-nikki/compile
```

The package files will be found under `bin/packages/your_architecture/nikki`.

The `concord` core package does not compile Rust inside the SDK
(OpenWrt's `rust/host` is older than concord requires). It uses
`concord/files/concord` if present — CI injects the binary it just
compiled from the pinned source there — and otherwise downloads the
same self-compiled build from this repository's
`concord-core-v<version>` release. To reproduce the core build
yourself: check out concord at the commit pinned in
`concord/Makefile` and run `.github/ci/build-core.sh <src> <out>`.

## Dependencies

- ca-bundle
- curl
- yq
- firewall4
- ip-full
- kmod-inet-diag
- kmod-nft-socket
- kmod-nft-tproxy
- kmod-tun
- kmod-dummy

## Contributors

[![Contributors](https://contrib.rocks/image?repo=nikkinikki-org/OpenWrt-nikki)](https://github.com/nikkinikki-org/OpenWrt-nikki/graphs/contributors)

## Special Thanks

- [@ApoisL](https://github.com/apoiston)
- [@xishang0128](https://github.com/xishang0128)
