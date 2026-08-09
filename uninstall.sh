#!/bin/sh
# uninstall.sh - haalt het ICM-platform weer weg.
#
# Standaard blijven de werkprocessen en hun history/ staan: dat is het werk
# zelf, niet de installatie. Met --alles gaat ook dat weg.
#
#   sudo sh uninstall.sh [--root /srv/icm] [--owner icm-agent] [--group icm] [--alles]
set -eu

ROOT=/srv/icm
OWNER=icm-agent
GROUP=icm
ALLES=0

# Als er een config staat, zijn dat de waarden die er echt toe doen.
[ -r /srv/icm/etc/icm.conf ] && . /srv/icm/etc/icm.conf
[ -n "${ICM_ROOT:-}" ]  && ROOT="$ICM_ROOT"
[ -n "${ICM_OWNER:-}" ] && OWNER="$ICM_OWNER"
[ -n "${ICM_GROUP:-}" ] && GROUP="$ICM_GROUP"

while [ $# -gt 0 ]; do
  case "$1" in
    --root)  ROOT="${2:?}"; shift 2 ;;
    --owner) OWNER="${2:?}"; shift 2 ;;
    --group) GROUP="${2:?}"; shift 2 ;;
    --alles) ALLES=1; shift ;;
    *) echo "onbekende optie: $1" >&2; exit 2 ;;
  esac
done

[ "$(id -u)" = 0 ] || { echo "draai dit met sudo" >&2; exit 1; }
zeg() { printf '%s\n' "-- $*"; }

zeg "gedeelde sessies stoppen"
for s in "$ROOT"/sock/*; do
  [ -S "$s" ] || continue
  sudo -u "$OWNER" tmux -S "$s" kill-server 2>/dev/null || true
  rm -f "$s"
done

zeg "sudo-regel en symlinks weg"
rm -f "/etc/sudoers.d/$(printf '%s' "$GROUP" | tr -c 'a-zA-Z0-9_-' '_')"
# Naam uit oudere installaties, toen hij nog vastlag.
[ "$GROUP" = icm ] && rm -f /etc/sudoers.d/icm
rm -f /usr/local/bin/icmctl

if [ "$ALLES" = 1 ]; then
  zeg "ALLES weg, inclusief werkprocessen en history"
  rm -rf "$ROOT"
  userdel -r "$OWNER" 2>/dev/null || true
  groupdel "$GROUP" 2>/dev/null || true
  rm -f /usr/local/bin/claude
  rm -rf /opt/claude
else
  zeg "installatie weg; werkprocessen blijven staan in $ROOT/werkprocessen"
  rm -rf "$ROOT/bin" "$ROOT/etc" "$ROOT/sock" "$ROOT/run"
fi

zeg "klaar"
