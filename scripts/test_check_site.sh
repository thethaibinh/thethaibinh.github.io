#!/usr/bin/env bash
# Drives scripts/check_site.sh against a clean site and against each mistake it must refuse.
set -euo pipefail
check="$(dirname "$0")/check_site.sh"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

site() { # site <name> <publications line> <post line> [post file name]
  mkdir -p "$tmp/$1/_posts/$(dirname "${4:-a.markdown}")"
  printf '%s\n' "$2" > "$tmp/$1/publications.markdown"
  printf '%s\n' "$3" > "$tmp/$1/_posts/${4:-a.markdown}"
  printf '%s\n' "2012 - 2017" > "$tmp/$1/about.markdown"
}
expect() { # expect <exit code> <site> <text the output must hold, or ""> <case name> [built site]
  local out rc=0
  local args=("$tmp/$2")
  (($# < 5)) || args+=("${5:+$tmp/$5}") # a fifth argument, even "", is passed as the built site
  out=$(bash "$check" "${args[@]}" 2>&1) || rc=$?
  [ "$rc" = "$1" ] || { echo "FAIL: $4 - exit $rc, want $1: $out"; exit 1; }
  [ -z "$3" ] || grep -qF -- "$3" <<<"$out" || { echo "FAIL: $4 - wrong reason: $out"; exit 1; }
}

# Non-ASCII characters are written as bytes, so this file holds none itself.
en_dash=$'\xe2\x80\x93' em_dash=$'\xe2\x80\x94' nbsp=$'\xc2\xa0'
ok_pub='pp. 309-316, 2024.'
link='See the [program](https://example.com)'
site clean "Vision${en_dash}Language, ${ok_pub}" "$link."
site dash "pp. 309${en_dash}316, 2024." "$link."
site spaced_dash "pp. 309 ${en_dash} 316, 2024." "$link."
site nbsp_dash "pp. 309${nbsp}${en_dash}${nbsp}316, 2024." "$link."
site em_dash "pp. 309${em_dash}316, 2024." "$link."
site double_hyphen 'pp. 309--316, 2024.' "$link."
site html_dash 'pp. 309&ndash;316, 2024.' "$link."
site tab "$ok_pub" "$link{:target=\"_blank\"}."
site spaced_tab "$ok_pub" "$link{: target=\"_blank\"}."
site class_tab "$ok_pub" "$link{:.ext target=\"_blank\"}."
site html_tab "$ok_pub" '<a href="https://example.com" target="_blank">program</a>'
site md_post_tab "$ok_pub" "$link{:target=\"_blank\"}." b.md
site nested_post_tab "$ok_pub" "$link{:target=\"_blank\"}." 2025/c.markdown
site about_dash "$ok_pub" "$link."
printf '%s\n' "2012 ${en_dash} 2017" > "$tmp/about_dash/about.markdown"
site no_about "$ok_pub" "$link."
rm "$tmp/no_about/about.markdown"
site no_publications "$ok_pub" "$link."
rm "$tmp/no_publications/publications.markdown"
site no_posts "$ok_pub" "$link."
rm "$tmp/no_posts/_posts/a.markdown"
site unreadable_post "$ok_pub" "$link."
mkdir "$tmp/unreadable_post/_posts/dir.md" # grep cannot read a folder named like a post

built() { # built <name> <page line>: a one-page built site
  mkdir -p "$tmp/$1/news"
  printf '%s\n' "$2" > "$tmp/$1/news/post.html"
}
built built_ok '<a data-href="" href="https://example.com">paper</a>'
built built_href '<a href="">paper</a>'
built built_src '<img src="" alt="badge">'
built built_single "<a href=''>paper</a>"
built built_spaced '<a href = "">paper</a>'
built built_upper '<a HREF="">paper</a>'
mkdir -p "$tmp/built_no_pages"
printf 'body {}\n' > "$tmp/built_no_pages/style.css"

expect 0 clean "" "clean site"
expect 0 clean "" "clean built site" built_ok
for name in built_href built_src built_single built_spaced built_upper; do
  expect 1 clean "empty address" "built page: $name" "$name"
done
expect 2 clean "not found" "built site folder missing" built_missing
expect 2 clean "no .html pages" "built site with no pages" built_no_pages
expect 2 clean "not found" "built site given as an empty argument" ""
for name in dash spaced_dash nbsp_dash em_dash double_hyphen html_dash about_dash; do
  expect 1 "$name" "not a dash" "page range: $name"
done
for name in tab spaced_tab class_tab html_tab md_post_tab nested_post_tab; do
  expect 1 "$name" "drop target=" "post link: $name"
done
expect 2 no_publications "not found" "site with no publications.markdown"
expect 2 no_about "not found" "site with no about.markdown"
expect 2 no_posts "no posts" "site with no posts"
expect 2 unreadable_post "grep failed" "post grep cannot read"
echo "PASS: check_site.sh"
