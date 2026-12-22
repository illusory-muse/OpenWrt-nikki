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
- EasyTier and Tailscale plugin libraries are not built: no
  `--easytier` anywhere, no Go toolchain is offered to the build (the
  tsnet build script then refuses and the core builds without it),
  and `cargo xtask dist` is avoided because it requires the Tailscale
  library. Profiles using `easytier`/`tailscale` outbound types will
  not work with this build.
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
- The upstream mihomo `dependabot` workflow is removed; concord pin
  bumps are manual (edit `concord/Makefile`, rebuild, re-verify).

## Runtime adaptation

- `nikki.init`: `PROG=/usr/bin/concord`; start is
  `exec concord run -d $RUN_DIR` (reads `$RUN_DIR/config.yaml`,
  re-reads on SIGHUP, so fast-reload and the pidfile reach the core
  itself); profile test is `concord -t -c "$RUN_PROFILE_PATH"`.
  Concord's `-t` exits non-zero only on hard errors — unsupported
  entries are warnings in the core log and are parked, not fatal.
- The seven Go runtime environment variables are gone. `GOMAXPROCS`
  maps to `TOKIO_WORKER_THREADS` (new UCI option
  `env_tokio_worker_threads`, old option still read as fallback);
  `GOMEMLIMIT` is *not* mapped to `--memory-limit` (different
  semantics: a watchdog that closes connections, not a GC target).
- Dashboard: concord serves a dashboard already on disk but never
  downloads one and has no controller-TLS listener, so
  `external-ui-url`, `external-controller-tls` and the `tls.*` block
  are no longer emitted by the mixin, are stripped from the merged
  profile, and their LuCI options plus the "Update Dashboard" button
  are removed. "Open Dashboard" stays (plain HTTP controller).
- TUN: the mixin always emits `auto-route: false` and
  `auto-detect-interface: false`. Concord defaults both to true
  (mihomo: false); nikki owns routing, and without this the core
  would take over routing even with transparent proxy off.
- Two upstream bugs fixed on the way, named here so the next merge
  notices: sniffer per-protocol `port` → `ports`, rule-provider
  `size_limit` → `size-limit` (both keys were silently ignored
  before, by mihomo and concord alike).
- `keep.d` preserves concord's `selected.bin` / `fake-ip.cache`
  instead of mihomo's `cache.db`.
- rpcd core version is `concord --version`; the LuCI display is
  unchanged. Subscription user-agent values (`clash`, `clash.meta`,
  `mihomo`) are deliberately kept: providers key on them.
