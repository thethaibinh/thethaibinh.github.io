#!/usr/bin/env bash
# Drives scripts/check_site.sh against a clean site and each mistake it must refuse, in a UTF-8 and a C locale.
set -euo pipefail
check="$(dirname "$0")/check_site.sh"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

site() { # site <name> <publications line> <post line>
  mkdir -p "$tmp/$1/_posts"
  printf '%s\n' "$2" > "$tmp/$1/publications.markdown"
  printf '%s\n' "$3" > "$tmp/$1/_posts/2026-01-01-a.markdown"
}
expect() { # expect <exit code> <site> <text the output must hold, or ""> <case name>
  local out rc=0
  out=$(bash "$check" "$tmp/$2" 2>&1) || rc=$?
  [ "$rc" = "$1" ] || { echo "FAIL ($LC_ALL): $4 - exit $rc, want $1: $out"; exit 1; }
  [ -z "$3" ] || grep -qF -- "$3" <<<"$out" || { echo "FAIL ($LC_ALL): $4 - wrong reason: $out"; exit 1; }
}

en_dash=$'\xe2\x80\x93' # U+2013, written as bytes so this file holds no en dash itself
link='See the [program](https://example.com)'
site clean "Vision${en_dash}Language, pp. 309-316, 2024." "$link."
site dash "pp. 309${en_dash}316, 2024." "$link."
site spaced_dash "pp. 309 ${en_dash} 316, 2024." "$link."
site tab 'pp. 309-316, 2024.' "$link{:target=\"_blank\"}."
site spaced_tab 'pp. 309-316, 2024.' "$link{: target=\"_blank\"}."
site no_publications 'pp. 309-316, 2024.' "$link."
rm "$tmp/no_publications/publications.markdown"
site no_posts 'pp. 309-316, 2024.' "$link."
rm "$tmp/no_posts/_posts/2026-01-01-a.markdown"

for LC_ALL in C.UTF-8 C; do
  export LC_ALL
  expect 0 clean "" "clean site"
  expect 1 dash "not an en dash" "en dash page range"
  expect 1 spaced_dash "not an en dash" "spaced en dash page range"
  expect 1 tab "drop {:target" "post link with target=_blank"
  expect 1 spaced_tab "drop {:target" "post link with spaced target=_blank"
  expect 2 no_publications "not found" "site with no publications.markdown"
  expect 2 no_posts "no posts" "site with no posts"
done
echo "PASS: check_site.sh"
