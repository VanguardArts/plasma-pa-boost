#!/usr/bin/env bash
# One-time installer for plasma-pa-boost: raises the KDE Plasma Audio Volume
# ceiling to 200% and installs the auto-repatch mechanism (APT hook + systemd timer).
# Run with sudo:  sudo bash plasma-pa-boost-setup.sh
set -euo pipefail

if [ "$(id -u)" != "0" ]; then
    echo "Run with sudo: sudo bash $0" >&2
    exit 1
fi

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if ! dpkg-query -W plasma-pa >/dev/null 2>&1; then
    echo "error: plasma-pa is not installed" >&2
    exit 1
fi

echo "==> Installing build dependencies (apt)"
apt-get update -qq
apt-get install -y --no-install-recommends \
    cmake ninja-build extra-cmake-modules gettext pkg-config curl ca-certificates \
    qt6-base-dev qt6-declarative-dev qt6-tools-dev qt6-tools-dev-tools \
    libkf6config-dev libkf6coreaddons-dev libkf6i18n-dev libkf6globalaccel-dev \
    libkf6kcmutils-dev libkf6notifications-dev libkf6configwidgets-dev \
    libkf6windowsystem-dev libkf6itemmodels-dev libkf6package-dev libkirigami-dev \
    libkf6declarative-dev libkf6statusnotifieritem-dev libkf6svg-dev \
    libkf6dbusaddons-dev libkf6pulseaudioqt-dev libpulse-dev libcanberra-dev \
    libplasma-dev libglib2.0-dev kpackagetool6

echo "==> Installing plasma-pa-boost + auto-repatch (APT hook, systemd timer)"
install -m 0755 "$DIR/plasma-pa-boost" /usr/local/sbin/plasma-pa-boost
install -m 0644 "$DIR/99plasma-pa-boost" /etc/apt/apt.conf.d/99plasma-pa-boost
install -m 0644 "$DIR/plasma-pa-boost-check.service" /etc/systemd/system/plasma-pa-boost-check.service
install -m 0644 "$DIR/plasma-pa-boost-check.timer" /etc/systemd/system/plasma-pa-boost-check.timer

systemctl daemon-reload
systemctl enable --now plasma-pa-boost-check.timer

echo "==> Applying the 200% ceiling patch to plasma-pa ($(dpkg-query -W -f='${Version}' plasma-pa))"
if ! /usr/local/sbin/plasma-pa-boost apply; then
    echo "apply failed — see /var/log/plasma-pa-boost.log" >&2
    exit 1
fi

echo
/usr/local/sbin/plasma-pa-boost status
echo
echo "Done. KDE's built-in Audio Volume applet now allows up to 200% (with 'Raise maximum volume')."
echo "Auto-repatch armed: APT hook (/etc/apt/apt.conf.d/99plasma-pa-boost) + systemd timer"
echo "  -> after any plasma-pa update from apt, the patch is rebuilt and re-applied automatically."
echo "Log: /var/log/plasma-pa-boost.log"
echo "To undo: sudo plasma-pa-boost revert"
