<img src="Repair%20Print%20Permissions%20Icon.png" alt="Repair Print Permissions" width="128">

# Modify CUPS Printer Permissions
![platform][platform-Jamf-shield] ![language][language-zshell-shield]

**macOS** script for use in **Jamf** that restores `/etc/cups/cupsd.conf` from system defaults
and removes all authentication restrictions from `<Limit>` blocks, granting standard users
full printer control across all CUPS policies.

---

## Overview

| [Modify CUPS Printer Permissions.zsh] | Creates Backup | Restores Default | Adds Permission | Removes Auth Restrictions | Updates authorizationdb | Validates Config | Restarts CUPS |
|---------------------------------------|:--------------:|:----------------:|:---------------:|:-------------------------:|:-----------------------:|:----------------:|:-------------:|
|                                       | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ | ✅ |

[Modify CUPS Printer Permissions.zsh]: Modify%20CUPS%20Printer%20Permissions.zsh

---

## Table of Contents

- [What It Does](#what-it-does)
- [Where It Looks](#where-it-looks)
- [How It Works](#how-it-works)
- [Usage](#usage)
- [Notes for Developers](#notes-for-developers)

---

## What It Does

- Creates a timestamped backup of `/etc/cups/cupsd.conf`
- Restores `/etc/cups/cupsd.conf` from `/etc/cups/cupsd.conf.default`
- Adds `CUPS-Add-Modify-Printer` to the `Create-Job` limit across all policies
- Removes all `AuthType` and `Require` restrictions from all `<Limit>` blocks
- Sets `system.print.admin` to `allow` in the macOS `authorizationdb`
- Validates and restarts CUPS

---

## Where It Looks

**Configuration file:**
```
/etc/cups/cupsd.conf
```

**System-level paths:**
- `/etc/cups/cupsd.conf.default`
- `/etc/cups/cupsd.conf.backup.YYYYMMDD-HHMMSS`

**Log file:**
```
/Library/Logs/ORG/Modify CUPS Printer Permissions <date>.log
```

---

## How It Works

1. **Back up existing configuration**
   - Copies `/etc/cups/cupsd.conf` to a timestamped backup
   - Skipped gracefully if no `cupsd.conf` exists

2. **Restore from system default**
   - Copies `/etc/cups/cupsd.conf.default` over `cupsd.conf`
   - Ensures a clean, known-good base regardless of prior customizations

3. **Add `CUPS-Add-Modify-Printer` to Create-Job Limit**
   - Appends `CUPS-Add-Modify-Printer` to the `<Limit Create-Job ... Validate-Job>` line
   - Skipped if already present

4. **Remove `AuthType` and `Require` from all `<Limit>` blocks**
   - Strips those lines from every `<Limit>` block across all three policies (`default`, `authenticated`, `kerberos`)
   - `<Location>` blocks are not modified

5. **Validate the configuration**
   - Runs `cupsd -t` against the modified file
   - On failure, restores the backup and restarts CUPS

6. **Update `authorizationdb`**
   - Sets `system.print.admin` to `allow` so macOS does not prompt standard users for admin credentials when modifying printer settings

7. **Restart CUPS**
   - Applies all changes via `launchctl kickstart -k system/org.cups.cupsd`

---

## Usage

Intended to be deployed as a Jamf policy:

- Must be run as root
- No logged-in user required
- No additional parameters

---

## Notes for Developers

- Backups are timestamped, so repeated runs won't overwrite prior backups
- If no existing `cupsd.conf` is found, the backup step is skipped gracefully
- `<Location>` block restrictions are not modified — `/admin/conf` and `/admin/log` remain protected
- `cupsd -t` output is captured to the log file; validation failure triggers an automatic backup restore and CUPS restart before exiting

---

<!-- LINKS AND IMAGES -->
[platform-Jamf-shield]: https://img.shields.io/badge/platform-Jamf-blue
[language-zshell-shield]: https://img.shields.io/badge/language-zshell-green
