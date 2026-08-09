#!/bin/sh
# install.sh - richt het ICM-platform in op een verse Linux-server.
#
# Idempotent: meermaals draaien is veilig en werkt als upgrade.
#
# Gebruik:
#   sudo sh install.sh [opties]
#
#   --owner <naam>      account dat de gedeelde sessies draait (default icm-agent)
#   --group <naam>      groep die toegang krijgt        (default icm)
#   --root <pad>        installatiemap                  (default /srv/icm)
#   --platform <naam>   naam in de Taurus-configuratie  (default icm)
#   --host <naam|ip>    hoe werkstations deze server bereiken (default hostname -f)
#   --port <nummer>     ssh-poort                       (default 22)
#   --claude <pad>      pad naar de claude-binary       (default: opzoeken)
#   --share-claude      kopieer een claude-installatie uit een home naar /opt
#   --voorbeeld         maak een voorbeeldwerkproces aan
#
# WAT DIT AANMAAKT, en waarom elk stuk er is:
#
#   groep + serviceaccount   tmux weigert clients waarvan de uid afwijkt van de
#                            tmux-server. Gemeten op tmux 3.4: ook met de socket
#                            op srw-rw-rw- volgt "access not allowed". Gedeeld
#                            werken kan dus alleen als alle deelnemers tmux
#                            onder DEZELFDE uid draaien. Vandaar een vast
#                            serviceaccount en sudo als enige weg ernaartoe.
#
#   een sudoers-regel        %<groep> ALL=(<owner>) NOPASSWD: <root>/bin/icm-join
#                            Alleen dat ene script, alleen als dat ene account.
#                            Elke join komt daarmee in het sudo-log.
#
#   root-eigendom op bin/    icm-join is het sudo-doel. Kon een groepslid dat
#                            bestand herschrijven, dan kon hij willekeurige code
#                            als het serviceaccount draaien.
#
# Terugdraaien: sh uninstall.sh
set -eu

OWNER=icm-agent
GROUP=icm
ROOT=/srv/icm
PLATFORM=icm
HOSTNAME_PUB=""
PORT=22
CLAUDE=""
SHARE_CLAUDE=0
VOORBEELD=0

while [ $# -gt 0 ]; do
  case "$1" in
    --owner)     OWNER="${2:?}"; shift 2 ;;
    --group)     GROUP="${2:?}"; shift 2 ;;
    --root)      ROOT="${2:?}"; shift 2 ;;
    --platform)  PLATFORM="${2:?}"; shift 2 ;;
    --host)      HOSTNAME_PUB="${2:?}"; shift 2 ;;
    --port)      PORT="${2:?}"; shift 2 ;;
    --claude)    CLAUDE="${2:?}"; shift 2 ;;
    --share-claude) SHARE_CLAUDE=1; shift ;;
    --voorbeeld) VOORBEELD=1; shift ;;
    -h|--help)   sed -n '2,40p' "$0"; exit 0 ;;
    *) echo "onbekende optie: $1" >&2; exit 2 ;;
  esac
done

[ "$(id -u)" = 0 ] || { echo "draai dit met sudo" >&2; exit 1; }
[ -n "$HOSTNAME_PUB" ] || HOSTNAME_PUB=$(hostname -f 2>/dev/null || hostname)

HIER=$(cd "$(dirname "$0")" && pwd)
zeg() { printf '%s\n' "-- $*"; }

# ---------- afhankelijkheden ----------
command -v tmux >/dev/null 2>&1 || { echo "tmux ontbreekt; installeer het eerst" >&2; exit 1; }
if ! command -v setfacl >/dev/null 2>&1; then
  # setgid regelt de GROEP van nieuwe bestanden, maar niet de RECHTEN: met de
  # standaard umask 022 komt een nieuw bestand als g=r binnen en kan een tweede
  # gebruiker het niet bewerken. Een default-ACL zet dat vast ongeacht umask.
  echo "LET OP: setfacl ontbreekt (pakket 'acl'). Zonder ACL's moet iedereen" >&2
  echo "        umask 002 draaien, en dat is te makkelijk te vergeten." >&2
fi

# ---------- groep en serviceaccount ----------
getent group "$GROUP" >/dev/null || { groupadd "$GROUP"; zeg "groep $GROUP aangemaakt"; }

if getent passwd "$OWNER" >/dev/null; then
  zeg "account $OWNER bestaat al"
else
  useradd -m -s /bin/bash -G "$GROUP" -c "ICM gedeelde sessies" "$OWNER"
  zeg "account $OWNER aangemaakt"
fi
usermod -aG "$GROUP" "$OWNER"

# ---------- claude vinden of delen ----------
if [ -z "$CLAUDE" ]; then
  CLAUDE=$(command -v claude 2>/dev/null || true)
  [ -n "$CLAUDE" ] || CLAUDE=$(su - "$SUDO_USER" -c 'command -v claude' 2>/dev/null || true)
fi

if [ "$SHARE_CLAUDE" = 1 ]; then
  [ -n "$CLAUDE" ] || { echo "geen claude gevonden om te delen; geef --claude <pad>" >&2; exit 1; }
  BRON=$(readlink -f "$CLAUDE")
  VERSIE=$(basename "$BRON")
  # Een installatie in een home is voor een platform de verkeerde plek: die map
  # is meestal 750, dus geen ander account kan erbij. In /opt staat hij een keer
  # en gebruikt iedereen hem; ieders eigen ~/.claude houdt credentials en
  # transcripts gescheiden.
  install -d -o root -g root -m 755 /opt/claude/versions
  if [ ! -e "/opt/claude/versions/$VERSIE" ]; then
    zeg "claude $VERSIE naar /opt/claude kopieren (kan even duren)"
    cp -a "$BRON" "/opt/claude/versions/$VERSIE"
    chown -R root:root "/opt/claude/versions/$VERSIE"
    chmod -R a+rX "/opt/claude/versions/$VERSIE"
  fi
  ln -sfn "/opt/claude/versions/$VERSIE" /usr/local/bin/claude
  CLAUDE=/usr/local/bin/claude
  zeg "gedeelde claude op $CLAUDE"
fi
[ -n "$CLAUDE" ] || CLAUDE=claude

# ---------- mappen ----------
# setgid (2xxx) zodat alles wat erin ontstaat de groep erft.
install -d -o root -g "$GROUP" -m 2775 "$ROOT" "$ROOT/bin" "$ROOT/etc"
install -d -o root -g "$GROUP" -m 2770 "$ROOT/sock" "$ROOT/run" "$ROOT/werkprocessen" "$ROOT/_admin"

if command -v setfacl >/dev/null 2>&1; then
  for d in "$ROOT/sock" "$ROOT/run" "$ROOT/werkprocessen" "$ROOT/_admin"; do
    setfacl -R   -m "g:$GROUP:rwx" "$d"
    setfacl -R -d -m "g:$GROUP:rwx" "$d"
  done
  zeg "default-ACL gezet"
fi

# ---------- scripts ----------
# root-eigendom en niet groepsschrijfbaar: dit is het sudo-doel.
install -o root -g root -m 0755 "$HIER/bin/icm-join" "$ROOT/bin/icm-join"
install -o root -g root -m 0755 "$HIER/bin/icmctl"   "$ROOT/bin/icmctl"
ln -sf "$ROOT/bin/icmctl" /usr/local/bin/icmctl
zeg "scripts geinstalleerd"

# ---------- configuratie ----------
cat > "$ROOT/etc/icm.conf" <<CONF
# Gegenereerd door install.sh - aanpassen mag, opnieuw installeren overschrijft.

# Account dat de gedeelde sessies draait. Alle deelnemers sudo'en hiernaartoe,
# want tmux weigert clients met een afwijkende uid.
ICM_OWNER=$OWNER
ICM_GROUP=$GROUP
ICM_ROOT=$ROOT

# Absoluut pad heeft de voorkeur: dan hangt de start van een gedeelde sessie
# niet af van wat er toevallig in het PATH van een login-shell staat.
ICM_CLAUDE=$CLAUDE

# Beantwoord de workspace-trust-dialoog automatisch, maar alleen voor mappen
# die dit platform zelf beheert. Zonder dit blijft een nieuwe gedeelde sessie
# hangen op een vraag die de eerste bezoeker niet verwacht. 0 = zelf antwoorden.
ICM_AUTOTRUST=1

# Hoe werkstations deze server bereiken, en hoe de ingangen in Taurus heten.
ICM_PLATFORM=$PLATFORM
ICM_HOSTNAME=$HOSTNAME_PUB
ICM_PORT=$PORT
ICM_HOST_SHARED=$PLATFORM-shared
ICM_HOST_EIGEN=$PLATFORM
CONF
chgrp "$GROUP" "$ROOT/etc/icm.conf"
chmod 664 "$ROOT/etc/icm.conf"
zeg "configuratie in $ROOT/etc/icm.conf"

# ---------- sudo ----------
# Naam per groep, niet vast: anders overschrijft een tweede installatie op
# dezelfde machine stilletjes de regel van de eerste. sudo weigert bovendien
# bestandsnamen met een punt erin.
SUDOERS="/etc/sudoers.d/$(printf '%s' "$GROUP" | tr -c 'a-zA-Z0-9_-' '_')"
printf '%%%s ALL=(%s) NOPASSWD: %s/bin/icm-join\n' "$GROUP" "$OWNER" "$ROOT" > "$SUDOERS"
chmod 440 "$SUDOERS"
# Valideren voordat het blijft staan: een kapot bestand in sudoers.d breekt
# sudo voor iedereen op deze machine.
if ! visudo -c -f "$SUDOERS" >/dev/null; then
  rm -f "$SUDOERS"
  echo "sudo-regel was ongeldig en is teruggedraaid" >&2
  exit 1
fi
zeg "sudo-regel in $SUDOERS geplaatst en gevalideerd"

# ---------- beheersmap ----------
if [ ! -f "$ROOT/_admin/CLAUDE.md" ]; then
  sed "s|@ROOT@|$ROOT|g" "$HIER/docs/admin-CLAUDE.md" > "$ROOT/_admin/CLAUDE.md"
  chgrp "$GROUP" "$ROOT/_admin/CLAUDE.md"; chmod 664 "$ROOT/_admin/CLAUDE.md"
  zeg "beheersmap _admin klaar"
fi

# ---------- voorbeeldwerkproces ----------
if [ "$VOORBEELD" = 1 ] && [ ! -d "$ROOT/werkprocessen/voorbeeld" ]; then
  install -d -g "$GROUP" -m 2770 "$ROOT/werkprocessen/voorbeeld"
  install -g "$GROUP" -m 660 "$HIER/werkprocessen/voorbeeld/CLAUDE.md" \
          "$ROOT/werkprocessen/voorbeeld/CLAUDE.md"
  "$ROOT/bin/icmctl" init voorbeeld
  zeg "voorbeeldwerkproces aangemaakt"
fi

echo
"$ROOT/bin/icmctl" doctor || true
echo
cat <<KLAAR
Klaar. Nog te doen:

  1. Voeg gebruikers toe aan de groep:   sudo usermod -aG $GROUP <naam>
     (geldt pas in een NIEUWE sessie)

  2. Laat het serviceaccount inloggen:   sudo -u $OWNER -i
     dan 'claude', /login, en de URL in een browser bevestigen.

  3. Maak een werkproces: een map onder $ROOT/werkprocessen/ met een
     CLAUDE.md erin, daarna 'sudo icmctl init <naam>' en 'icmctl scan'.

  4. Configuratie voor een werkstation:  icmctl config
KLAAR
