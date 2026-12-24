#!/usr/bin/env bash
# Usage: publish-standalone.sh <output>
#
# Publishes every standalone/<name>/ app to <output>/<name>. Run from the repository root.
# Each app builds from its own folder, so its own global.json applies.
set -euo pipefail
shopt -s nullglob

out=$(realpath -m "$1")

for dir in standalone/*/; do
	name=$(basename "$dir")
	if ! [[ $name =~ ^[a-z0-9][a-z0-9-]*$ ]]; then
		echo "::error::standalone/$name: use lowercase letters, digits and dashes, it becomes part of the URL."
		exit 1
	fi

	projects=("$dir"*.csproj)
	if [ ${#projects[@]} -ne 1 ]; then
		echo "::error::standalone/$name needs exactly one .csproj, found ${#projects[@]}."
		exit 1
	fi

	if [ ! -f "$dir/demo.json" ]; then
		echo "::error::standalone/$name has no demo.json. See 'Add a standalone app' in README.md."
		exit 1
	fi

	echo "::group::Publish standalone/$name"
	(cd "$dir" && dotnet publish "$(basename "${projects[0]}")" -c Release -f net11.0-browserwasm -o "$out/$name")
	echo "::endgroup::"
done
