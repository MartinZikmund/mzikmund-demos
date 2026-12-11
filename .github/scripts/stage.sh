#!/usr/bin/env bash
# Usage: stage.sh <wwwroot> <stage>
#
# Sorts a published Uno WebAssembly app for upload:
#   <stage>/immutable/{br,raw}  content-hashed paths: package_<hash>/ and fingerprinted _framework/ files
#   <stage>/entry/{br,raw}      everything else: index.html, uno-config.js, service-worker.js, ...
# Files Uno precompressed go up as their Brotli bytes (br), the rest as they are (raw).
# Also writes <stage>/plan.tsv (class, encoding, path), <stage>/size-mb (the compressed download size)
# and <stage>/package (the package folder uno-config.js references).
# demos.json is skipped: the workflow builds the published catalog itself.
set -euo pipefail

src=$1
stage=$2

mkdir -p "$stage"/{immutable,entry}/{br,raw}
: > "$stage/plan.tsv"
total=0

cd "$src"
while IFS= read -r -d '' f; do
	f=${f#./}
	if [ "$f" = demos.json ]; then
		continue
	fi

	if [ -f "$f.br" ]; then
		kind=br
		from="$f.br"
	else
		kind=raw
		from="$f"
	fi
	total=$((total + $(stat -c %s "$from")))

	# Same rule as Uno's service worker: the package folder is named after a hash of its content,
	# and the .NET SDK fingerprints _framework files as name.<10 chars>.ext.
	if [[ $f == package_*/* || $f =~ ^_framework/.*\.[a-z0-9]{10}\.[a-z0-9]+$ ]]; then
		class=immutable
	else
		class=entry
	fi

	mkdir -p "$stage/$class/$kind/$(dirname "$f")"
	cp "$from" "$stage/$class/$kind/$f"
	printf '%s\t%s\t%s\n' "$class" "$kind" "$f" >> "$stage/plan.tsv"
done < <(find . -type f ! -name '*.br' ! -name '*.gz' -print0 | sort -z)

package=$(grep -o 'package_[0-9a-f]*' uno-config.js | head -n 1)
if [ -z "$package" ]; then
	echo "::error::$src/uno-config.js references no package folder."
	exit 1
fi
echo "$package" > "$stage/package"

awk -v b="$total" 'BEGIN { printf "%.1f\n", b / 1000000 }' > "$stage/size-mb"
echo "$src: $(cut -f1 "$stage/plan.tsv" | sort | uniq -c | tr -s ' ' | tr '\n' ',' | sed 's/,$//'), $(cat "$stage/size-mb") MB"
