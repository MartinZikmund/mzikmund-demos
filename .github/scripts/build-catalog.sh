#!/usr/bin/env bash
# Usage: build-catalog.sh <host-demos.json> <stage>
#
# Prints the published demos.json: the host's demos (as built, plus downloadSizeMb) followed by one
# entry per staged standalone app with "kind": "app", built from standalone/<name>/demo.json.
# Run from the repository root, after stage.sh.
set -euo pipefail
shopt -s nullglob

host_catalog=$1
stage=$2
repo="${GITHUB_SERVER_URL:-https://github.com}/${GITHUB_REPOSITORY:-MartinZikmund/mzikmund-demos}"
ref="${GITHUB_SHA:-main}"

apps='[]'
for app in "$stage"/standalone/*/; do
	name=$(basename "$app")
	meta="standalone/$name/demo.json"
	if ! jq -e '(.title | type == "string" and length > 0) and (.height | type == "number")' "$meta" > /dev/null; then
		echo "::error::$meta needs a non-empty \"title\" and a numeric \"height\"." >&2
		exit 1
	fi

	apps=$(jq --arg name "$name" --arg source "$repo/tree/$ref/standalone/$name" \
		--argjson size "$(cat "$app/size-mb")" --slurpfile meta "$meta" \
		'. + [{
			name: $name,
			kind: "app",
			title: $meta[0].title,
			description: ($meta[0].description // ""),
			height: $meta[0].height,
			sourceUrl: $source,
			downloadSizeMb: $size
		}]' <<< "$apps")
done

jq --argjson size "$(cat "$stage/host/size-mb")" --argjson apps "$apps" \
	'map(. + { downloadSizeMb: $size }) + $apps' "$host_catalog"
