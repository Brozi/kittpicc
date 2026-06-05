#!/usr/bin/env bash
# kitpick installer
# Creates ~/.config/kitpick/, symlinks scripts, copies example config.

set -e

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
KITPICK_DIR="${KITPICK_DIR:-$HOME/.config/kitpick}"

echo "Installing kitpick to $KITPICK_DIR ..."

mkdir -p "$KITPICK_DIR/sessions"
mkdir -p "$KITPICK_DIR/templates"

# Symlink scripts dir so updates to the repo are reflected immediately
if [ -L "$KITPICK_DIR/scripts" ]; then
    rm "$KITPICK_DIR/scripts"
fi
ln -s "$REPO_DIR/scripts" "$KITPICK_DIR/scripts"

# Copy template
cp "$REPO_DIR/templates/session.template" "$KITPICK_DIR/templates/session.template"

# Create kitpick.toml if it doesn't exist
if [ ! -f "$KITPICK_DIR/kitpick.toml" ]; then
    cp "$REPO_DIR/kitpick.example.toml" "$KITPICK_DIR/kitpick.toml"
    echo "Created $KITPICK_DIR/kitpick.toml from example — edit it to add your sessions."
else
    echo "Skipped kitpick.toml (already exists)."
fi

# Make all scripts executable
chmod +x "$REPO_DIR/scripts/"*.sh

echo ""
echo "Done. Add the following line to your kitty.conf:"
echo ""
cat "$REPO_DIR/kitty.conf.snippet"
