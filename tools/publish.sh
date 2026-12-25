#!/bin/sh
# Make an installer the one everybody downloads: tools/publish.sh <installer.exe> <version>
# It becomes the only commit on the `installer` branch, so old installers never pile up in the repository.
set -e
exe=$(realpath "$1"); version=$2; [ -n "$version" ]
url=$(git -C "$(dirname "$0")" remote get-url origin)
d=$(mktemp -d); trap 'rm -rf "$d"' EXIT; cd "$d"
cp "$exe" Afterglow-Setup.exe
printf '{"version": "%s", "size": %s, "sha256": "%s"}\n' "$version" "$(stat -c %s Afterglow-Setup.exe)" "$(sha256sum Afterglow-Setup.exe | cut -d' ' -f1)" > version.json
git init -q -b installer; git add -A; git commit -qm "Afterglow $version"
git push --force "$url" installer
