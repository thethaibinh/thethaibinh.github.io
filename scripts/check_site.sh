#!/usr/bin/env bash
# Content checks the Jekyll build does not catch. Usage: scripts/check_site.sh [site-root] [built-site]
# Exit 0: clean. Exit 1: a mistake was found. Exit 2: the check could not read the site.
set -euo pipefail
shopt -s nullglob globstar
root="${1:-.}"
fail=0
pubs="$root/publications.markdown"
posts=("$root"/_posts/**/*.markdown "$root"/_posts/**/*.md)
[[ -f $pubs ]] || { echo "check_site: $pubs not found" >&2; exit 2; }
ranges=("$pubs")
if [[ -f $root/about.markdown ]]; then ranges+=("$root/about.markdown"); fi # it lists publications and dates too
((${#posts[@]})) || { echo "check_site: no posts in $root/_posts" >&2; exit 2; }
pages=()
if (($# >= 2)); then # the built site was given: scan its pages too
  built=$2
  [[ -d $built ]] || { echo "check_site: built site '$built' not found" >&2; exit 2; }
  pages=("$built"/**/*.html)
  ((${#pages[@]})) || { echo "check_site: no .html pages in built site $built" >&2; exit 2; }
fi

# search <message> <grep args...>: a match is a mistake; a grep error stops the check.
# grep runs in the C locale, and every non-ASCII character is written as its UTF-8 bytes.
search() {
  local msg=$1 rc=0
  shift
  LC_ALL=C grep -Hn "$@" || rc=$?
  case $rc in
    0) echo "check_site: $msg" >&2; fail=1 ;;
    1) ;;
    *) echo "check_site: grep failed (exit $rc)" >&2; exit 2 ;;
  esac
}

# Number ranges on the Publications and About pages use a plain hyphen ("pp. 309-316", "2012 - 2017"), never a dash.
# Kramdown turns "--" into an en dash.
gap="([[:space:]]|"$'\xc2\xa0'")*"
dash="("$'\xe2\x80\x93'"|"$'\xe2\x80\x94'"|--|&ndash;|&mdash;|&#8211;|&#x2013;)"
search "publications.markdown, about.markdown: write number ranges with a plain hyphen (309-316), not a dash" \
  -E "[0-9]${gap}${dash}${gap}[0-9]" "${ranges[@]}"

# Links in news posts open in the same tab, like every other post link.
search "_posts: drop target=\"_blank\" from post links" \
  -E 'target[[:space:]]*=' "${posts[@]}"

# A mistyped Liquid key, such as site.data.papers.<paper>.<link>, renders an empty link without failing the build.
((${#pages[@]} == 0)) || search "built site: a link or image has an empty address; check the Liquid key it reads" \
  -iE "(^|[[:space:]])(href|src)[[:space:]]*=[[:space:]]*(\"\"|'')" "${pages[@]}"

exit "$fail"
