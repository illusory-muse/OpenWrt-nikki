# Upstream divergence

This fork tracks [nikkinikki-org/OpenWrt-nikki](https://github.com/nikkinikki-org/OpenWrt-nikki)
closely so upstream updates merge cleanly. `main` stays identical to
upstream; every change below lives on the `concord` branch. Upstream
updates are merged into `concord`.

The single architectural divergence: **the Mihomo core is replaced by
[concord](https://github.com/concord-net/concord)**, a Rust core that
reads the same Clash/Mihomo-style profiles. Everything else — the LuCI
panel, native options, defaults, transparent-proxy modes
(redirect/TPROXY/TUN), subscription vs. hand-written profiles,
rule-set vs. geo — is upstream behavior, unchanged. Only what concord
cannot do, or does differently, is adapted, item by item:

## Core package

- `mihomo-meta` / `mihomo-alpha` are removed; a single `concord`
  package provides `/usr/bin/concord` (it does not masquerade as
  `/usr/bin/mihomo`). `nikki` depends on `+concord` instead of the
  virtual `+mihomo`.
- The core is **compiled from pinned concord source by this
  repository's CI** (`CONCORD_VERSION` / `CONCORD_COMMIT` in
  `concord/Makefile`), never the concord project's official prebuilt
  binary. Build route: Rust toolchain as pinned by concord's
  `rust-toolchain.toml`, musl-cross aarch64 toolchain (hash-checked),
  `cargo build --release --locked -p concord-desktop --target
  aarch64-unknown-linux-musl --features jemalloc`
  (`.github/ci/build-core.sh`, the same script locally and in CI).
  OpenWrt's own `rust/host` is far older than concord requires, so the
  core is compiled once in CI and injected into the SDK packaging
  jobs; a firmware builder compiling the feed without CI gets the
  same self-compiled build from this repository's
  `concord-core-v<version>` release (see `concord/Makefile`).
- No plugin libraries are built. At the current pin concord has
  dropped the EasyTier and Go tsnet plugins entirely: Tailscale is a
  Rust node inside the core (`mesh.tailscale`, default off, requires
  `enable: true`), linked unconditionally with no feature gate, so it
  cannot be compiled out without patching the core — this fork does
  not add gates (see below). `cargo xtask dist` is still avoided; the
  core is built directly with cargo, no Go toolchain offered.
- Linking is fully static musl. Upstream concord disables
  `crt-static` only so the binary can `dlopen` the plugin libraries;
  without plugins, static is the better fit for OpenWrt (no libc
  dependency). `jemalloc` is kept: it is upstream's choice for musl
  builds and ships low-RSS defaults.
- Concord has almost no feature gates (script engine, server inbounds,
  all protocols are unconditional), and this fork does not add any:
  staying mergeable with both upstreams matters more than the last
  megabytes.

## Package matrix

- Same output types as upstream: per arch×branch package sets
  (`nikki_<arch>-<branch>.tar.gz`), feed layout
  `public/<branch>/<arch>/nikki`, branches `openwrt-24.10`,
  `openwrt-25.12`, `SNAPSHOT`, built with `openwrt/gh-action-sdk`,
  `FEEDNAME=nikki`.
- Architectures are the arm64 tiers of the upstream matrix only:
  `aarch64_cortex-a53`, `aarch64_cortex-a72`, `aarch64_cortex-a76`,
  `aarch64_generic`. The core is aarch64-only.
- Package signing keys and the Cloudflare Pages feed deploy need
  credentials this fork does not have, so they are optional: with the
  secrets set they behave as upstream; without them the feed is
  published unsigned on GitHub Pages
  (`https://illusory-muse.github.io/OpenWrt-nikki`). Nothing is faked.
  An unsigned feed is not usable through `feed.sh`: opkg enables
  `check_signature` and apk rejects indexes without a trusted key, so
  `feed.sh` now reports the failed update and points at `install.sh`,
  which installs the unsigned packages directly (`apk` already passes
  `--allow-untrusted`). Set `KEY_BUILD`, `PRIVATE_KEY`, `KEY_BUILD_PUB`
  and `PUBLIC_KEY` to make the feed itself usable.
- Releases are produced by `release-packages.yml`. The fork's default
  branch is `concord`, so its Run workflow entry is listed directly in
  the GitHub UI; `gh workflow run release-packages.yml --ref concord`
  and pushing a `v*` tag on a `concord` commit work as well. The core
  tarball release
  (`concord-core-v<version>`, the fallback source in `concord/Makefile`)
  is now created on both triggers, and its file name follows
  `PKG_VERSION` in `concord/Makefile` instead of being hardcoded.
- The fork bumps `PKG_RELEASE` (currently `nikki` 2026.12.12-r3 and
  `luci-app-nikki` 1.27.0-r3). Upstream's versions are kept in
  `PKG_VERSION`, so without the release bump opkg/apk would treat the
  fork's packages as already installed on a router coming from upstream
  and leave the mihomo init script and LuCI panel in place.
- The upstream mihomo `dependabot` workflow is removed; concord pin
  bumps are manual (edit `concord/Makefile`, rebuild, re-verify).

## Runtime adaptation

- `nikki.init`: `PROG=/usr/bin/concord`; start is
  `exec concord run -d $RUN_DIR` (reads `$RUN_DIR/config.yaml`,
  re-reads on SIGHUP, so fast-reload and the pidfile reach the core
  itself); profile test is `concord -t -c "$RUN_PROFILE_PATH"`.
  Concord's `-t` exits non-zero only on hard errors — unsupported
  entries are warnings in the core log and are parked, not fatal.
  `-t` runs without a home directory, so it cannot check the
  home-dependent constraints (external-ui / external-ui-name
  confinement, provider paths outside `/etc/nikki/run` or through
  symlinks, route-address-set references, MITM modules); a profile that
  passes `-t` but is rejected when applied makes `concord run` keep
  running on its built-in refuse-all profile (no listeners, no TUN, no
  API) instead of exiting. After starting the instance,
  `service_started` therefore waits up to 30 seconds for concord's
  `[INFO] started` line in the new part of the core log, logs the
  core's rejection reason, and `procd_kill`s the instance (clearing the
  started flag, without installing the hijack) if the fallback message
  appears. A slow start without the fallback message only logs a
  warning and lets the service continue, so weak CPUs loading large
  profiles are not killed by mistake. The TUN timeout path also
  stops the instance now instead of leaving a core running without its
  device. A bad profile on a SIGHUP reload keeps the old config and
  logs an error (concord behavior), so only the initial start needs
  this.
- The seven Go runtime environment variables are gone. `GOMAXPROCS`
  maps to `TOKIO_WORKER_THREADS` (new UCI option
  `env_tokio_worker_threads`; `migrate.sh` copies an existing
  `env_go_max_procs` over and deletes the obsolete procd/mixin keys on
  upgrade); `GOMEMLIMIT` is *not* mapped to `--memory-limit` (different
  semantics: a watchdog that closes connections, not a GC target).
  `SAFE_PATHS` is dropped: concord refuses provider paths outside its
  home instead of allowing listed ones, and the start health check
  above makes such a rejection visible and stops the service.
- Dashboard: concord serves a dashboard from disk but never downloads
  one and has no controller-TLS listener. The LuCI UI Path / UI Name /
  UI Url options and the "Update Dashboard" / "Open Dashboard" buttons
  are upstream's, unchanged; the download mihomo did on
  `POST /upgrade/ui` is implemented by nikki instead
  (`scripts/update_dashboard.sh`, via the `update_dashboard` init
  command and rpcd method): it fetches `ui_url` (zip or tar.gz) into
  `/tmp`, validates `index.html` and rejects symlinks, then swaps it
  into `/etc/nikki/run/<ui_path>[/<ui_name>]`, keeping the previous
  dashboard on any failure. `external-ui-url` is not emitted to the
  core (concord ignores it); `external-controller-tls` and the
  `tls.*` block are stripped from the merged profile and their LuCI
  options stay removed, because concord has no controller-TLS
  listener to configure. `ui_path` and `ui_name` are validated in
  LuCI and filtered in `mixin.uc` so an absolute path, `..` or the
  run directory itself cannot be emitted.
- TUN: the mixin always emits `auto-route: false` and
  `auto-detect-interface: false`. Concord defaults both to true
  (mihomo: false); nikki owns routing, and without this the core
  would take over routing even with transparent proxy off. Concord has
  a single TUN stack and only reads GEOIP from the mmdb, so the LuCI
  TUN Stack, GeoIP Format (DAT/MMDB), GeoData Loader and GeoIP(DAT) Url
  fields are removed, and the mixin stops emitting `tun.stack`,
  `geodata-mode`, `geodata-loader` and `geox-url.geoip`; the mmdb,
  GeoSite and ASN URLs and geo auto-update still work.
- Two upstream bugs fixed on the way, named here so the next merge
  notices: sniffer per-protocol `port` → `ports`, rule-provider
  `size_limit` → `size-limit` (both keys were silently ignored
  before, by mihomo and concord alike).
- `keep.d` preserves concord's `selected.bin`, `fake-ip.cache` and
  `fake-ip6.cache` instead of mihomo's `cache.db`, and adds concord's
  HTTP provider caches (`run/rules/`, `run/proxies/`,
  `run/rule-set-cache/`, `run/etag-cache/`); `run/providers/rule|proxy`
  still covers uploaded file providers.
- rpcd core version is `concord --version`; the LuCI display is
  unchanged. Subscription user-agent values (`clash`, `clash.meta`,
  `mihomo`) are deliberately kept: providers key on them.
- `uninstall.sh` removes `concord` and any legacy `mihomo-meta` /
  `mihomo-alpha` packages left by an upstream install.
