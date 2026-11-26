#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 1 || -z "$1" ]]; then
    echo "Usage: $0 <mod_name>"
    exit 1
fi

mod_name="$1"

# Ensure the mod name is a directory name, not a path.
if [[ "$mod_name" == */* || "$mod_name" == "." || "$mod_name" == ".." ]]; then
    echo "Error: mod name must be a simple directory name."
    exit 1
fi

# Update the current directory's mods.conf.
printf '\nload_mod_%s = true\n' "$mod_name" >> mods.conf

# Create the mod directory and its files.
mkdir -p -- "$mod_name"
touch "$mod_name/init.lua"
touch "$mod_name/mod.conf"

# Add the mod name to mod.conf.
printf 'name=%s\n' "$mod_name" >> "$mod_name/mod.conf"

echo "Mod '$mod_name' created successfully."

code "$mod_name/init.lua"