#!/usr/bin/env bash
# Pakai: release_sql.sh <tag vX.Y.Z> <owner/repo> <file-apk>
# Mencetak SQL untuk ditempel di Supabase SQL Editor.
set -euo pipefail

tag=$1 repo=$2 apk=$3
[[ $tag =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "Tag harus vX.Y.Z: $tag" >&2; exit 1; }
size=$(awk -v b="$(stat -c %s "$apk")" 'BEGIN { printf "%.1f", b / 1048576 }')
url="https://github.com/$repo/releases/download/$tag/risuumik.apk"

cat <<SQL
begin;
update public.app_releases set is_latest = false where is_latest;
insert into public.app_releases (version, apk_universal_url, universal_size_mb, is_latest)
values ('$tag', '$url', $size, true)
on conflict (version) do update set
  apk_universal_url = excluded.apk_universal_url,
  universal_size_mb = excluded.universal_size_mb,
  is_latest = true;
commit;
SQL
