# [Argon ONE V3 M2 Case](https://www.google.com/search?client=ubuntu-sn&channel=fs&q=Argon+ONE+V3+M2+Case) for Raspberry Pi 5

This is a complete installation solution for the **[Argon ONE V3 M2 NVMe Case](https://www.google.com/search?client=ubuntu-sn&channel=fs&q=Argon+ONE+V3+M2+Case)** fan control and power button daemon on Arch Linux ARM for Raspberry Pi 5.

## What's Included

- `argone_one_v3_setup.sh` - Complete installation script for Argon ONE V3 M2 Case
- `scripts/` - All required Python scripts for daemon functionality
  - `argononed.py` - Main daemon script
  - `argonpowerbutton.py` - Power button monitoring (updated for gpiod v2.x)
  - `argonregister.py` - I2C communication
  - `argonsysinfo.py` - System information
  - `argon-config` - Configuration tool
  - `argonone-fanconfig.sh` - Fan configuration utility

## Installation

### Method 1: Direct Git Clone (Recommended)

1. **Clone repository:**
   ```bash
   git clone git@github.com:bdynamic/argon_rsp5_case_daemon.git
   cd argon_rsp5_case_daemon
   ```

2. **Run installer:**
   ```bash
   sudo ./argone_one_v3_setup.sh
   ```

### Method 2: Copy Files

1. **Copy to server:**
   ```bash
   rsync -av argon_rsp5_case_daemon/ user@server:/tmp/argon_install/
   ```

2. **Run installer:**
   ```bash
   sudo /tmp/argon_install/argone_one_v3_setup.sh
   ```

## Features

### Hardware Support
- **Fan Control**: Automatic temperature-based fan speed control
- **Power Button**: Shutdown and reboot functionality via power button
- **I2C Communication**: Proper I2C setup for case controller
- **NVMe Support**: M.2 NVMe drive configuration for Pi 5

### Software Integration
- **Dependencies**: Automatic installation of all required packages
- **Service Management**: Proper systemd service configuration
- **Arch Linux**: Optimized for Arch Linux ARM package management
- **Logging**: Complete journal logging for troubleshooting

## Usage After Installation

- **Configuration tool**: `argon-config`
- **Service status**: `systemctl status argononed.service`
- **Service logs**: `journalctl -u argononed.service`

## Default Fan Settings

- 55°C = 30% fan speed
- 60°C = 55% fan speed
- 65°C = 100% fan speed

## EEPROM Configuration

**IMPORTANT**: This script does NOT modify EEPROM settings automatically. For full functionality, manually configure EEPROM by booting into Raspberry Pi OS and running:

```bash
sudo rpi-eeprom-config --edit
```

Add these settings:
```
PSU_MAX_CURRENT=5000     # For Argon ONE V3 with NVMe
WAKE_ON_GPIO=1           # Power button support
POWER_OFF_ON_HALT=1      # Shutdown support
PCIE_PROBE=1             # NVMe support (Pi5)
BOOT_ORDER=0xf641        # NVMe boot support (Pi5)
```

## Verification

After installation, verify the daemon is running:

```bash
# Check service status
systemctl status argononed.service

# Check Python process
ps aux | grep argononed.py

# Check I2C controller
sudo i2cdetect -y 1
# Should show device at address 1a

# Check temperature and fan
argon-config
```

## Files Created

- `/etc/argon/` - Main installation directory
- `/etc/argononed.conf` - Fan configuration file
- `/usr/lib/systemd/system/argononed.service` - Systemd service
- `/usr/bin/argon-config` - Configuration tool symlink

## Troubleshooting

If the daemon still doesn't work:

1. Check I2C is enabled: `sudo i2cdetect -y 1`
2. Check service logs: `sudo journalctl -u argononed.service`
3. Verify dependencies: `python -c "import gpiod; print('OK')"`
4. Manual test: `sudo python /etc/argon/argononed.py SERVICE`

### Known Issues & Fixes

**GPIO API Compatibility**: This version includes updated `argonpowerbutton.py` that uses the modern gpiod v2.x API instead of the deprecated v1.x API. This fixes power button functionality on newer systems.

**Service Restart Loops**: The systemd service configuration has been optimized to prevent restart loops that were common with the original daemon.

## Argon ONE V3 M2 Case Compatibility

This installer is specifically designed for:
- **Product**: Argon ONE V3 M2 Case for Raspberry Pi 5
- **Features**: M.2 NVMe SSD support, active cooling, power button
- **OS**: Arch Linux ARM
- **Hardware**: Raspberry Pi 5 (8GB recommended)

**Note**: This case includes M.2 NVMe slot, active fan cooling, and GPIO-based power button functionality.