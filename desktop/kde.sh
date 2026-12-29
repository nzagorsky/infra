#!/usr/bin/env bash
set -euo pipefail

login=(--file /etc/plasmalogin.conf --group Autologin)
locker=(--file kscreenlockerrc --group Daemon)
keys=(Autolock LockOnResume LockOnStart)

case $1 in
    login)
        kwriteconfig6 "${login[@]}" --key Session plasma.desktop
        kwriteconfig6 "${login[@]}" --key User "$2"
        ;;
    desktop)
        for key in "${keys[@]}"; do
            kwriteconfig6 "${locker[@]}" --key "$key" --type bool false
        done
        # Reload an existing session; first login reads the settings from disk.
        if busctl --user status org.kde.screensaver >/dev/null 2>&1; then
            busctl --user call org.kde.screensaver /ScreenSaver org.kde.screensaver configure
        fi
        ;;
    check)
        systemctl is-enabled --quiet plasmalogin
        if [[ $(kreadconfig6 "${login[@]}" --key User) != "$(id -un)" ||
              $(kreadconfig6 "${login[@]}" --key Session) != plasma.desktop ]]; then
            echo "Expected Plasma autologin for the SSH user" >&2
            exit 1
        fi
        for key in "${keys[@]}"; do
            if [[ $(kreadconfig6 "${locker[@]}" --key "$key") != false ]]; then
                echo "Expected KDE $key=false" >&2
                exit 1
            fi
        done
        echo "Plasma autologin and screen lock settings OK"
        ;;
    *) exit 2 ;;
esac
