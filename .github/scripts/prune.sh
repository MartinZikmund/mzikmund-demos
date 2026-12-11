#!/usr/bin/env bash
# Usage: prune.sh <prefix> <stage> [keep]
#
# Deletes old builds of one app from $ACCOUNT/$CONTAINER after a successful upload: package_* folders
# directly under <prefix> ("" for the shared host, "standalone/<name>/" for a standalone app) except the
# <keep> newest and the one the new uno-config.js references, plus _framework files no kept build uses.
# Only <prefix>package_* and <prefix>_framework/ are listed, so the host never touches standalone/.
set -euo pipefail

prefix=$1
stage=$2
keep=${3:-3}
here=$(dirname "$0")

current=$(cat "$stage/package")

list() {
	az storage blob list --account-name "$ACCOUNT" --auth-mode login --container-name "$CONTAINER" \
		--prefix "$1" --num-results "*" --query "[].[name, properties.lastModified]" -o tsv --only-show-errors
}

current_files=$(mktemp)
cut -f3 "$stage/plan.tsv" | sed "s|^|$prefix|" > "$current_files"

{ list "${prefix}package_"; list "${prefix}_framework/"; } \
	| python3 "$here/prune_plan.py" "$prefix" "$current" "$keep" "$current_files" \
	| while read -r kind name; do
		echo "Deleting $kind $name"
		if [ "$kind" = folder ]; then
			az storage blob delete-batch --account-name "$ACCOUNT" --auth-mode login --source "$CONTAINER" \
				--pattern "$name/*" --only-show-errors > /dev/null
		else
			az storage blob delete --account-name "$ACCOUNT" --auth-mode login --container-name "$CONTAINER" \
				--name "$name" --only-show-errors > /dev/null
		fi
	done
