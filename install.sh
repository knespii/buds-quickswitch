#!/usr/bin/env bash
# Installs buds-quickswitch into ~/.local/bin and adds a GNOME keyboard shortcut for it.
#
#   ./install.sh                    install, shortcut Super+B
#   ./install.sh --binding '<Super><Alt>b'   use a different shortcut
#   ./install.sh --no-shortcut      only copy the script
#   ./install.sh --dry-run          show what would happen, change nothing
#   ./install.sh --uninstall        remove the script, the shortcut and the config
set -euo pipefail

BINDING='<Super>b'
SHORTCUT=1
DRY=0
UNINSTALL=0
while [ $# -gt 0 ]; do
  case "$1" in
    --binding) BINDING="$2"; shift 2 ;;
    --no-shortcut) SHORTCUT=0; shift ;;
    --dry-run) DRY=1; shift ;;
    --uninstall) UNINSTALL=1; shift ;;
    -h|--help) sed -n '2,9p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "Unknown option: $1" >&2; exit 2 ;;
  esac
done

BIN_DIR="${BIN_DIR:-$HOME/.local/bin}"
TARGET="$BIN_DIR/buds-quickswitch"
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/buds-quickswitch"
SCHEMA='org.gnome.settings-daemon.plugins.media-keys'
KEY_PATH='/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/buds-quickswitch/'
SOURCE="$(cd "$(dirname "$0")" && pwd)/buds-quickswitch"

run() { if [ "$DRY" = 1 ]; then echo "would run: $*"; else "$@"; fi; }
have_gnome_keys() { command -v gsettings >/dev/null && gsettings list-keys "$SCHEMA" >/dev/null 2>&1; }

# list of custom shortcut paths, one per line (the value looks like ['/org/…/a/', '/org/…/b/'] or @as [])
custom_paths() { gsettings get "$SCHEMA" custom-keybindings | grep -o "'[^']*'" | tr -d "'" || true; }
set_paths() {
  local list="" p
  for p in "$@"; do [ -n "$p" ] && list="$list${list:+, }'$p'"; done
  if [ -n "$list" ]; then
    run gsettings set "$SCHEMA" custom-keybindings "[$list]"
  else
    run gsettings set "$SCHEMA" custom-keybindings "@as []"
  fi
}

if [ "$UNINSTALL" = 1 ]; then
  if have_gnome_keys && custom_paths | grep -qx "$KEY_PATH"; then
    mapfile -t keep < <(custom_paths | grep -vx "$KEY_PATH")
    set_paths "${keep[@]}"
    run gsettings reset-recursively "$SCHEMA.custom-keybinding:$KEY_PATH"
    echo "Shortcut removed."
  fi
  run rm -f "$TARGET"
  run rm -rf "$CONFIG_DIR"
  echo "buds-quickswitch uninstalled."
  exit 0
fi

for tool in bluetoothctl pactl; do
  command -v "$tool" >/dev/null || { echo "Missing $tool – install BlueZ and PipeWire (or PulseAudio) first." >&2; exit 1; }
done

run mkdir -p "$BIN_DIR"
run install -m 755 "$SOURCE" "$TARGET"
echo "Script installed to $TARGET"

# remember the earbuds' address, so the script does not have to guess every time
MAC="$(bluetoothctl devices Paired 2>/dev/null | awk 'tolower($0) ~ /buds/ { print $2; exit }')"
if [ -n "$MAC" ]; then
  echo "Found paired earbuds: $(bluetoothctl info "$MAC" | sed -n 's/^\s*Name: //p' | head -n1)"
  if [ "$DRY" = 1 ]; then echo "would save the address to $CONFIG_DIR/mac"; else mkdir -p "$CONFIG_DIR"; echo "$MAC" > "$CONFIG_DIR/mac"; fi
else
  echo "No paired Galaxy Buds yet – pair them in Bluetooth settings; the script will find them by name."
fi

[ "$SHORTCUT" = 1 ] || exit 0
if ! have_gnome_keys; then
  echo "GNOME not found – bind $TARGET to a key in your desktop's shortcut settings."
  exit 0
fi

# is the key already taken by another custom shortcut?
while read -r p; do
  [ "$p" = "$KEY_PATH" ] && continue
  if [ "$(gsettings get "$SCHEMA.custom-keybinding:$p" binding)" = "'$BINDING'" ]; then
    echo "$BINDING is already used by \"$(gsettings get "$SCHEMA.custom-keybinding:$p" name | tr -d "'")\"." >&2
    echo "Pick another key, e.g. ./install.sh --binding '<Super><Alt>b'" >&2
    exit 1
  fi
done < <(custom_paths)

mapfile -t paths < <(custom_paths)
if ! printf '%s\n' "${paths[@]}" | grep -qx "$KEY_PATH"; then
  set_paths "${paths[@]}" "$KEY_PATH"
fi
run gsettings set "$SCHEMA.custom-keybinding:$KEY_PATH" name 'Buds Quick Switch'
run gsettings set "$SCHEMA.custom-keybinding:$KEY_PATH" command "$TARGET"
run gsettings set "$SCHEMA.custom-keybinding:$KEY_PATH" binding "$BINDING"
echo "Shortcut $BINDING added. Press it to switch your earbuds to this computer and back."
