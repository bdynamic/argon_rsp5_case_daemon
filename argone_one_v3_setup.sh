#!/bin/bash

################################################################################
# Argon ONE V3 M2 Case Setup Script for Arch Linux ARM
# For Raspberry Pi 5 with Argon ONE V3 M2 NVMe Case
# Includes fan control, power button, and I2C configuration
################################################################################

set -e

echo "============================================"
echo " Argon Case Setup for Arch Linux ARM"
echo " Raspberry Pi 5"
echo "============================================"
echo

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Helper functions
log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check if running as root/sudo
if [ "$EUID" -ne 0 ]; then
    log_error "Please run as root (sudo $0)"
    exit 1
fi

# Variables
INSTALLATIONFOLDER=/etc/argon
CHECKDEVICE="one"  # Default ArgonOne
CONFIG=/boot/config.txt
FIRMWARE=""

# Check if Raspberry Pi 5
is_pifive() {
    grep -q "^Revision\s*:\s*[ 123][0-9a-fA-F][0-9a-fA-F]4[0-9a-fA-F][0-9a-fA-F][0-9a-fA-F]$" /proc/cpuinfo
    return $?
}

# Check if running on Pi5
if ! is_pifive; then
    log_warn "This doesn't appear to be a Raspberry Pi 5."
    echo -n "Continue anyway? (y/n): "
    read -r answer
    if [ "$answer" != "y" ] && [ "$answer" != "Y" ]; then
        echo "Installation cancelled."
        exit 0
    fi
fi

# Check config.txt path
if [ -e /boot/firmware/config.txt ]; then
    FIRMWARE=/firmware
    CONFIG=/boot${FIRMWARE}/config.txt
fi

log_info "Using config.txt: $CONFIG"

# Create installation directory
if [ ! -d "$INSTALLATIONFOLDER" ]; then
    mkdir -p "$INSTALLATIONFOLDER"
    chmod 755 "$INSTALLATIONFOLDER"
fi

################################################################################
# System Preparation
################################################################################

log_info "Installing required packages..."

# Arch Linux packages
PACKAGES="python python-smbus i2c-tools smartmontools python-pip"

# Install python-gpiod via pip (required for Argon daemon)
log_info "Installing python-gpiod via pip..."
pip install --break-system-packages gpiod 2>/dev/null || log_warn "Could not install gpiod"

# Try to install python-gpio (AUR package)
if command -v yay &> /dev/null; then
    log_info "Attempting to install python-gpio from AUR..."
    yay -S --noconfirm python-gpio 2>/dev/null || log_warn "Could not install python-gpio"
elif command -v paru &> /dev/null; then
    log_info "Attempting to install python-gpio from AUR..."
    paru -S --noconfirm python-gpio 2>/dev/null || log_warn "Could not install python-gpio"
else
    log_warn "No AUR helper found. python-gpio must be installed manually."
fi

# Install base packages
for pkg in $PACKAGES; do
    if ! pacman -Qi "$pkg" &> /dev/null; then
        pacman -S --noconfirm "$pkg" || log_warn "Could not install $pkg"
    else
        log_info "$pkg is already installed"
    fi
done

################################################################################
# I2C and UART Activation
################################################################################

log_info "Enabling I2C and UART..."

# Function to set config variables
set_config_var() {
    if ! grep -q -E "$1=$2" "$3"; then
        echo "$1=$2" | tee -a "$3" > /dev/null
        log_info "Added: $1=$2 to $3"
    else
        log_info "$1=$2 already present in $3"
    fi
}

# Enable I2C
if ! grep -q "^dtparam=i2c_arm=on" "$CONFIG"; then
    echo "dtparam=i2c_arm=on" >> "$CONFIG"
    log_info "I2C enabled in config.txt"
fi

# Enable UART for Pi5
if is_pifive; then
    set_config_var "dtparam=uart0" "on" "$CONFIG"
else
    set_config_var "enable_uart" "1" "$CONFIG"
fi

# NVMe support for Pi5
if is_pifive; then
    set_config_var "dtparam" "nvme" "$CONFIG"
    set_config_var "dtparam=pciex1_gen" "3" "$CONFIG"
    set_config_var "usb_max_current_enable" "1" "$CONFIG"
fi

# Load I2C modules
if ! lsmod | grep -q "i2c_dev"; then
    modprobe i2c-dev
    echo "i2c-dev" >> /etc/modules-load.d/i2c.conf
    log_info "I2C kernel module enabled"
fi

################################################################################
# Argon Scripts Installation
################################################################################

log_info "Installing Argon configuration scripts..."

# Script paths
configscript=$INSTALLATIONFOLDER/argon-config
fanconfigscript=$INSTALLATIONFOLDER/argonone-fanconfig.sh
powerbuttonscript=$INSTALLATIONFOLDER/argononed.py
daemonconfigfile=/etc/argononed.conf
daemonfanservice=/usr/lib/systemd/system/argononed.service
shutdownscript=/usr/lib/systemd/system-shutdown/argon-shutdown.sh
uninstallscript=$INSTALLATIONFOLDER/argon-uninstall.sh

# Get the directory where this script is located
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Copy local scripts
if [ -d "$SCRIPT_DIR/scripts" ]; then
    log_info "Copying scripts from local directory..."
    cp "$SCRIPT_DIR/scripts/argonone-fanconfig.sh" "$fanconfigscript" 2>/dev/null || log_error "Failed to copy fanconfig script"
    cp "$SCRIPT_DIR/scripts/argononed.py" "$powerbuttonscript" 2>/dev/null || log_error "Failed to copy daemon script"
    cp "$SCRIPT_DIR/scripts/argonpowerbutton.py" "$INSTALLATIONFOLDER/" 2>/dev/null || log_error "Failed to copy powerbutton script"
    cp "$SCRIPT_DIR/scripts/argonregister.py" "$INSTALLATIONFOLDER/" 2>/dev/null || log_error "Failed to copy register script"
    cp "$SCRIPT_DIR/scripts/argonsysinfo.py" "$INSTALLATIONFOLDER/" 2>/dev/null || log_error "Failed to copy sysinfo script"

    # Create shutdown script (simple version)
    cat > "$shutdownscript" << 'SHUTDOWNEOF'
#!/bin/bash
# Argon shutdown script - turn off fan on shutdown
if [ -f /etc/argon/argononed.py ]; then
    /usr/bin/python /etc/argon/argononed.py FANOFF
fi
SHUTDOWNEOF

    chmod 755 "$fanconfigscript" 2>/dev/null || true
    chmod 755 "$powerbuttonscript" 2>/dev/null || true
    chmod 755 "$shutdownscript" 2>/dev/null || true

    log_info "Local scripts installed successfully"
else
    log_error "Scripts directory not found. Please ensure scripts/ directory exists alongside this installer."
    exit 1
fi

################################################################################
# Fan Daemon Configuration
################################################################################

log_info "Creating fan daemon service..."

# Create systemd service
cat > "$daemonfanservice" << 'EOF'
[Unit]
Description=Argon Fan and Button Daemon
After=multi-user.target

[Service]
Type=simple
Restart=always
RestartSec=10
ExecStart=/usr/bin/python -u /etc/argon/argononed.py SERVICE
StandardOutput=journal
StandardError=journal

[Install]
WantedBy=multi-user.target
EOF

# Create default fan configuration if not exists
if [ ! -f "$daemonconfigfile" ]; then
    cat > "$daemonconfigfile" << 'EOF'
#
# Argon Fan Speed Configuration (CPU)
#
# Format: Temperature=FanSpeed
# Temperature in Celsius, FanSpeed in Percent (30-100)
#
55=30
60=55
65=100
EOF
    log_info "Default fan configuration created"
fi

################################################################################
# Main Configuration Script
################################################################################

log_info "Creating main configuration script..."

cat > "$configscript" << 'CONFIGEOF'
#!/bin/bash

echo "=========================="
echo " Argon Configuration Tool"
echo "=========================="
echo

mainloop=1
while [ $mainloop -eq 1 ]; do
    echo "Options:"
    echo "  1. Fan Configuration"
    echo "  2. System Information"
    echo "  3. Uninstall"
    echo "  0. Exit"
    echo
    echo -n "Select option (0-3): "
    read -r choice

    case $choice in
        0)
            echo "Goodbye!"
            mainloop=0
            ;;
        1)
            /etc/argon/argonone-fanconfig.sh
            ;;
        2)
            echo
            echo "System Information:"
            echo "-------------------"
            echo -n "CPU Temperature: "
            temp=$(cat /sys/class/thermal/thermal_zone0/temp)
            echo "$((temp/1000))°C"

            if [ -f /sys/class/i2c-adapter/i2c-1/1-001a/hwmon/hwmon*/temp1_input ]; then
                echo -n "Case Temperature: "
                casetemp=$(cat /sys/class/i2c-adapter/i2c-1/1-001a/hwmon/hwmon*/temp1_input 2>/dev/null)
                if [ -n "$casetemp" ]; then
                    echo "$((casetemp/1000))°C"
                else
                    echo "Not available"
                fi
            fi

            echo -n "I2C Status: "
            if i2cdetect -y 1 2>/dev/null | grep -q "1a"; then
                echo "Argon controller detected (0x1a)"
            else
                echo "No controller found"
            fi
            echo
            ;;
        3)
            echo "Uninstall Argon software?"
            echo -n "Are you sure? (y/n): "
            read -r confirm
            if [ "$confirm" = "y" ] || [ "$confirm" = "Y" ]; then
                systemctl stop argononed.service
                systemctl disable argononed.service
                rm -f /usr/lib/systemd/system/argononed.service
                rm -f /etc/argononed.conf
                rm -rf /etc/argon
                rm -f /usr/bin/argon-config
                echo "Uninstallation completed."
                mainloop=0
            fi
            ;;
        *)
            echo "Invalid option"
            ;;
    esac
done
CONFIGEOF

chmod 755 "$configscript"

# Create symlink for easy access
ln -sf "$configscript" /usr/bin/argon-config

################################################################################
# Enable Service
################################################################################

log_info "Enabling and starting Argon daemon..."

systemctl daemon-reload
systemctl enable argononed.service 2>/dev/null || log_warn "Could not enable service"
systemctl start argononed.service 2>/dev/null || log_warn "Could not start service"

################################################################################
# EEPROM Configuration Notice
################################################################################

echo
log_warn "================================================================"
log_warn "IMPORTANT NOTICE ABOUT EEPROM CONFIGURATION:"
log_warn "================================================================"
echo
echo "The EEPROM configuration is NOT automatically modified by this"
echo "script as you are running Arch Linux."
echo
echo "If you need to change EEPROM settings, please boot into"
echo "Raspberry Pi OS and run the following command:"
echo
echo "  sudo rpi-eeprom-config --edit"
echo
echo "Add the following lines (if not present):"
echo "  PSU_MAX_CURRENT=5000     # For Argon ONE V3 with NVMe"
echo "  WAKE_ON_GPIO=1           # Power button support"
echo "  POWER_OFF_ON_HALT=1      # Shutdown support"
echo
if is_pifive; then
    echo "For Raspberry Pi 5 additionally:"
    echo "  PCIE_PROBE=1             # NVMe support"
    echo "  BOOT_ORDER=0xf641        # NVMe boot support"
    echo
fi
log_warn "================================================================"

################################################################################
# Completion
################################################################################

echo
log_info "============================================"
log_info " Installation completed!"
log_info "============================================"
echo
echo "Usage:"
echo "  argon-config    - Open configuration tool"
echo "  systemctl status argononed.service - Check service status"
echo
echo "Fan configuration can be adjusted via 'argon-config'."
echo "Default settings: 55°C=30%, 60°C=55%, 65°C=100%"
echo

# Check if I2C device is available
echo -n "Checking for Argon controller... "
if i2cdetect -y 1 2>/dev/null | grep -q "1a"; then
    echo -e "${GREEN}Found!${NC}"
    echo "The Argon controller has been successfully detected."
else
    echo -e "${YELLOW}Not found${NC}"
    echo "A reboot may be required for I2C to become active."
    echo "After reboot, run 'i2cdetect -y 1' to verify."
fi

echo
echo "A reboot is recommended to activate all changes."
echo -n "Reboot now? (y/n): "
read -r reboot_answer
if [ "$reboot_answer" = "y" ] || [ "$reboot_answer" = "Y" ]; then
    echo "System is rebooting..."
    reboot
fi