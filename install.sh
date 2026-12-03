#!/usr/bin/env bash
# Turing Smart Screen 3.5" monitor — installer for Arch, Debian/Ubuntu, Fedora and pip fallback.
set -euo pipefail

INSTALL_DIR="/usr/local/bin/turing-display"
SERVICE_NAME="turing-display"
DRY_RUN="${DRY_RUN:-0}"

run() {
    if [ "$DRY_RUN" = "1" ]; then
        echo "    [dry-run] $*"
    else
        "$@"
    fi
}

echo "==> Turing Smart Screen 3.5\" Monitor — Installation"
echo ""

# Root check (system paths, udev, systemd)
if [ "$(id -u)" -ne 0 ] && [ "$DRY_RUN" != "1" ]; then
    echo "This installer needs root: sudo bash install.sh" >&2
    exit 1
fi

# --- Dependencies -------------------------------------------------------------
echo "[1/4] Installing python dependencies..."
if command -v pacman >/dev/null 2>&1; then
    echo "  distro: Arch (pacman)"
    run pacman -S --needed --noconfirm python python-pyserial python-pillow python-numpy
elif command -v apt-get >/dev/null 2>&1; then
    echo "  distro: Debian/Ubuntu (apt)"
    run apt-get update -qq
    if ! run apt-get install -y -qq python3 python3-serial python3-pil python3-numpy; then
        echo "  apt packages unavailable, falling back to pip"
        run pip3 install --break-system-packages pyserial Pillow numpy
    fi
elif command -v dnf >/dev/null 2>&1; then
    echo "  distro: Fedora (dnf)"
    run dnf install -y python3 python3-pyserial python3-pillow python3-numpy
else
    echo "  distro: unknown, using pip"
    run pip3 install pyserial Pillow numpy
fi
echo "  OK"

# --- udev rule ----------------------------------------------------------------
echo "[2/4] Installing udev rule for display access..."
# The panel's tty group differs per distro: uucp on Arch, dialout/plugdev on Debian,
# dialout on Fedora. Pick the first one that exists on this system.
TTY_GROUP=""
for g in uucp dialout plugdev; do
    if getent group "$g" >/dev/null 2>&1; then TTY_GROUP="$g"; break; fi
done
TTY_GROUP="${TTY_GROUP:-dialout}"
echo "  tty group: $TTY_GROUP"

if [ "$DRY_RUN" = "1" ]; then
    echo "    [dry-run] write /etc/udev/rules.d/99-turing-display.rules (GROUP=\"$TTY_GROUP\")"
else
    cat > /etc/udev/rules.d/99-turing-display.rules << RULE
# Turing Smart Screen / USB monitor (WCH CH552T)
ACTION=="add", SUBSYSTEM=="tty", ATTRS{idVendor}=="1a86", ATTRS{idProduct}=="5722", MODE="0660", GROUP="$TTY_GROUP"
RULE
    udevadm control --reload-rules 2>/dev/null || true
    udevadm trigger 2>/dev/null || true
    if [ -n "${SUDO_USER:-}" ]; then
        usermod -a -G "$TTY_GROUP" "$SUDO_USER" 2>/dev/null || true
    fi
fi
echo "  OK"

# --- Copy files ---------------------------------------------------------------
echo "[3/4] Installing application to $INSTALL_DIR..."
run mkdir -p "$INSTALL_DIR"
run install -m 755 monitor.py "$INSTALL_DIR/monitor.py"
echo "  OK"

# --- Systemd service ----------------------------------------------------------
echo "[4/4] Installing systemd service..."
run cp turing-display.service /etc/systemd/system/
run systemctl daemon-reload
run systemctl enable "$SERVICE_NAME.service"
echo "  OK"

echo ""
echo "==> Installation complete!"
echo ""
echo "  Start now:  systemctl start $SERVICE_NAME"
echo "  Status:     systemctl status $SERVICE_NAME"
echo "  Logs:       journalctl -u $SERVICE_NAME -f"
echo ""
echo "  The service runs as root, so it needs no group membership."
echo "  Only manual runs (python3 monitor.py) need '$TTY_GROUP' — re-login after adding it."
echo ""
echo "  If the display is not detected:"
echo "    - USB connection (lsusb should show 1a86:5722)"
echo "    - The port appears as /dev/ttyACM* or /dev/ttyUSB*"
