#!/bin/sh
# uninstall.sh - haalt het ICM-platform weer weg.
#
# Standaard blijven de werkprocessen en hun history/ staan: dat is het werk
# zelf, niet de installatie. Met --alles gaat ook dat weg, plus het
# serviceaccount en de groep.
#
#   sudo sh uninstall.sh [--root /srv/icm] [--alles] [--ja]
#
# De volgorde hieronder is met opzet: eerst de argumenten, DAARNA pas de
# configuratie lezen - en dan uit de map die je opruimt, niet uit een vast pad.
# Andersom zou het opruimen van een testinstallatie de gegevens van de
# productie-installatie inlezen en met --alles diens serviceaccount verwijderen.
set -eu

ROOT=/srv/icm
ALLES=0
JA=0

while [ $# -gt 0 ]; do
  case "$1" in
    --root)  ROOT="${2:?}"; shift 2 ;;
    --alles) ALLES=1; shift ;;
    --ja)    JA=1; shift ;;
    -h|--help) sed -n '2,12p' "$0"; exit 0 ;;
    *) echo "onbekende optie: $1" >&2; exit 2 ;;
  esac
done

[ "$(id -u)" = 0 ] || { echo "draai dit met sudo" >&2; exit 1; }

CONF="$ROOT/etc/icm.conf"
if [ -r "$CONF" ]; then
  . "$CONF"
else
  echo "geen $CONF gevonden - is $ROOT wel een ICM-installatie?" >&2
  [ "$ALLES" = 1 ] && { echo "weiger --alles zonder configuratie" >&2; exit 1; }
fi
OWNER="${ICM_OWNER:-}"
GROUP="${ICM_GROUP:-}"

zeg() { printf '%s\n' "-- $*"; }

echo "Op te ruimen:"
echo "  installatie : $ROOT"
echo "  account     : ${OWNER:-(onbekend)}"
echo "  groep       : ${GROUP:-(onbekend)}"
if [ "$ALLES" = 1 ]; then
  echo "  EN: werkprocessen, history, het account en de groep gaan WEG"
else
  echo "  werkprocessen en history blijven staan"
fi

if [ "$ALLES" = 1 ] && [ "$JA" != 1 ]; then
  echo
  echo "Dit verwijdert werk dat niet terugkomt. Draai opnieuw met --ja als dit klopt." >&2
  exit 1
fi

zeg "gedeelde sessies stoppen"
for s in "$ROOT"/sock/*; do
  [ -S "$s" ] || continue
  if [ -n "$OWNER" ]; then
    sudo -u "$OWNER" tmux -S "$s" kill-server 2>/dev/null || true
  fi
  rm -f "$s"
done

zeg "sudo-regel en symlink weg"
if [ -n "$GROUP" ]; then
  rm -f "/etc/sudoers.d/$(printf '%s' "$GROUP" | tr -c 'a-zA-Z0-9_-' '_')"
  # Naam uit oudere installaties, toen hij nog vastlag.
  [ "$GROUP" = icm ] && rm -f /etc/sudoers.d/icm
fi
# Alleen onze eigen symlink weghalen, niet die van een andere installatie.
if [ -L /usr/local/bin/icmctl ] && [ "$(readlink -f /usr/local/bin/icmctl)" = "$ROOT/bin/icmctl" ]; then
  rm -f /usr/local/bin/icmctl
fi

if [ "$ALLES" = 1 ]; then
  zeg "alles weg, inclusief werkprocessen en history"
  rm -rf "$ROOT"
  [ -n "$OWNER" ] && userdel -r "$OWNER" 2>/dev/null || true
  [ -n "$GROUP" ] && groupdel "$GROUP" 2>/dev/null || true
else
  zeg "installatie weg; werkprocessen blijven in $ROOT/werkprocessen"
  rm -rf "$ROOT/bin" "$ROOT/etc" "$ROOT/sock" "$ROOT/run"
fi

# /opt/claude en /usr/local/bin/claude blijven met rust: die kunnen door
# meerdere installaties en door gewone gebruikers gedeeld worden.
zeg "klaar"
