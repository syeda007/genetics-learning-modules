#!/bin/sh
# One-time setup of a Raspberry Pi 3 Model B as a kiosk for The Genetics Laboratory.
#
# STATUS: NOT YET RUN ON A RASPBERRY PI. Written from the documentation; every step must
# be checked on the real device (see README.md, "First boot checklist").
#
# Assumes Raspberry Pi OS Lite (32-bit) with a user that can sudo, and that this folder
# (tools/pi) and export/genetics-lab.pck have been copied to the Pi.
#
# Usage:  sh setup_pi.sh /path/to/genetics-lab.pck
set -eu

PCK="${1:-}"
if [ -z "$PCK" ] || [ ! -f "$PCK" ]; then
	echo "Usage: sh setup_pi.sh /path/to/genetics-lab.pck" >&2
	exit 1
fi

APP_DIR=/opt/genetics-lab
GODOT_ZIP=Godot_v3.6.3-stable_linux.arm32.zip
GODOT_URL=https://github.com/godotengine/godot/releases/download/3.6.3-stable/$GODOT_ZIP
# SHA-512 from the official SUMS.txt of the 3.6.3-stable release
GODOT_SHA512=030332993239377f95120f8b177cadc877631cf1d485735a57869be25d7be3cd4131f7ab677d2ccf49263f0b6b7634f1f357f302bcd02d86303c4d75036b29bf
HERE="$(cd "$(dirname "$0")" && pwd)"

echo "== 1. Packages: minimal X server (no desktop, to save memory), audio tools"
sudo apt-get update
sudo apt-get install -y --no-install-recommends \
	xserver-xorg xinit x11-xserver-utils unclutter \
	libgl1-mesa-dri alsa-utils unzip curl

echo "== 2. Godot 3.6.3 (official arm32 build)"
sudo mkdir -p "$APP_DIR"
tmp="$(mktemp -d)"
curl -L -o "$tmp/$GODOT_ZIP" "$GODOT_URL"
echo "$GODOT_SHA512  $tmp/$GODOT_ZIP" | sha512sum -c -
unzip -o "$tmp/$GODOT_ZIP" -d "$tmp"
sudo install -m 755 "$tmp/Godot_v3.6.3-stable_linux.arm32" "$APP_DIR/godot"
rm -rf "$tmp"

echo "== 3. The app"
sudo install -m 644 "$PCK" "$APP_DIR/genetics-lab.pck"
sudo install -m 755 "$HERE/run_kiosk.sh" "$APP_DIR/run_kiosk.sh"

echo "== 4. Boot options (backup kept as config.txt.bak)"
CONFIG=/boot/firmware/config.txt
[ -f "$CONFIG" ] || CONFIG=/boot/config.txt
sudo cp "$CONFIG" "$CONFIG.bak"
if ! grep -q "genetics-lab" "$CONFIG"; then
	sudo sh -c "cat '$HERE/config.txt.snippet' >> '$CONFIG'"
fi

echo "== 5. Start the kiosk at boot (systemd service, runs X + the app as $(whoami))"
sed "s/@USER@/$(whoami)/g" "$HERE/genetics-lab.service" | sudo tee /etc/systemd/system/genetics-lab.service >/dev/null
# allow X to be started by the service (not only from a console)
echo "allowed_users=anybody" | sudo tee /etc/X11/Xwrapper.config >/dev/null
echo "needs_root_rights=yes" | sudo tee -a /etc/X11/Xwrapper.config >/dev/null
sudo systemctl daemon-reload
sudo systemctl enable genetics-lab.service

echo
echo "Done. Reboot to start the kiosk:  sudo reboot"
echo "Then work through the First boot checklist in tools/pi/README.md."
