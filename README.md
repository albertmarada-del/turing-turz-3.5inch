# Turing Smart Screen 3.5" USB System Monitor — for Linux

A lightweight Python system monitor for the **Turing Smart Screen 3.5" IPS USB display** (CH552T,
`1a86:5722`) on **Arch / Omarchy / Manjaro, Debian / Ubuntu and Fedora**. Displays real-time CPU, GPU,
RAM, disk, network and disk I/O statistics on a secondary USB screen — no HDMI needed.

![Screen](https://img.shields.io/badge/display-3.5%22%20IPS-blue)
![Python](https://img.shields.io/badge/python-3.8%2B-green)
![Platform](https://img.shields.io/badge/platform-Linux-informational)
![Distros](https://img.shields.io/badge/distros-Arch%20%C2%B7%20Debian%2FUbuntu%20%C2%B7%20Fedora-1793d1)
![License](https://img.shields.io/badge/license-GPL--3.0-blue)

---

## Supported distributions

| Distribution | Package manager | Packages installed by `install.sh` | Status |
|--------------|-----------------|-----------------------------------|--------|
| **Arch / Omarchy / Manjaro** | `pacman` | `python python-pyserial python-pillow python-numpy` | ✅ tested — development platform |
| **Debian / Ubuntu** | `apt-get` | `python3 python3-serial python3-pil python3-numpy` | ✅ expected to work (the upstream path) |
| **Fedora** | `dnf` | `python3 python3-pyserial python3-pillow python3-numpy` | ⚠️ installer path provided, untested |
| anything else | `pip` | `pyserial Pillow numpy` | ⚠️ fallback |

Nothing distro-specific lives in `monitor.py` itself — it only reads `/proc`, `sysfs` and `nvidia-smi`, and
talks to `/dev/ttyACM*`. The differences are the package names and the name of the tty group (`uucp` on
Arch, `dialout`/`plugdev` on Debian/Ubuntu, `dialout` on Fedora), both of which `install.sh` detects.

---

## Features

| Metric | Source | Format |
|--------|--------|--------|
| **CPU** | `/proc/stat`, `/proc/cpuinfo`, `k10temp` | Usage %, temperature, current clock, load average |
| **GPU** (NVIDIA) | `nvidia-smi` | Utilization %, temperature, VRAM |
| **RAM** | `/proc/meminfo` | Usage %, used / total GiB |
| **Disk** | `df -B1 /` | Usage %, used / total GiB |
| **Network** | `/proc/net/dev` | Up/Down KB/s (cumulative total) |
| **Disk I/O** | `/proc/diskstats` | Read/Write KB/s |
| **Hostname** | `hostname` | Title bar |
| **Uptime** | `/proc/uptime` | Title bar |
| **Clock** | `time.strftime` | Bottom bar |

- 480×320 landscape rendering
- Auto-detects display via USB VID/PID
- Runs as a `systemd` service with auto-restart
- Gracefully handles USB disconnect/reconnect
- **Partial (dirty-rectangle) updates** — only changed regions are transferred, ~17× less data than full frames
- **Paced loop** (default 0.75 s) — the USB link saturates long before the panel needs it

---

## Hardware

| Item | Details |
|------|---------|
| **Display** | Turing Smart Screen 3.5" IPS (SKU: TM0350, TM0352, or generic) |
| **Controller** | WCH CH552T |
| **USB VID:PID** | `1a86:5722` |
| **Interface** | USB CDC ACM (`/dev/ttyACM0`) |
| **Baud rate** | 115200 |
| **Resolution** | 480×320 (landscape native) |

> **Compatibility note:** The monitor has been tested with this specific controller. Some OEM variants use different controllers (e.g., FTDI) or different protocols. Check `lsusb` for `1a86:5722`.

---

## Installation

### Quick install (recommended)

```bash
git clone https://github.com/faridx82-sys/turing-turz-3.5inch.git
cd turing-turz-3.5inch
sudo bash install.sh
```

`install.sh` is distro-aware: it detects `pacman`, `apt-get` or `dnf` and only falls back to `pip`
when none of them provides the packages. Run it with `DRY_RUN=1` to see what it would do.

It will:
1. Install the python dependencies — `pyserial`, `Pillow`, `numpy`
   (Arch: `python-pyserial python-pillow python-numpy`)
2. Create a udev rule (`99-turing-display.rules`) that hands the panel's tty to the distro's
   tty group (`uucp` on Arch, `dialout`/`plugdev` on Debian/Ubuntu, `dialout` on Fedora)
3. Copy `monitor.py` to `/usr/local/bin/turing-display/`
4. Install the `turing-display.service` systemd unit (enabled, not started)

Then start the service:

```bash
sudo systemctl start turing-display
```

### Manual install

```bash
# Dependencies — pick your distro
sudo pacman -S --needed python python-pyserial python-pillow python-numpy        # Arch / Omarchy / Manjaro
sudo apt install python3 python3-serial python3-pil python3-numpy               # Debian / Ubuntu
sudo dnf install python3 python3-pyserial python3-pillow python3-numpy          # Fedora
# any distro, as a last resort: pip install pyserial Pillow numpy

# Udev rule (optional — allows non-root access; uucp is the tty group on Arch,
# dialout/plugdev on Debian/Ubuntu, dialout on Fedora)
cat > /etc/udev/rules.d/99-turing-display.rules << 'EOF'
ACTION=="add", SUBSYSTEM=="tty", ATTRS{idVendor}=="1a86", ATTRS{idProduct}=="5722", MODE="0660", GROUP="uucp"
EOF
udevadm control --reload-rules && udevadm trigger

# Install
mkdir -p /usr/local/bin/turing-display
cp monitor.py /usr/local/bin/turing-display/
chmod +x /usr/local/bin/turing-display/monitor.py

# Systemd (optional)
cp turing-display.service /etc/systemd/system/
systemctl daemon-reload && systemctl enable --now turing-display
```

---

## Usage

### Systemd (auto-start at boot)

```bash
sudo systemctl start   turing-display    # start now
sudo systemctl stop    turing-display    # stop
sudo systemctl restart turing-display    # restart
sudo systemctl enable  turing-display    # enable at boot
sudo systemctl status  turing-display    # check status
```

### Logs

```bash
journalctl -u turing-display -f    # follow live logs
journalctl -u turing-display -n 50 # last 50 lines
```

### Run manually (without systemd)

```bash
python3 /usr/local/bin/turing-display/monitor.py
```

Or specify a serial port:

```bash
python3 monitor.py /dev/ttyUSB0
```

---

## Display Layout

```
┌──────────────────────────────────────────────────────┐
│              hostname              ↑ uptime          │  ← Title bar
├──────────────────────┬───────────────────────────────┤
│ CPU  93%             │ GPU  45%                      │
│ ████████████░░░░░░░░░│ ██████░░░░░░░░░░░░░░░░░░░░░░░│  ← Row 1
│ 65°C 4.35G load 2.5  │ 62°C  VRAM 2048/8192M (25%)  │
├──────────────────────┼───────────────────────────────┤
│ RAM  68%             │ DISK  52%                     │
│ ██████████░░░░░░░░░░░│ ███████░░░░░░░░░░░░░░░░░░░░░░│  ← Row 2
│ 9.2/15.3 GiB         │ 120.5/234.1 GiB               │
├──────────────────────┴───────────────────────────────┤
│ NETWORK                          rcvd 1.2G           │
│ ▼ 3.5M/s          ▲ 1.2M/s                           │  ← Row 3
├──────────────────────────────────────────────────────┤
│ DISK I/O                                             │
│ ▼ 45.2M/s         ▲ 12.8M/s                          │  ← Row 4
├──────────────────────────────────────────────────────┤
│ 14:32:07                                              │  ← Bottom bar
└──────────────────────────────────────────────────────┘
```

Without NVIDIA GPU detected, the GPU panel shows "NVIDIA driver not found".

---

## Performance

These panels sit on a USB full-speed (12 Mbps) CDC-ACM link that sustains **~120 KB/s** in practice.
One 480×320 RGB565 frame is 300 KiB, so a naive full-frame loop needs ~2.5 s per frame — measured, not
estimated: **0.40 fps**. Four changes took it from 0.4 fps to ~12 fps (then paced back to ~2 fps):

1. **No sleeping inside the loop.** Sampling rates by sleeping (`cpu_percent()` slept 0.5 s, network/disk
   I/O slept 1–2 s between two samples) ate ~90 % of the frame budget. Keep the previous sample and
   compute the delta over the real frame interval instead.
2. **Dirty-rectangle updates.** Diff the frame against the previous one, reduce the changed mask to 16 px
   cells, merge cells into rectangles (row spans), and send each rectangle as `DISPLAY_BITMAP` with
   `(x0, y0, x1, y1)` plus the cropped RGB565 data. A dashboard typically changes 4–6 % of the screen:
   ~17 KiB instead of 300 KiB.
3. **Vectorised RGB565** (`numpy`): `((r>>3)<<11)|((g>>2)<<5)|(b>>3)` → `.astype('<u2').tobytes()`
   is 45 ms → 1.8 ms and byte-identical. Without numpy the pure-Python loop is used as a fallback.
4. **Cached stats.** `nvidia-smi`, `df`, `findmnt` and `hostname` are cached (1–5 s TTL) or replaced with
   kernel sources (`os.uname()`, `/proc/meminfo`).

### Environment variables

| Variable | Default | Meaning |
|----------|---------|---------|
| `TURZX_INTERVAL` | `0.75` | Target seconds between frames (deadline pacing, no drift) |
| `TURZX_BRIGHTNESS` | `30` | Backlight, `0`–`100` (`100` = maximum). Lower is easier on the eyes at night |
| `TURZX_FULL_FRAME` | unset | `1` disables partial updates — escape hatch for firmware that mishandles them |

```bash
# e.g. calmer 2 s cadence via a systemd override
sudo systemctl edit turing-display
#   [Service]
#   Environment=TURZX_INTERVAL=2
```

The loop logs real fps and transfer rate every 30 frames:

```
[INFO] frame rate: 1.33 fps, sent 18 KiB/s
```

---

## Protocol Reference

The CH552T-based Turing Smart Screen uses a 6-byte command header over USB CDC ACM at 115200 baud.

### Command format

```
Byte 0-4:  Encoded coordinate rectangle (see _encode_coords)
Byte 5:     Command ID
Byte 6+:    Payload (command-specific)
```

### Commands

| ID  | Name | Payload | Description |
|-----|------|---------|-------------|
| 101 | RESET | — | Hardware reset (USB re-enumeration) |
| 102 | CLEAR | — | Clear screen to black |
| 108 | SCREEN_OFF | — | Display off |
| 109 | SCREEN_ON | — | Display on |
| 110 | BRIGHTNESS | `level` byte (0–255, inverted) | Set backlight |
| 121 | ORIENTATION | 10-byte payload | Set orientation + resolution |
| 197 | DISPLAY_BITMAP | Raw RGB565 pixel data | Draw image at coordinates |

### Orientation packet (CMD 121)

```
Byte 5:  121
Byte 6:  orientation + 100  (0+100=portrait, 2+100=landscape)
Byte 7-8: width  (big-endian)
Byte 9-10:height (big-endian)
```

### Image data format

- **Pixel format:** RGB565, little-endian (BGR order on some displays)
- **Byte order per pixel:** Low byte first, high byte second
- **Organization:** Left-to-right, top-to-bottom, row-major
- **Chunking:** Sent in row-strip chunks for flow control

### Partial updates

`DISPLAY_BITMAP` takes the target rectangle in its coordinate header, so a region can be redrawn on its
own: send `197` with `(x0, y0, x1, y1)` and then the RGB565 data for **that rectangle only** (row-major,
same as a full frame). This is what makes the panel feel responsive: the host never clocks more than a
few percent of the screen through a 12 Mbps link.

---

## File Reference

| File | Purpose |
|------|---------|
| `monitor.py` | Main application — display driver, stats collector, renderer |
| `install.sh` | One-shot installer (root required) |
| `requirements.txt` | Python dependencies |
| `turing-display.service` | systemd unit for auto-start |

---

## Troubleshooting

### "Display not found"

```bash
lsusb | grep 1a86
```

If you see `1a86:5722`, check:
- The udev rule is installed (`/etc/udev/rules.d/99-turing-display.rules`)
- The device appears as a TTY: `ls /dev/ttyACM*`
- Your user is in the tty group — `uucp` on Arch, `dialout`/`plugdev` on Debian/Ubuntu (re-login after
  adding). The systemd service runs as root, so this only matters for manual runs.

### Panel is black but the service is healthy

An active service with `Connected to /dev/ttyACM0` and no errors is *not* proof the panel is lit — the
controller accepts frames with its backlight off. In order:

1. Check frames really reach the device: `stat -c '%y' /dev/ttyACM0` should keep advancing.
2. Ask for `SCREEN_ON` (109) then `BRIGHTNESS` (110). The monitor sends both at every service start.
3. Re-enumerate the port without touching the cable:
   `echo 0 > /sys/bus/usb/devices/<port>/authorized; sleep 3; echo 1 > .../authorized`
4. Still dark → unplug the panel for ~10 s and use a rear port on the board, not a hub. Firmware wedged
   with the backlight off survives service restarts; only a power cycle fixes it.

### Garbled / scrambled display

- Set `TURZX_FULL_FRAME=1` to rule partial updates out; if it clears up, report the rectangle bounds
- Some displays expect BGR byte order in RGB565 — try swapping bytes in `_image_to_rgb565()`
- Leave hardware flow control off (`rtscts=False`) — enabling it needs RTS/CTS wired on the panel

### No NVIDIA GPU stats

The monitor gracefully skips GPU stats when `nvidia-smi` is not available or returns no data.

### Permission denied on /dev/ttyACM0

```bash
# Arch / Omarchy — the tty group is uucp
sudo usermod -a -G uucp $USER
# Debian / Ubuntu / Fedora
sudo usermod -a -G dialout $USER
# Then log out and back in
```

If still denied, the udev rule may not have been triggered:

```bash
sudo udevadm control --reload-rules
sudo udevadm trigger
```

---

## Architecture

```
┌──────────────┐     ┌──────────────────┐     ┌───────────────────┐
│  TuringDisplay│     │  SystemStats     │     │ DashboardRenderer │
│  (serial I/O) │     │  (/proc, smi)    │     │  (Pillow draw)    │
├──────────────┤     ├──────────────────┤     ├───────────────────┤
│ open/close   │     │ cpu_percent()    │     │ render(stats)     │
│ send_command │     │ ram()            │     │  → Image          │
│ send_image   │◄────│ disk()           │◄────│  → RGB565 bytes   │
│ reset/clear  │     │ net()            │     │                   │
│ set_bright…  │     │ disk_io()        │     │                   │
│ set_orient…  │     │ gpu_stats()      │     │                   │
└──────────────┘     └──────────────────┘     └───────────────────┘
```

- `SystemStats` reads all metrics from `/proc` and `nvidia-smi`
- `DashboardRenderer` composes a 480×320 image using Pillow
- `TuringDisplay` handles the USB serial protocol and sends RGB565 frames
- Main loop runs on a paced deadline (`TURZX_INTERVAL`, default 0.75 s) and sends only dirty rectangles

---

## License

This project is licensed under the **GNU General Public License v3.0** — see the [LICENSE](LICENSE) file for details.

It is a fork of [faridx82-sys/turing-turz-3.5inch](https://github.com/faridx82-sys/turing-turz-3.5inch). Forks, issues and pull requests are welcome; any redistribution or derivative work has to stay under GPL-3.0.