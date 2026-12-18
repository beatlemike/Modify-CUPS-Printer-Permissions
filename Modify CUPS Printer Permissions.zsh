#!/bin/zsh --no-rcs

####################################################################################################
#
# Modify CUPS Printer Permissions
#
####################################################################################################
#
# Description
#
#   Restores /etc/cups/cupsd.conf from system defaults, then grants standard users full
#   printer control across all CUPS policies. Removes all AuthType and Require user
#   restrictions from <Limit> blocks, and adds CUPS-Add-Modify-Printer to the Create-Job
#   Limit. Also sets system.print.admin to allow in the macOS authorizationdb.
#   Does not affect <Location> block restrictions.
#
####################################################################################################
#
# HISTORY
#
#   Version 1.0.0, 12.17.2026, Mike Fredette (@beatlemike)
#
####################################################################################################

####################################################################################################
#
# Global Variables
#
####################################################################################################

conf="/etc/cups/cupsd.conf"
default="/etc/cups/cupsd.conf.default"
backup="/etc/cups/cupsd.conf.backup.$(/bin/date +%Y%m%d-%H%M%S)"
log_dir="/Library/Logs/ORG"
log_name="Modify CUPS Printer Permissions $(/bin/date "+%Y-%m-%d %H.%M.%S").log"
logfile="$log_dir/$log_name"

####################################################################################################
#
# Functions
#
####################################################################################################

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# Logging
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

# Logs a timestamped message to terminal and log file
logMe() {
    local msg="$1"
    local notimestamp="$2"

    if [[ -z "$msg" || -n "$notimestamp" ]]; then
        echo "$msg"
        [[ -n "$logfile" ]] && echo "$msg" >> "$logfile"
        return
    fi

    local ts
    ts=$(date "+%b %e %T")

    echo "$ts $msg"
    [[ -n "$logfile" ]] && echo "$ts $msg" >> "$logfile"
}

# Logs a success message
logSuccess() {
    logMe "✅ $1"
}

# Logs an error message
logError() {
    logMe "❌ $1"
}

# Logs the closing banner and exits with the given code
exitScript() {
    logMe ""
    logMe "================================================================" "banner"
    if [[ "$1" -eq 0 ]]; then
        logMe " ✅ Modify CUPS Printer Permissions Complete" "banner"
    else
        logMe " ❌ Modify CUPS Printer Permissions Failed ($1)" "banner"
    fi
    logMe "================================================================" "banner"

    exit "$1"
}

####################################################################################################
#
# Do The Thing
#
####################################################################################################

/bin/mkdir -p "$log_dir"
logMe ""
logMe "================================================================" "banner"
logMe " Modify CUPS Printer Permissions" "banner"
logMe "================================================================" "banner"
logMe ""

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# Backup existing configuration
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

if [[ -f "$conf" ]]; then
    logMe "Creating backup..."
    if /bin/cp "$conf" "$backup"; then
        logSuccess "$backup"
        logMe ""
        logMe "------------------------------------------------" "banner"
        logMe ""
    else
        logError "Failed to create backup."
        exitScript 1
    fi
else
    logMe "No existing cupsd.conf to backup, skipping."
    logMe ""
    logMe "------------------------------------------------" "banner"
    logMe ""
fi

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# Restore cupsd.conf from system default
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

logMe "Restoring cupsd.conf from system default..."

if [[ ! -f "$default" ]]; then
    logError "cupsd.conf.default not found."
    exitScript 1
fi

if /bin/cp "$default" "$conf"; then
    logSuccess "cupsd.conf restored."
    logMe ""
    logMe "------------------------------------------------" "banner"
    logMe ""
else
    logError "Failed to restore cupsd.conf."
    exitScript 1
fi

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# Add CUPS-Add-Modify-Printer to Create-Job Limit
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

logMe "Adding CUPS-Add-Modify-Printer to Create-Job Limit..."

if ! /usr/bin/grep -qE "^[[:space:]]*<Limit Create-Job.*CUPS-Add-Modify-Printer" "$conf"; then
    if /usr/bin/sed -i '' \
        's|^\([[:space:]]*<Limit Create-Job.*Validate-Job\)>|\1 CUPS-Add-Modify-Printer>|' \
        "$conf"; then
        logSuccess "Added: CUPS-Add-Modify-Printer"
        logMe ""
        logMe "------------------------------------------------" "banner"
        logMe ""
    else
        logError "Failed to add CUPS-Add-Modify-Printer."
        exitScript 1
    fi
else
    logSuccess "Already present, skipping."
    logMe ""
    logMe "------------------------------------------------" "banner"
    logMe ""
fi

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# Remove AuthType and Require from all <Limit> blocks
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

logMe "Removing AuthType and Require restrictions from all Limit blocks..."

if /usr/bin/awk '
    /^[[:space:]]*<Limit /   { in_limit=1 }
    /^[[:space:]]*<\/Limit>/ { in_limit=0 }
    in_limit && /^[[:space:]]*(AuthType|Require)/ { next }
    { print }
' "$conf" > "${conf}.tmp" && /bin/mv "${conf}.tmp" "$conf"; then
    logSuccess "Restrictions removed."
    logMe ""
    logMe "------------------------------------------------" "banner"
    logMe ""
else
    logError "Failed to remove restrictions."
    exitScript 1
fi

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# Validate configuration
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

logMe "Validating cupsd.conf..."

if /usr/sbin/cupsd -t -c "$conf" >> "$logfile" 2>&1; then
    logSuccess "cupsd.conf is valid."
    logMe ""
    logMe "------------------------------------------------" "banner"
    logMe ""
else
    logError "Validation failed, restoring backup."
    /bin/cp "$backup" "$conf"
    /bin/launchctl kickstart -k system/org.cups.cupsd
    exitScript 1
fi

# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #
# Grant standard users printer admin rights in authorizationdb
# # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # # #

logMe "Updating authorizationdb..."

if /usr/bin/security authorizationdb write system.print.admin allow > /dev/null 2>&1; then
    logSuccess "system.print.admin set to allow."
    logMe ""
    logMe "------------------------------------------------" "banner"
    logMe ""
else
    logError "Failed to update authorizationdb."
    exitScript 1
fi

####################################################################################################
#
# Exit
#
####################################################################################################

logMe "Restarting CUPS..."
/bin/launchctl kickstart -k system/org.cups.cupsd

exitScript 0
