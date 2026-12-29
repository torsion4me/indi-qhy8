#!/bin/bash
# Install or remove the stand-alone INDI driver for the original QHY8 (indi_qhy8_ccd).
#
#   ./install.sh            build and install, next to the regular QHY driver
#   ./install.sh --remove   remove it again, including the firmware rule
#
# Needs INDI 2.2.6 or newer and libqhy (from indi-3rdparty), both built from source.
set -euo pipefail

HERE=$(cd "$(dirname "$0")" && pwd)
FIRMWARE=/usr/lib/firmware/qhy/v2QHY8.HEX
RULE=/etc/udev/rules.d/86-qhy8s.rules
BUILD=${BUILD_DIR:-$HOME/.cache/indi-qhy8-build}

case "${1:-}" in
    "") ;;
    --remove)
        for prefix in /usr /usr/local; do
            sudo rm -f "$prefix/bin/indi_qhy8_ccd" "$prefix/share/indi/indi_qhy8.xml"
        done
        sudo rm -f "$FIRMWARE" "$RULE"
        sudo udevadm control --reload-rules
        echo "Removed. The regular QHY driver was not touched."
        exit 0 ;;
    *) sed -n '2,7p' "$0"; exit 1 ;;
esac

# Where is INDI installed? The driver and its XML file have to go to the same place.
PREFIX=
for prefix in /usr /usr/local; do
    if [ -f "$prefix/include/libindi/hotplugmanager.h" ]; then PREFIX=$prefix; break; fi
done
[ -n "$PREFIX" ] || {
    echo "No INDI 2.2.6 or newer (with headers) found in /usr or /usr/local. Install INDI first."; exit 1; }

QHY_HEADER=
for prefix in /usr /usr/local; do
    if [ -f "$prefix/include/libqhy/qhyccd.h" ]; then QHY_HEADER=yes; fi
done
[ -n "$QHY_HEADER" ] || {
    echo "The QHY SDK was not found. Build and install libqhy from indi-3rdparty first."; exit 1; }
echo "== Using INDI in $PREFIX"

echo "== Build tools"
sudo apt-get install -y build-essential cmake pkg-config fxload \
    libcfitsio-dev libnova-dev libusb-1.0-0-dev zlib1g-dev

echo "== Driver"
rm -rf "$BUILD"
cmake -S "$HERE" -B "$BUILD" -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_INSTALL_PREFIX="$PREFIX" -DINDI_ROOT="$PREFIX"
cmake --build "$BUILD" -j"$(nproc)"
sudo cmake --install "$BUILD"

echo "== Firmware and udev rule"
sudo install -D -m 644 "$HERE/v2QHY8.HEX" "$FIRMWARE"
sudo install -D -m 644 "$HERE/86-qhy8s.rules" "$RULE"
sudo udevadm control --reload-rules

echo
echo "Done. Unplug and re-plug the camera, then check that 'lsusb' lists 1618:6001."
echo "Restart KStars and choose 'QHY8 CCD (original)' in the Ekos profile."
