#!/usr/bin/env bash
# Authorize user-writable BrowserThemeColor managed policies for Chromium browsers.
# Invoked via pkexec ONLY after explicit user confirmation in BrowserM3SettingsPage.qml.
set -euo pipefail
umask 022

target_uid="${PKEXEC_UID:-$(id -u)}"
if [[ ! "$target_uid" =~ ^[0-9]+$ ]] || [[ "$target_uid" -eq 0 ]]; then
    echo "Refusing to run without a non-root PKEXEC_UID / target user" >&2
    exit 1
fi

target_user="$(id -nu -- "$target_uid")"
target_group="$(id -ng -- "$target_uid")"

primary_color="${1:-#b8c6ed}"
if [[ ! "$primary_color" =~ ^#[0-9A-Fa-f]{6}$ ]]; then
    primary_color="#b8c6ed"
fi

policy_dirs=(
    /etc/opt/chrome/policies/managed
    /etc/opt/edge/policies/managed
    /etc/brave/policies/managed
    /etc/chromium/policies/managed
)

for dir in "${policy_dirs[@]}"; do
    mkdir -p -- "$dir"
    policy_file="$dir/nyxuri-theme.json"
    if [[ -L "$policy_file" ]]; then
        echo "Refusing to overwrite symlink: $policy_file" >&2
        exit 1
    fi
    tmp_file="$(mktemp --tmpdir="$dir" ".nyxuri-theme.XXXXXX")"
    printf '{\n  "BrowserThemeColor": "%s"\n}\n' "$primary_color" > "$tmp_file"
    chown -- "$target_user:$target_group" "$tmp_file"
    chmod 0644 "$tmp_file"
    mv -f -- "$tmp_file" "$policy_file"
done
