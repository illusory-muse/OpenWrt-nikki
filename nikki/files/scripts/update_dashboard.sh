#!/bin/sh
# Download the dashboard configured in UCI (nikki.mixin.ui_url) and
# install it under the core home directory, where concord serves it.
# concord itself never downloads a dashboard (external-ui-url is
# ignored), so nikki does it here, like mihomo did on /upgrade/ui.
#
# Safety on small-overlay routers: download and unpack in /tmp (RAM),
# validate the result, and only then swap it into place, keeping the
# previous dashboard until the new one is in. Any failure leaves the
# existing dashboard untouched.

RUN_DIR="/etc/nikki/run"
TMP_BASE="/tmp/nikki-dashboard"

log() {
	echo "[nikki] $1"
}

fail() {
	log "Update dashboard failed: $1"
	rm -rf "$TMP_BASE"
	exit 1
}

ui_url=$(uci -q get nikki.mixin.ui_url)
ui_path=$(uci -q get nikki.mixin.ui_path)
ui_name=$(uci -q get nikki.mixin.ui_name)

[ -n "$ui_url" ] || fail "UI Url is not configured."
case "$ui_url" in
	http://*|https://*) ;;
	*) fail "UI Url must be an http(s) URL." ;;
esac

# Resolve the target directory with the same confinement rules the
# mixin applies to external-ui / external-ui-name: inside the core
# home, never the home itself, no ".." escapes.
[ -n "$ui_path" ] || ui_path="ui"
case "$ui_path" in
	"$RUN_DIR"/*) ui_rel=${ui_path#"$RUN_DIR"/} ;;
	/*) fail "UI Path must stay inside $RUN_DIR." ;;
	*) ui_rel=$ui_path ;;
esac
case "/$ui_rel/" in
	*/../*) fail "UI Path must stay inside $RUN_DIR." ;;
esac
[ -n "$ui_rel" ] && [ "$ui_rel" != "." ] || fail "UI Path must be a subdirectory of $RUN_DIR."
target="$RUN_DIR/$ui_rel"
if [ -n "$ui_name" ]; then
	case "$ui_name" in
		/*) fail "UI Name must be a relative path." ;;
	esac
	case "/$ui_name/" in
		*/../*) fail "UI Name must stay inside the UI directory." ;;
	esac
	target="$target/$ui_name"
fi

rm -rf "$TMP_BASE"
mkdir -p "$TMP_BASE/unpack" || fail "cannot create $TMP_BASE."

archive="$TMP_BASE/dashboard.archive"
log "Download dashboard: $ui_url"
curl -s -f -m 300 --connect-timeout 15 --retry 3 -L -o "$archive" "$ui_url" \
	|| fail "download failed."

# Unpack by content, not by URL suffix: dashboards ship as zip
# (zashboard/metacubexd gh-pages) or tar.gz.
if head -c 2 "$archive" | grep -q '^PK'; then
	command -v unzip > /dev/null 2>&1 || fail "unzip is not available on this firmware."
	unzip -q -o "$archive" -d "$TMP_BASE/unpack" || fail "unzip failed."
elif head -c 3 "$archive" | od -An -tx1 | grep -q '1f 8b'; then
	tar -xzf "$archive" -C "$TMP_BASE/unpack" || fail "tar extraction failed."
else
	fail "downloaded file is neither zip nor tar.gz."
fi

# Reject anything that could escape the target: symlinks and entries
# unpacked outside the staging directory are not expected in a
# dashboard build.
if [ -n "$(find "$TMP_BASE/unpack" -type l -print 2>/dev/null | head -n 1)" ]; then
	fail "archive contains symlinks, refusing to install."
fi

# GitHub branch archives wrap everything in one top directory
# (e.g. zashboard-gh-pages/); unwrap a single top directory that
# holds index.html, otherwise require index.html at the root.
src="$TMP_BASE/unpack"
if [ ! -f "$src/index.html" ]; then
	set -- "$src"/*
	if [ "$#" -eq 1 ] && [ -d "$1" ] && [ -f "$1/index.html" ]; then
		src="$1"
	else
		fail "archive has no index.html at its root."
	fi
fi

# Swap into place: move the old dashboard aside, move the new one
# in, and roll back if the move fails.
mkdir -p "$(dirname "$target")" || fail "cannot create $(dirname "$target")."
backup=""
if [ -e "$target" ]; then
	backup="$target.old.$$"
	mv "$target" "$backup" || fail "cannot move the existing dashboard aside."
fi
if ! mv "$src" "$target"; then
	[ -n "$backup" ] && mv "$backup" "$target"
	fail "cannot install the new dashboard."
fi
[ -n "$backup" ] && rm -rf "$backup"
rm -rf "$TMP_BASE"
log "Dashboard updated: $target"
exit 0
