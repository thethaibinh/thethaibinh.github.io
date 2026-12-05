#!/usr/bin/env bash
# Drives scripts/check_site.sh against a clean site and against each mistake it must refuse.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
check="$here/check_site.sh"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

site() { # site <name> <publications line> <post line>
  mkdir -p "$tmp/$1/_posts"
  printf '%s\n' "$2" > "$tmp/$1/publications.markdown"
  printf '%s\n' "$3" > "$tmp/$1/_posts/2026-01-01-a.markdown"
}
en_dash=$'\xe2\x80\x93' # U+2013, written as bytes so this file holds no en dash itself
site clean 'pp. 309-316, 2024.' 'See the [program](https://example.com).'
site dash "pp. 309${en_dash}316, 2024." 'See the [program](https://example.com).'
site tab 'pp. 309-316, 2024.' 'See the [program](https://example.com){:target="_blank"}.'

bash "$check" "$tmp/clean" >/dev/null 2>&1 || { echo "FAIL: clean site was refused"; exit 1; }
if bash "$check" "$tmp/dash" >/dev/null 2>&1; then echo "FAIL: en dash page range passed"; exit 1; fi
if bash "$check" "$tmp/tab" >/dev/null 2>&1; then echo "FAIL: post link with target=_blank passed"; exit 1; fi
echo "PASS: check_site.sh"
