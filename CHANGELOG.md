# Changelog

## [1.0.0] - 2025-09-20

### Added
- Initial release of Argon ONE V3 M2 Case daemon for Raspberry Pi 5
- Complete installation script for Arch Linux ARM
- Systemd service configuration optimized for stability
- Fan control with temperature-based speed regulation
- Power button functionality with shutdown/reboot support

### Fixed
- Updated `argonpowerbutton.py` to use modern gpiod v2.x API
- Fixed GPIO chip detection for Raspberry Pi 5
- Resolved service restart loops with proper systemd configuration
- Corrected I2C communication for case controller

### Technical Changes
- Migrated from deprecated gpiod v1.x to modern v2.x API
- Changed GPIO event handling:
  - `gpiod.Chip('4')` → `gpiod.request_lines("/dev/gpiochip0", ...)`
  - `LineEvent.RISING_EDGE` → `EdgeEvent.Type.RISING_EDGE`
  - `lineobj.get_value() == 1` → `request.get_value() == gpiod.line.Value.ACTIVE`
- Improved error handling and logging
- Added proper resource cleanup in GPIO operations

### Documentation
- Comprehensive README with installation instructions
- Git repository setup with appropriate .gitignore
- EEPROM configuration guidelines
- Troubleshooting section with known issues

### Compatibility
- Raspberry Pi 5 (8GB recommended)
- Arch Linux ARM
- Argon ONE V3 M2 Case with M.2 NVMe support
- Modern gpiod library (v2.x)