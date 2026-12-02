#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

VERSION="$(python3 -c "import re, pathlib; m=re.search(r'__version__\s*=\s*[\"\x27]([^\"\x27]+)[\"\x27]', pathlib.Path('splitroute_app/__init__.py').read_text()); print(m.group(1) if m else '1.0.0')")"
ARCH="$(dpkg --print-architecture 2>/dev/null || echo amd64)"

if ! command -v dpkg-deb >/dev/null 2>&1; then
  echo "Error: dpkg-deb is required to build packages." >&2
  exit 1
fi

echo "Building SplitRoute v${VERSION} (${ARCH})..."
mkdir -p "$ROOT/build" "$ROOT/dist"
go build -ldflags="-s -w" -o "$ROOT/build/splitroute-helper" ./cmd/splitroute-helper
go build -ldflags="-s -w" -o "$ROOT/build/splitroute-probe" ./cmd/splitroute-probe

STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT

PKG_ROOT="$STAGE/pkg"
install -d -m 755 \
  "$PKG_ROOT/DEBIAN" \
  "$PKG_ROOT/opt/splitroute/assets" \
  "$PKG_ROOT/opt/splitroute/build" \
  "$PKG_ROOT/usr/bin" \
  "$PKG_ROOT/usr/local/libexec" \
  "$PKG_ROOT/usr/share/applications" \
  "$PKG_ROOT/usr/share/icons/hicolor/scalable/apps"

cp -a "$ROOT/splitroute_app" "$PKG_ROOT/opt/splitroute/"
find "$PKG_ROOT/opt/splitroute/splitroute_app" -type d -name "__pycache__" -prune -exec rm -rf {} +
find "$PKG_ROOT/opt/splitroute/splitroute_app" -type f -name "*.py[co]" -delete
chmod -R a+rX "$PKG_ROOT/opt/splitroute/splitroute_app"

install -m 644 "$ROOT/assets/splitroute.svg" "$PKG_ROOT/opt/splitroute/assets/splitroute.svg"
install -m 644 "$ROOT/assets/splitroute.svg" "$PKG_ROOT/usr/share/icons/hicolor/scalable/apps/splitroute.svg"
install -m 755 "$ROOT/build/splitroute-helper" "$PKG_ROOT/opt/splitroute/build/splitroute-helper"
install -m 755 "$ROOT/build/splitroute-probe" "$PKG_ROOT/opt/splitroute/build/splitroute-probe"
install -m 755 "$ROOT/build/splitroute-helper" "$PKG_ROOT/usr/local/libexec/splitroute-helper"
install -m 755 "$ROOT/build/splitroute-probe" "$PKG_ROOT/usr/local/libexec/splitroute-probe"

cat > "$PKG_ROOT/usr/bin/splitroute" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
export PYTHONPATH="/opt/splitroute${PYTHONPATH:+:$PYTHONPATH}"
exec python3 -m splitroute_app "$@"
EOF
chmod 755 "$PKG_ROOT/usr/bin/splitroute"

cat > "$PKG_ROOT/usr/share/applications/splitroute.desktop" <<'EOF'
[Desktop Entry]
Type=Application
Name=SplitRoute
GenericName=Linux Split Tunnel & Firewall Manager
Comment=Per-destination policy routing, split DNS diagnostics, and nftables VPN kill switch
Exec=/usr/bin/splitroute
Icon=splitroute
Terminal=false
Categories=Network;Settings;
StartupNotify=true
StartupWMClass=io.github.lord_amin.SplitRoute
EOF
chmod 644 "$PKG_ROOT/usr/share/applications/splitroute.desktop"

INSTALLED_KB="$(du -sk "$PKG_ROOT/opt" "$PKG_ROOT/usr" | awk '{s+=$1} END {print s}')"

cat > "$PKG_ROOT/DEBIAN/control" <<EOF
Package: splitroute
Version: ${VERSION}
Section: net
Priority: optional
Architecture: ${ARCH}
Maintainer: lord-amin <sadeghi.yaser@gmail.com>
Homepage: https://github.com/lord-amin/split-router
Installed-Size: ${INSTALLED_KB}
Depends: python3 (>= 3.10), python3-gi, python3-cairo, gir1.2-gtk-4.0, gir1.2-adw-1, iproute2, nftables, network-manager, pkexec | policykit-1, traceroute, libcap2-bin
Description: Linux per-destination policy routing and nftables VPN kill switch
 SplitRoute gives Linux users fine-grained control over VPN split tunneling,
 domain/subnet routing policies, DNS leak prevention, live connection mapping,
 and an interface-pinned nftables kill switch.
EOF
chmod 644 "$PKG_ROOT/DEBIAN/control"

cat > "$PKG_ROOT/DEBIAN/postinst" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail

if [ "$1" = "configure" ]; then
  systemctl disable --now blueiprouter-helper.service >/dev/null 2>&1 || true
  install -d -o root -g root -m 755 /etc/splitroute /run/splitroute
  if [ -x /usr/local/libexec/splitroute-probe ]; then
    setcap cap_net_raw=ep /usr/local/libexec/splitroute-probe || true
  fi
  if command -v update-desktop-database >/dev/null 2>&1; then
    update-desktop-database /usr/share/applications >/dev/null 2>&1 || true
  fi
  if command -v gtk-update-icon-cache >/dev/null 2>&1; then
    gtk-update-icon-cache -f -t /usr/share/icons/hicolor >/dev/null 2>&1 || true
  fi
fi
EOF
chmod 755 "$PKG_ROOT/DEBIAN/postinst"

cat > "$PKG_ROOT/DEBIAN/prerm" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail

if [ "$1" = "remove" ] || [ "$1" = "purge" ]; then
  systemctl disable --now splitroute-helper.service >/dev/null 2>&1 || true
fi
EOF
chmod 755 "$PKG_ROOT/DEBIAN/prerm"

cat > "$PKG_ROOT/DEBIAN/postrm" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail

if [ "$1" = "purge" ]; then
  rm -f /etc/systemd/system/splitroute-helper.service
  systemctl daemon-reload >/dev/null 2>&1 || true
  rm -rf /etc/splitroute /run/splitroute
fi
EOF
chmod 755 "$PKG_ROOT/DEBIAN/postrm"

DEB_OUT="$ROOT/dist/splitroute_${VERSION}_${ARCH}.deb"
dpkg-deb --root-owner-group --build "$PKG_ROOT" "$DEB_OUT"

RUN_OUT="$ROOT/dist/splitroute-${VERSION}-linux-${ARCH}.run"
cat > "$RUN_OUT" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail

ACTION="install"
EXTRACT_DIR=""

usage() {
  cat <<'HELP'
SplitRoute Linux Self-Extracting Installer

Usage:
  ./splitroute-*.run                Install or upgrade SplitRoute
  ./splitroute-*.run --check        Verify embedded package integrity
  ./splitroute-*.run --extract DIR  Extract the embedded .deb package to DIR
  ./splitroute-*.run --uninstall    Uninstall SplitRoute
  ./splitroute-*.run --help         Show this help message
HELP
}

while [ $# -gt 0 ]; do
  case "$1" in
    --help|-h)
      usage
      exit 0
      ;;
    --check)
      ACTION="check"
      shift
      ;;
    --uninstall)
      ACTION="uninstall"
      shift
      ;;
    --extract)
      ACTION="extract"
      EXTRACT_DIR="${2:-}"
      if [ -z "$EXTRACT_DIR" ]; then
        echo "Error: --extract requires a target directory." >&2
        exit 1
      fi
      shift 2
      ;;
    *)
      echo "Unknown option: $1" >&2
      usage
      exit 1
      ;;
  esac
done

run_as_root() {
  if [ "$(id -u)" -eq 0 ]; then
    "$@"
  elif [ -t 0 ] && command -v sudo >/dev/null 2>&1; then
    sudo "$@"
  elif command -v pkexec >/dev/null 2>&1 && [ -n "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ]; then
    pkexec "$@"
  elif command -v sudo >/dev/null 2>&1; then
    sudo "$@"
  else
    echo "Error: root privileges are required (please run with sudo)." >&2
    exit 1
  fi
}

if [ "$ACTION" = "uninstall" ]; then
  echo "Removing SplitRoute..."
  if command -v apt-get >/dev/null 2>&1; then
    run_as_root apt-get remove -y splitroute
  else
    run_as_root dpkg -r splitroute
  fi
  echo "SplitRoute removed."
  exit 0
fi

ARCHIVE_LINE="$(awk '/^__ARCHIVE_BELOW__$/ {print NR + 1; exit 0;}' "$0")"
if [ -z "$ARCHIVE_LINE" ]; then
  echo "Error: corrupt installer payload." >&2
  exit 1
fi

TMPDIR="$(mktemp -d)"
trap 'rm -rf "$TMPDIR"' EXIT
DEB_PATH="$TMPDIR/splitroute.deb"
tail -n+"$ARCHIVE_LINE" "$0" > "$DEB_PATH"

if ! dpkg-deb --info "$DEB_PATH" >/dev/null 2>&1; then
  echo "Error: embedded .deb package failed verification." >&2
  exit 1
fi

if [ "$ACTION" = "check" ]; then
  dpkg-deb --info "$DEB_PATH"
  echo "Installer payload OK."
  exit 0
fi

if [ "$ACTION" = "extract" ]; then
  mkdir -p "$EXTRACT_DIR"
  OUT_NAME="$(dpkg-deb -f "$DEB_PATH" Package)_$(dpkg-deb -f "$DEB_PATH" Version)_$(dpkg-deb -f "$DEB_PATH" Architecture).deb"
  cp "$DEB_PATH" "$EXTRACT_DIR/$OUT_NAME"
  echo "Extracted: $EXTRACT_DIR/$OUT_NAME"
  exit 0
fi

echo "Installing SplitRoute..."
if command -v apt-get >/dev/null 2>&1; then
  if ! run_as_root apt-get install -y "$DEB_PATH"; then
    echo "Retrying after apt-get update..."
    run_as_root sh -c "apt-get update && apt-get install -y '$DEB_PATH'"
  fi
else
  run_as_root dpkg -i "$DEB_PATH"
fi

echo ""
echo "SplitRoute installed successfully!"
echo "Launch from your Applications menu or run: splitroute"
exit 0
__ARCHIVE_BELOW__
EOF

cat "$DEB_OUT" >> "$RUN_OUT"
chmod 755 "$RUN_OUT"

echo ""
echo "Packaging complete:"
ls -lh "$DEB_OUT" "$RUN_OUT"

