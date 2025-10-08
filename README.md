# Ubuntu User Management System

A simple, menu-driven user management tool for Ubuntu systems with both graphical and text-based interfaces.

## Features

- Add users with home directories
- Delete users (with or without home directory)
- Modify user properties (password, shell, groups)
- List all system users
- Comprehensive logging
- Input validation
- Root permission checking
- Fallback to text menus if dialog is not available

## Installation

1. Clone or download the repository
2. Run the installation script:
   ```bash
   sudo ./install.sh
   ```

## Usage

After installation, simply run:
```bash
sudo usermgr
```

Or directly:
```bash
sudo /opt/linux_user_manager/user_manager.sh
```

## Interface Options

The script will automatically use:
1. `dialog` if installed (recommended)
2. Simple text menus if dialog is not available

## Uninstallation

To remove the tool:
```bash
sudo ./uninstall.sh
```

## Logging

All actions are logged to `/var/log/user_mgmt.log` with timestamp and action details.
