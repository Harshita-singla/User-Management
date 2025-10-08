#!/bin/bash

# Check if script is run as root
if [ "$(id -u)" -ne 0 ]; then
    echo "Please run as root."
    exit 1
fi

# Remove files
rm -rf /opt/linux_user_manager
rm -f /usr/local/bin/usermgr

# Prompt about log file
read -p "Do you want to remove the log file at /var/log/user_mgmt.log? [y/N] " choice
if [[ "$choice" =~ ^[Yy]$ ]]; then
    rm -f /var/log/user_mgmt.log
fi

echo "Uninstallation complete."
