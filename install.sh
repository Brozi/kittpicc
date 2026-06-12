#!/usr/bin/env bash
# kittpicc installer
# Recommended: clone to ~/.local/share/kittpicc and run from there.
# Creates ~/.config/kittpicc/, symlinks scripts, copies example config.

set -e

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
KITTPICC_DIR="${KITTPICC_DIR:-$HOME/.config/kittpicc}"

echo "Installing kittpicc to $KITTPICC_DIR ..."

mkdir -p "$KITTPICC_DIR/sessions"
mkdir -p "$KITTPICC_DIR/templates"

# Symlink scripts dir so updates to the repo are reflected immediately
if [ -L "$KITTPICC_DIR/scripts" ]; then
    rm "$KITTPICC_DIR/scripts"
fi
ln -s "$REPO_DIR/scripts" "$KITTPICC_DIR/scripts"

# Copy template
cp "$REPO_DIR/templates/session.template" "$KITTPICC_DIR/templates/session.template"

# Create kittpicc.toml if it doesn't exist
if [ ! -f "$KITTPICC_DIR/kittpicc.toml" ]; then
    cp "$REPO_DIR/kittpicc.example.toml" "$KITTPICC_DIR/kittpicc.toml"
    echo "Created $KITTPICC_DIR/kittpicc.toml from example — edit it to add your sessions."
else
    echo "Skipped kittpicc.toml (already exists)."
fi

# Seed the kittpicc-config session so the picker isn't empty on first launch
if [ ! -f "$KITTPICC_DIR/sessions/kittpicc-config.kitty-session" ]; then
    cp "$REPO_DIR/templates/kittpicc-config.kitty-session" "$KITTPICC_DIR/sessions/kittpicc-config.kitty-session"
    echo "Created starter session: kittpicc config (opens kittpicc.toml in nvim)."
fi

# Make all scripts executable
chmod +x "$REPO_DIR/scripts/"*.sh

echo ""
echo "Done. Add the following line to your kitty.conf:"
echo ""
cat "$REPO_DIR/kitty.conf.snippet"
