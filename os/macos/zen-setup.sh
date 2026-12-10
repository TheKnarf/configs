#!/usr/bin/env bash
set -euo pipefail

if [[ "$(uname)" != "Darwin" ]]; then
	echo "Zen setup requires macOS." >&2
	exit 1
fi

echo "- Setting up Zen extensions"

# Store policies outside Zen.app so they survive browser updates.
defaults write app.zen-browser.zen EnterprisePoliciesEnabled -bool true

# This replaces the complete ExtensionSettings dictionary. Add more Firefox
# add-on ID/dictionary pairs below to manage additional extensions.
# normal_installed installs automatically but allows disabling the extension.
# 1Password: https://addons.mozilla.org/firefox/addon/1password-x-password-manager/
# Vimium: https://addons.mozilla.org/firefox/addon/vimium-ff/
# React Developer Tools: https://addons.mozilla.org/firefox/addon/react-devtools/
# Raindrop.io: https://addons.mozilla.org/firefox/addon/raindropio/
defaults write app.zen-browser.zen ExtensionSettings -dict \
	'"{d634138d-c276-4fc8-924b-40a0ea21d284}"' '{
		installation_mode = normal_installed;
		install_url = "https://addons.mozilla.org/firefox/downloads/latest/1password-x-password-manager/latest.xpi";
	}' \
	'"{d7742d87-e61d-4b78-b8a1-b469842139fa}"' '{
		installation_mode = normal_installed;
		install_url = "https://addons.mozilla.org/firefox/downloads/latest/vimium-ff/latest.xpi";
	}' \
	'@react-devtools' '{
		installation_mode = normal_installed;
		install_url = "https://addons.mozilla.org/firefox/downloads/latest/react-devtools/latest.xpi";
	}' \
	'jid0-adyhmvsP91nUO8pRv0Mn2VKeB84@jetpack' '{
		installation_mode = normal_installed;
		install_url = "https://addons.mozilla.org/firefox/downloads/latest/raindropio/latest.xpi";
	}'

echo "  Zen extension policies applied. Fully quit and reopen Zen to install; check about:policies for errors."

echo "- Setting up Zen workspace shortcuts"

# Zen caches shortcuts in memory and can overwrite external edits on exit.
if pgrep -x zen >/dev/null; then
	echo "  Quit Zen, then rerun this script to apply workspace shortcuts."
	exit 0
fi

if ! command -v jq >/dev/null; then
	echo "  jq is required to merge Zen shortcuts (installed by the Brewfile)." >&2
	exit 1
fi

BASEDIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
found_profile=false

# Apply to existing profiles only; profile directory names vary by machine.
for profile in "$HOME/Library/Application Support/zen/Profiles/"*/; do
	[[ -d "$profile" ]] || continue
	found_profile=true
	target="${profile}customKeys.json"
	shortcuts_tmp="$(mktemp "${target}.XXXXXX")"
	if [[ -e "$target" ]]; then
		# Replace our two bindings while preserving all other custom shortcuts.
		if ! jq -e -s '
			if length == 2 and all(.[]; type == "object") then
				.[0] + .[1]
			else error("Expected shortcut objects") end
		' "$target" "$BASEDIR/zen-keybindings.json" > "$shortcuts_tmp"; then
			rm -f "$shortcuts_tmp"
			exit 1
		fi
	else
		cp "$BASEDIR/zen-keybindings.json" "$shortcuts_tmp"
	fi
	if [[ -e "$target" ]] && cmp -s "$target" "$shortcuts_tmp"; then
		rm -f "$shortcuts_tmp"
		continue
	fi
	mv "$shortcuts_tmp" "$target"
	echo "  Applied Control+H/L workspace shortcuts: $target"
done

if [[ "$found_profile" == false ]]; then
	echo "  Launch and quit Zen once, then rerun this script to apply workspace shortcuts."
fi
