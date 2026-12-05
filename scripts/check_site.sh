#!/usr/bin/env bash
# Content checks the Jekyll build does not catch. Usage: scripts/check_site.sh [site-root]
# Exit 0: clean. Exit 1: a mistake was found. Exit 2: the check could not read the site.
set -euo pipefail
shopt -s nullglob
root="${1:-.}"
fail=0
en_dash=$'\xe2\x80\x93' # U+2013 as UTF-8 bytes, so the match does not depend on the locale
pubs="$root/publications.markdown"
posts=("$root"/_posts/*.markdown "$root"/_posts/*.md)
[[ -f $pubs ]] || { echo "check_site: $pubs not found" >&2; exit 2; }
((${#posts[@]})) || { echo "check_site: no posts in $root/_posts" >&2; exit 2; }

# search <message> <grep args...>: a match is a mistake; a grep error stops the check.
search() {
  local msg=$1 rc=0
  shift
  LC_ALL=C grep -n "$@" || rc=$?
  case $rc in
    0) echo "check_site: $msg" >&2; fail=1 ;;
    1) ;;
    *) echo "check_site: grep failed (exit $rc)" >&2; exit 2 ;;
  esac
}

# Page ranges in publications use a plain hyphen ("pp. 309-316"), never an en dash.
search "publications.markdown: write page ranges with a plain hyphen (309-316), not an en dash" \
  -E "[0-9] *${en_dash} *[0-9]" "$pubs"

# Links in news posts open in the same tab, like every other post link.
search "_posts: drop {:target=\"_blank\"} from post links" \
  -E '\{: *target=' "${posts[@]}"

exit "$fail"
