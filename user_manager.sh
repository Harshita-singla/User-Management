#!/bin/bash

# Configuration
LOG_FILE="/var/log/user_mgmt.log"
TEMP_FILE="/tmp/user_mgmt_temp.$$"
TITLE="User Management Application"
USE_DIALOG=1  # Set to 0 to fall back to text menus

# Check for dialog availability
if ! command -v dialog &> /dev/null; then
    USE_DIALOG=0
fi

display_banner() {
    clear
    figlet -c -w $(tput cols) "   USER MANAGEMENT APPLICATION"
}

# Ensure only root can run this script
check_root() {
    if [ "$(id -u)" -ne 0 ]; then
        show_message "Error" "This script must be run as root. Use sudo."
        exit 1
    fi
}

# Display message based on available interface
show_message() {
    local title="$1"
   local message="$2"

    if [ $USE_DIALOG -eq 1 ]; then
        dialog --title "$title" --msgbox "$message" 10 50
    else
        clear
        echo "==== $title ===="
        echo "$message"
        echo
        read -p "Press [Enter] to continue..."
    fi
}

# Get user input
get_input() {
    local title="$1"
    local prompt="$2"

    if [ $USE_DIALOG -eq 1 ]; then
        dialog --title "$title" --inputbox "$prompt" 10 50 2>"$TEMP_FILE"
        return $?
    else
        clear
        echo "==== $title ===="
        read -p "$prompt: " input
        echo "$input" > "$TEMP_FILE"
        return 0
    fi
}

# Get password input
get_password() {
    local title="$1"
    local prompt="$2"

    if [ $USE_DIALOG -eq 1 ]; then
        dialog --title "$title" --passwordbox "$prompt" 10 50 2>"$TEMP_FILE"
        return $?
    else
        clear
        echo "==== $title ===="
        read -sp "$prompt: " password
        echo
        echo "$password" > "$TEMP_FILE"
        return 0
    fi
}

# Show menu
show_menu() {
    local title="$1"
    local menu_text="$2"
    local options=("${@:3}")

    if [ $USE_DIALOG -eq 1 ]; then
        dialog --title "$title" --menu "$menu_text" 15 50 10 "${options[@]}" 2>"$TEMP_FILE"
        return $?
    else
        clear
        echo "==== $title ===="
        echo "$menu_text"
        echo

        local i=1
        local menu_items=()
        for item in "${options[@]}"; do
            if [ $((i%2)) -eq 1 ]; then
                echo "$i) ${options[$i]}"
                menu_items+=("$i")
            fi
            ((i++))
        done

        echo
        read -p "Enter your choice [${menu_items[*]}]: " choice

        for item in "${options[@]}"; do
            if [[ "$item" == "$choice" ]]; then
                echo "$choice" > "$TEMP_FILE"
                return 0
            fi
        done

        return 1
    fi
}

# Initialize logging
init_logging() {
    [ ! -f "$LOG_FILE" ] && touch "$LOG_FILE"
    chmod 600 "$LOG_FILE"
}

# Log actions
log_action() {
    echo "$(date '+%Y-%m-%d %H:%M:%S') - $1" >> "$LOG_FILE"
}

validate_username() {
    local username=$1
    # Most flexible yet secure validation
    if [[ ! "$username" =~ ^[a-zA-Z_][a-zA-Z0-9_-]{0,31}$ ]]; then
        show_message "Error" "Username rules:
- Start with a letter (a-z, A-Z) or underscore
- Can contain letters, numbers, hyphens or underscores
- Must be 1-32 characters long
Examples: Arpita, arpita_1, User-2"
        return 1
    fi
    return 0
}

# Validate password
validate_password() {
    local password=$1
    if [ ${#password} -lt 8 ]; then
        show_message "Error" "Password must be at least 8 characters long."
        return 1
    fi
    return 0
}

# Add User Functionality
add_user() {
    while true; do
        get_input "Add User" "Enter username"
        [ $? -ne 0 ] && return
        username=$(cat "$TEMP_FILE")

        if validate_username "$username"; then
            if id "$username" &>/dev/null; then
                show_message "Error" "User $username already exists."
                continue
            fi
            break
        fi
    done

    while true; do
        get_password "Add User" "Enter password for $username"
        [ $? -ne 0 ] && return
        password=$(cat "$TEMP_FILE")

        if validate_password "$password"; then
            break
        fi
    done

    # Create user
    useradd -m -s /bin/bash "$username" 2>"$TEMP_FILE"
    if [ $? -eq 0 ]; then
        echo "$username:$password" | chpasswd
        show_message "Success" "User $username created successfully."
        log_action "Added user: $username"
    else
        show_message "Error" "Failed to create user: $(cat $TEMP_FILE)"
    fi
}

# Delete User Functionality
delete_user() {
    get_input "Delete User" "Enter username to delete"
    [ $? -ne 0 ] && return
    username=$(cat "$TEMP_FILE")

    if ! id "$username" &>/dev/null; then
        show_message "Error" "User $username does not exist."
        return
    fi

    if show_menu "Confirm" "Delete user $username and their home directory?" \
        "1" "Yes, delete with home directory" \
        "2" "No, keep home directory" \
        "3" "Cancel"; then

        choice=$(cat "$TEMP_FILE")
        case $choice in
            1)
                userdel -r "$username" 2>"$TEMP_FILE"
                if [ $? -eq 0 ]; then
                    show_message "Success" "User $username deleted successfully."
                    log_action "Deleted user: $username (with home directory)"
                else
                    show_message "Error" "Failed to delete user: $(cat $TEMP_FILE)"
                fi
                ;;
            2)
                userdel "$username" 2>"$TEMP_FILE"
                if [ $? -eq 0 ]; then
                    show_message "Success" "User $username deleted (home directory preserved)."
                    log_action "Deleted user: $username (home directory preserved)"
                else
                    show_message "Error" "Failed to delete user: $(cat $TEMP_FILE)"
                fi
                ;;
        esac
    fi
}

# Modify User Functionality
modify_user() {
    get_input "Modify User" "Enter username to modify"
    [ $? -ne 0 ] && return
    username=$(cat "$TEMP_FILE")

    if ! id "$username" &>/dev/null; then
        show_message "Error" "User $username does not exist."
        return
    fi

    while true; do
        if show_menu "Modify User" "Choose what to modify for $username" \
            "1" "Change Password" \
            "2" "Change Shell" \
            "3" "Change Groups" \
	    "4" "Set Password Expiry" \
            "5" "Return to Main Menu"; then

            choice=$(cat "$TEMP_FILE")
            case $choice in
                1)
                    while true; do
                        get_password "Change Password" "Enter new password for $username"
                        [ $? -ne 0 ] && break

                        password=$(cat "$TEMP_FILE")
                        if validate_password "$password"; then
                            echo "$username:$password" | chpasswd
                            show_message "Success" "Password changed for $username."
                            log_action "Changed password for: $username"
                            break
                        fi
                    done
                    ;;
                2)
                    get_input "Change Shell" "Enter new shell path (e.g. /bin/bash)" "/bin/bash"
                    [ $? -ne 0 ] && continue

                    shell=$(cat "$TEMP_FILE")
                    if [ -x "$shell" ]; then
                        usermod -s "$shell" "$username"
                        show_message "Success" "Shell changed to $shell for $username."
                        log_action "Changed shell to $shell for: $username"
                    else
                        show_message "Error" "$shell is not a valid shell."
                    fi
                    ;;
                3)
                    get_input "Change Groups" "Enter comma-separated groups (e.g. sudo,users)"
                    [ $? -ne 0 ] && continue

                    groups=$(cat "$TEMP_FILE")
                    usermod -G "$groups" "$username" 2>"$TEMP_FILE"
                    if [ $? -eq 0 ]; then
                        show_message "Success" "Groups changed for $username."
                        log_action "Changed groups to $groups for: $username"
                    else
                        show_message "Error" "Failed to change groups: $(cat $TEMP_FILE)"
                    fi
                    ;;
                4)
			get_input "Set Password Expiry" "Enter number of days until password expires (0 to disable)"
                    [ $? -ne 0 ] && continue

                    days=$(cat "$TEMP_FILE")
                    if [[ "$days" =~ ^[0-9]+$ ]]; then
                        chage -M "$days" "$username" 2>"$TEMP_FILE"
                        if [ $? -eq 0 ]; then
                            show_message "Success" "Password expiry set to $days days for $username."
                            log_action "Set password expiry to $days days for: $username"
                        else
                            show_message "Error" "Failed to set password expiry: $(cat $TEMP_FILE)"
                        fi
                    else
                        show_message "Error" "Please enter a valid number of days."
                    fi
                    ;;
                5)

                    break
                    ;;
            esac
        else
            break
	fi
     done
}
# List Users Functionality
list_users() {
    getent passwd | awk -F: '{print $1}' | sort > "$TEMP_FILE"

    if [ $USE_DIALOG -eq 1 ]; then
        dialog --title "System Users" --textbox "$TEMP_FILE" 20 60
    else
        clear
        echo "==== System Users ===="
        cat "$TEMP_FILE" | more
        read -p "Press [Enter] to continue..."
    fi

    log_action "Viewed user list"
}

# Lock/Unlock User Functionality
lock_user() {
    get_input "Lock/Unlock User" "Enter username"
    [ $? -ne 0 ] && return
    username=$(cat "$TEMP_FILE")

    if ! id "$username" &>/dev/null; then
        show_message "Error" "User $username does not exist."
        return
    fi

    if show_menu "Lock/Unlock User" "Choose action for $username" \
        "1" "Lock Account" \
        "2" "Unlock Account" \
        "3" "Cancel"; then

        choice=$(cat "$TEMP_FILE")
        case $choice in
            1)
                usermod -L "$username" 2>"$TEMP_FILE"
                if [ $? -eq 0 ]; then
                    show_message "Success" "User $username locked successfully."
                    log_action "Locked user: $username"
                else
                    show_message "Error" "Failed to lock user: $(cat $TEMP_FILE)"
                fi
                ;;
            2)
                usermod -U "$username" 2>"$TEMP_FILE"
                if [ $? -eq 0 ]; then
                    show_message "Success" "User $username unlocked successfully."
                    log_action "Unlocked user: $username"
                else
                    show_message "Error" "Failed to unlock user: $(cat $TEMP_FILE)"
                fi
                ;;
        esac
    fi
}

# Main Menu
main_menu() {
   display_banner
   while true; do
        if show_menu "$TITLE" "Main Menu" \
            "1" "Add User" \
            "2" "Delete User" \
            "3" "Modify User" \
            "4" "List Users" \
	    "5" "Lock/Unlock User" \
            "6" "Exit"; then

            choice=$(cat "$TEMP_FILE")
            case $choice in
                1) add_user ;;
                2) delete_user ;;
                3) modify_user ;;
                4) list_users ;;
		5) lock_user ;;
                6) break ;;
            esac
        else
            break
        fi
    done
}

# Cleanup
cleanup() {
    [ -f "$TEMP_FILE" ] && rm -f "$TEMP_FILE"
}

# Main Execution
trap cleanup EXIT
check_root
init_logging
main_menu
