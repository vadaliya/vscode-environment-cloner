: <<'HEADER'
====================================================================
 VS Code Clone Tool (CLI) – v8
 Author : Bhargav Vadaliya
 Purpose: Backup and restore complete VS Code environment
          (settings, profiles, state, extensions)

 This tool creates a portable backup of VS Code and restores it
 on another system to make VS Code feel identical.

 Icon credit:
 vscode icon by Manojkumar Muthukumar - iconscout.com

 Built as EXE using PS2EXE (Windows GUI version)
====================================================================
HEADER

#!/usr/bin/env bash
set -e

USER_DIR="$HOME/.config/Code/User"
BACKUP_ROOT="$HOME/VSCode_Backups"
TIMESTAMP=$(date +"%d-%m-%Y_%H-%M-%S")

clear
echo "=============================================================="
echo "              VS Code Clone Tool (Linux Edition)"
echo "=============================================================="
echo ""
echo "This tool backs up and restores your VS Code environment."
echo "Works across Linux ↔ Windows using the same zip."
echo ""

mkdir -p "$BACKUP_ROOT"

echo "Choose an option:"
echo "  1) Backup VS Code"
echo "  2) Restore VS Code"
echo ""
read -p "Enter choice (1 or 2): " MODE

# ------------------------------------------------------------
# BACKUP
# ------------------------------------------------------------
if [ "$MODE" = "1" ]; then

    echo ""
    echo "Backup Type:"
    echo "  1) Full Backup (recommended)"
    echo "  2) Custom Backup"
    read -p "Choose option: " BTYPE

    BACKUP="$BACKUP_ROOT/VSCode_Backup_$TIMESTAMP"
    mkdir -p "$BACKUP/deep_state"

    echo ""
    echo "Backup location: $BACKUP"
    echo ""

    BACKUP_SETTINGS=true
    BACKUP_STATE=true
    BACKUP_EXT=true

    if [ "$BTYPE" = "2" ]; then
        read -p "Backup settings/keybindings/snippets? (y/n): " ans
        [[ "$ans" != "y" ]] && BACKUP_SETTINGS=false

        read -p "Backup profiles & global state? (y/n): " ans
        [[ "$ans" != "y" ]] && BACKUP_STATE=false

        read -p "Backup extensions list? (y/n): " ans
        [[ "$ans" != "y" ]] && BACKUP_EXT=false
    fi

    echo ""

    if $BACKUP_SETTINGS; then
        echo "→ Saving settings..."
        cp "$USER_DIR/settings.json" "$BACKUP" 2>/dev/null || true
        cp "$USER_DIR/keybindings.json" "$BACKUP" 2>/dev/null || true
        cp -r "$USER_DIR/snippets" "$BACKUP" 2>/dev/null || true
    fi

    if $BACKUP_STATE; then
        echo "→ Saving profiles and global state..."
        cp -r "$USER_DIR/globalStorage" "$BACKUP/deep_state" 2>/dev/null || true
        cp -r "$USER_DIR/profiles" "$BACKUP/deep_state" 2>/dev/null || true
    fi

    if $BACKUP_EXT; then
        echo "→ Exporting extensions list..."
        code --list-extensions --show-versions > "$BACKUP/extensions.txt"
    fi

    echo "→ Creating zip..."
    zip -r "$BACKUP.zip" "$BACKUP" >/dev/null

    echo ""
    echo "✅ Backup completed: $BACKUP.zip"
    echo ""
fi

# ------------------------------------------------------------
# RESTORE
# ------------------------------------------------------------
if [ "$MODE" = "2" ]; then

    echo ""
    read -p "Enter full path to the backup zip file: " ZIP

    if [ ! -f "$ZIP" ]; then
        echo "❌ File not found!"
        exit 1
    fi

    TEMP="/tmp/vscode_restore"
    rm -rf "$TEMP"
    unzip "$ZIP" -d "$TEMP" >/dev/null

    ROOT=$(find "$TEMP" -maxdepth 1 -type d -name "VSCode_Backup_*")

    echo ""
    echo "Starting restore..."
    echo ""

    pkill code 2>/dev/null || true

    if [ -f "$ROOT/settings.json" ]; then
        echo "→ Restoring settings..."
        cp "$ROOT/settings.json" "$USER_DIR"
    fi

    if [ -f "$ROOT/keybindings.json" ]; then
        cp "$ROOT/keybindings.json" "$USER_DIR"
    fi

    if [ -d "$ROOT/snippets" ]; then
        cp -r "$ROOT/snippets" "$USER_DIR"
    fi

    if [ -d "$ROOT/deep_state" ]; then
        echo "→ Restoring profiles and global state..."
        cp -r "$ROOT/deep_state/"* "$USER_DIR"
    fi

    if [ -f "$ROOT/extensions.txt" ]; then
        echo "→ Reinstalling extensions..."
        TOTAL=$(wc -l < "$ROOT/extensions.txt")
        COUNT=1
        while read ext; do
            echo "   Installing ($COUNT/$TOTAL): $ext"
            code --install-extension "$ext" >/dev/null
            COUNT=$((COUNT+1))
        done < "$ROOT/extensions.txt"
    fi

    echo ""
    echo "✅ Restore completed!"
    echo ""
fi
