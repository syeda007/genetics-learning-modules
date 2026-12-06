# Raspberry Pi kiosk setup

**Status: not yet run on a Raspberry Pi.** These files were written from the documentation, before the hardware arrived. Nothing here has been tested on the target device. Treat every step as something to check, and update this file with what actually happens.

Target: Raspberry Pi 3 Model B (1 GB RAM, VideoCore IV GPU) with a 7-inch 1024×600 capacitive touchscreen and a MAX98357A I²S amplifier. No network is needed once it is set up.

## Files

| File | What it does |
|---|---|
| `setup_pi.sh` | One-time setup. Installs a minimal X server (no desktop, to save memory), downloads the official Godot 3.6.3 arm32 build and checks its SHA-512, installs the app, adds boot options and enables the kiosk service. |
| `run_kiosk.sh` | Turns off screen blanking, hides the pointer, and runs the app full screen. Restarts the app if it exits. |
| `genetics-lab.service` | systemd unit that starts X with `run_kiosk.sh` at boot on tty1. |
| `config.txt.snippet` | Lines appended to `/boot/firmware/config.txt`: VC4 KMS driver, I²S amplifier, overscan off. |

## Steps

1. **On the development PC**, export the app pack:
   ```
   godot --no-window --path genetics-lab --export-pack "Linux/X11" export/genetics-lab.pck
   ```
   This was tested on Windows on 2026-12-06. It makes a 2.2 MB `.pck` that ran correctly with `--main-pack` from another folder.
2. Flash **Raspberry Pi OS Lite (32-bit)** and enable SSH. Boot the Pi and copy `tools/pi/` and `genetics-lab.pck` to it.
3. On the Pi: `sh tools/pi/setup_pi.sh ~/genetics-lab.pck`, then `sudo reboot`.

## First boot checklist (to fill in on the device)

- [ ] The Godot zip unpacks to `Godot_v3.6.3-stable_linux.arm32`. If the file name differs, fix `setup_pi.sh`.
- [ ] The app starts full screen at boot, with no desktop and no pointer.
- [ ] `glxinfo -B` (package `mesa-utils`) reports the VC4 driver, not llvmpipe (software rendering would be far too slow).
- [ ] The display shows 1024×600 without black borders or stretching. If not, set the mode for the panel (see `config.txt.snippet`).
- [ ] Touch works: tap, drag to rotate, two-finger pinch to zoom, and the on-screen keyboard. Godot 3 reads touch through X11 XInput2. If taps land in the wrong place, the touchscreen needs calibrating.
- [ ] Sound plays through the MAX98357A (`speaker-test -c 1 -t sine`, then tap buttons in the app).
- [ ] **Performance.** Open Settings and turn on "Performance display". Visit every screen. The overlay shows FPS, memory, draw calls and CPU temperature, and it writes `~/.local/share/godot/app_userdata/The Genetics Laboratory/perf_log.csv`. Record the results in `docs/STAGE1_RESEARCH.md`. The heaviest scenes measured on Windows are the 8-plant offspring view in the Cross laboratory (43 draw calls, about 84k vertices) and the training garden with flowers (12 draw calls, about 67k vertices).
- [ ] Temperature after 30 minutes of use stays below the throttling point (80 °C). Use a heatsink and keep the case ventilated.
- [ ] Saved game survives a power cut: play, pull the power, boot, then continue the game. The save file is written to a temporary file first, then renamed.

## Useful commands

```
sudo systemctl stop genetics-lab      # stop the kiosk (to use the console)
sudo systemctl start genetics-lab
journalctl -u genetics-lab -b         # logs for this boot
```

To run once by hand with the performance overlay, from a console with the service stopped:
`xinit /opt/genetics-lab/run_kiosk.sh --perf -- :0`
