#!/bin/bash

# Check if script is run as root
if [ "$(id -u)" -ne 0 ]; then
    echo "Please run as root."
    exit 1
fi

# Install dialog if not present
if ! command -v dialog &> /dev/null; then
    apt update && apt install -y dialog
fi

# Create the script directory
mkdir -p /opt/linux_user_manager

# Copy the script
cp user_manager.sh /opt/linux_user_manager/
chmod +x /opt/linux_user_manager/user_manager.sh

# Create symlink for easy access
ln -sf /opt/linux_user_manager/user_manager.sh /usr/local/bin/usermgr

# Create log file
touch /var/log/user_mgmt.log
chmod 600 /var/log/user_mgmt.log

echo "Installation complete. You can now run:"
echo "1. 'sudo usermgr' to start the user manager"
echo "2. Or use '/opt/linux_user_manager/user_manager.sh'"
