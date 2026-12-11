#!/usr/bin/env bash
# Usage: upload.sh <dir> <destination-path> <cache-control>
#
# Uploads a staged class folder (see stage.sh) to $ACCOUNT/$CONTAINER under <destination-path>
# ("" for the container root): <dir>/br with Content-Encoding: br, <dir>/raw as is, one batch per
# extension with an explicit Content-Type. HTML goes last, so index.html never points at files
# that aren't there yet.
set -euo pipefail

dir=$1
destination=$2
cache=$3

declare -A types=(
	[wasm]="application/wasm"
	[js]="text/javascript; charset=utf-8"
	[mjs]="text/javascript; charset=utf-8"
	[json]="application/json; charset=utf-8"
	[map]="application/json; charset=utf-8"
	[webmanifest]="application/manifest+json"
	[html]="text/html; charset=utf-8"
	[css]="text/css; charset=utf-8"
	[txt]="text/plain; charset=utf-8"
	[ttf]="font/ttf"
	[otf]="font/otf"
	[woff]="font/woff"
	[woff2]="font/woff2"
	[png]="image/png"
	[svg]="image/svg+xml"
	[ico]="image/x-icon"
	[dat]="application/octet-stream"
	[dll]="application/octet-stream"
	[pdb]="application/octet-stream"
)

for kind in br raw; do
	src="$dir/$kind"
	if [ ! -d "$src" ]; then
		continue
	fi

	exts=$(find "$src" -type f -name '*.*' | sed 's/.*\.//' | sort -u | grep -vx html || true)
	if [ -n "$(find "$src" -type f -name '*.html' -print -quit)" ]; then
		exts="$exts html"
	fi

	for ext in $exts; do
		type="${types[$ext]:-application/octet-stream}"
		args=(--account-name "$ACCOUNT" --auth-mode login
			--destination "$CONTAINER" --source "$src" --pattern "*.$ext"
			--content-type "$type" --content-cache-control "$cache"
			--overwrite --no-progress --only-show-errors)
		if [ -n "$destination" ]; then
			args+=(--destination-path "$destination")
		fi
		if [ "$kind" = br ]; then
			args+=(--content-encoding br)
		fi
		echo "Uploading $kind *.$ext to /${destination} as $type ($cache)"
		az storage blob upload-batch "${args[@]}" > /dev/null
	done
done
