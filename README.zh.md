![GitHub License](https://img.shields.io/github/license/nikkinikki-org/OpenWrt-nikki?style=for-the-badge&logo=github) ![GitHub Tag](https://img.shields.io/github/v/release/nikkinikki-org/OpenWrt-nikki?style=for-the-badge&logo=github) ![GitHub Downloads (all assets, all releases)](https://img.shields.io/github/downloads/nikkinikki-org/OpenWrt-nikki/total?style=for-the-badge&logo=github) ![GitHub Repo stars](https://img.shields.io/github/stars/nikkinikki-org/OpenWrt-nikki?style=for-the-badge&logo=github) [![Telegram](https://img.shields.io/badge/Telegram-gray?style=for-the-badge&logo=telegram)](https://t.me/nikkinikki_org)

中文 | [English](README.md)

# Nikki

在 OpenWrt 上使用 Concord 进行透明代理。

> 这是 [nikkinikki-org/OpenWrt-nikki](https://github.com/nikkinikki-org/OpenWrt-nikki)
> 的 fork 的 `concord` 分支：核心由 Mihomo 换成了
> [concord](https://github.com/concord-net/concord)（读取相同配置的 Rust
> 核心），由本仓库 CI 从固定源码编译（不使用官方预编译二进制），不包含
> EasyTier/Tailscale 插件。`main` 与上游保持一致，所有差异见
> [docs/upstream-divergence.md](docs/upstream-divergence.md)。软件包仅适用于
> arm64 OpenWrt 路由器（`aarch64_cortex-a53`/`a72`/`a76`/`aarch64_generic` ×
> 24.10/25.12/SNAPSHOT）。

## 环境要求

- OpenWrt >= 24.10
- Linux Kernel >= 5.13
- firewall4

## 功能

- 透明代理 (Redirect/TPROXY/TUN, IPv4 和/或 IPv6)
- 访问控制
- 配置文件混入
- 配置文件编辑器
- 定时重启

## 安装和更新

### A. 从软件源安装（推荐）

1. 添加源

```shell
# 只需运行一次
wget -O - https://github.com/illusory-muse/OpenWrt-nikki/raw/refs/heads/concord/feed.sh | ash
```

2. 安装

```shell
# 你可以从 shell 执行命令安装或者从 LuCI 的`软件包`菜单安装
# for opkg
opkg install nikki
opkg install luci-app-nikki
opkg install luci-i18n-nikki-zh-cn
# for apk
apk add nikki
apk add luci-app-nikki
apk add luci-i18n-nikki-zh-cn
```

### B. 从发行版安装

```shell
wget -O - https://github.com/illusory-muse/OpenWrt-nikki/raw/refs/heads/concord/install.sh | ash
```

> 注意：只有在仓库配置了签名 secrets、软件源已签名时 A 方案才可用。未签名
> 的软件源会被默认的 opkg（`check_signature`）和 apk 拒绝；此时请使用 B
> 方案，它直接安装未签名的软件包。

## 卸载并重置

```shell
wget -O - https://github.com/illusory-muse/OpenWrt-nikki/raw/refs/heads/concord/uninstall.sh | ash
```

## 如何使用

查看 [Wiki](https://github.com/nikkinikki-org/OpenWrt-nikki/wiki)

### 面板

在 LuCI 里设置 UI Url（默认 zashboard），点击“更新面板”，nikki 会把面板
下载到 `/etc/nikki/run/ui`（设置了 `UI Name` 时为
`/etc/nikki/run/ui/<name>/`），concord 从磁盘提供面板文件；concord 本身
不会下载面板。

## 如何工作

1. 混入并更新配置文件。
2. 启动 Concord。
3. 设置定时重启。
4. 配置 IP 规则/路由。
5. 生成防火墙配置并应用。

注意上述步骤可能因配置而变动。

## 编译

```shell
# 添加源
echo "src-git nikki https://github.com/illusory-muse/OpenWrt-nikki.git;concord" >> "feeds.conf.default"
# 更新并安装源
./scripts/feeds update -a
./scripts/feeds install -a
# 编译
make package/luci-app-nikki/compile
```

编译结果可以在`bin/packages/your_architecture/nikki`内找到。

## 依赖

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

## 贡献者

[![贡献者](https://contrib.rocks/image?repo=nikkinikki-org/OpenWrt-nikki)](https://github.com/nikkinikki-org/OpenWrt-nikki/graphs/contributors)

## 特别感谢

- [@ApoisL](https://github.com/apoiston)
- [@xishang0128](https://github.com/xishang0128)
