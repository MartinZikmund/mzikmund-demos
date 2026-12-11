"""Decides which old blobs of one app to delete after a deploy.

Usage: prune_plan.py <prefix> <current-package> <keep> <current-files> < listing.tsv

listing.tsv holds "name<TAB>lastModified" for every blob under <prefix>package_ and <prefix>_framework/.
<current-files> lists the blob names this deploy just uploaded. Prints one line per action:
  folder <prefix>package_<hash>    delete the whole package folder
  blob <name>                      delete one _framework file

Rules:
- Keep the <keep> newest package folders (by their newest blob), and always the current one.
- _framework files are fingerprinted and every deploy re-uploads all of its own, so a file older than
  the oldest kept package (minus a margin) belongs to no kept deploy. Files of this deploy are never deleted.
"""

import sys
from datetime import datetime, timedelta

MARGIN = timedelta(minutes=30)


def plan(prefix, current_package, keep, current_files, listing):
    packages = {}
    framework = []
    for name, modified in listing:
        rest = name[len(prefix):]
        if rest.startswith("package_") and "/" in rest:
            folder = prefix + rest.split("/", 1)[0]
            newest, oldest = packages.get(folder, (modified, modified))
            packages[folder] = (max(newest, modified), min(oldest, modified))
        elif rest.startswith("_framework/"):
            framework.append((name, modified))

    current = prefix + current_package
    if current not in packages:
        raise SystemExit(f"The current package {current} isn't in the listing; refusing to prune.")

    ranked = sorted(packages, key=lambda folder: packages[folder][0], reverse=True)
    kept = set(ranked[:keep]) | {current}
    actions = [("folder", folder) for folder in ranked if folder not in kept]

    cutoff = min(packages[folder][1] for folder in kept) - MARGIN
    actions += [("blob", name) for name, modified in framework if modified < cutoff and name not in current_files]
    return actions


def main():
    prefix, current_package, keep, current_files_path = sys.argv[1], sys.argv[2], int(sys.argv[3]), sys.argv[4]
    with open(current_files_path, encoding="utf-8") as f:
        current_files = {line.strip() for line in f if line.strip()}

    listing = []
    for line in sys.stdin:
        line = line.rstrip("\r\n")
        if line:
            name, modified = line.split("\t")
            listing.append((name, datetime.fromisoformat(modified)))

    for kind, name in plan(prefix, current_package, keep, current_files, listing):
        print(f"{kind} {name}")


if __name__ == "__main__":
    main()
