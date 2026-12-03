#!/usr/bin/env bash
set -euo pipefail

script_dir="$(CDPATH="" cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
repo_root="$(CDPATH="" cd "$script_dir/../../.." && pwd)"
temp_dir="$(mktemp -d)"
feature_path="$temp_dir/feature with 'quotes' and \\backslash"

cleanup() {
    rm -f -- "$feature_path"
    rmdir -- "$temp_dir"
}
trap cleanup EXIT

ln -s "$repo_root/specs/001-article-review-inbox" "$feature_path"
export SPECIFY_INIT_DIR="$repo_root"
export SPECIFY_FEATURE_DIRECTORY="$feature_path"
export SPECIFY_FEATURE_NO_PERSIST=1

for script in check-prerequisites.sh setup-plan.sh setup-tasks.sh; do
    if [[ "$script" == "check-prerequisites.sh" ]]; then
        output="$(bash "$script_dir/$script" --paths-only)"
    else
        output="$(bash "$script_dir/$script")"
    fi
    if [[ "$output" != *"FEATURE_DIR: $feature_path"* ]]; then
        printf 'Incorrect feature path from %s:\n%s\n' "$script" "$output" >&2
        exit 1
    fi
done

printf 'Feature paths with spaces, quotes, and backslashes are preserved.\n'
