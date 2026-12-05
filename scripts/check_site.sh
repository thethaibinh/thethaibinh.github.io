#!/usr/bin/env bash
# Content checks the Jekyll build does not catch. Usage: scripts/check_site.sh [site-root]
set -euo pipefail
root="${1:-.}"
fail=0

# Page ranges in publications use a plain hyphen ("pp. 309-316"), never an en dash.
if grep -nP '\d\x{2013}\d' "$root/publications.markdown"; then
  echo "check_site: publications.markdown: write page ranges with a plain hyphen (309-316), not an en dash" >&2
  fail=1
fi

# Links in news posts open in the same tab, like every other post link.
if grep -nF '{:target="_blank"}' "$root"/_posts/*.markdown; then
  echo "check_site: _posts: drop {:target=\"_blank\"} from post links" >&2
  fail=1
fi

exit "$fail"
