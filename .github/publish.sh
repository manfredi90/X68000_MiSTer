#!/bin/bash
# Publish the package of a build on the crt-adjust branch. Usage: publish.sh <commit of the build>
# "<timing description>", in a full clone of the branch with the package in sd/.
#   releases/X68000_CRT_<date>.rbf   the core
#   releases/ss-files.json           SD card path -> repo path of the files of the current release,
#                                    read by the Downloader database (manfredi90/MiSTer_db)
set -e
built=$1
git merge-base --is-ancestor "$built" HEAD || { echo "::error::$built is not in this branch"; exit 1; }

src=$(ls sd/_Computer/*.rbf)
name=$(basename "$src" .rbf)
changes="First release."
if [ -f releases/ss-files.json ]; then
  prev=$(git log -1 --format=%H -- releases/ss-files.json)
  changes="Changes since the previous release:
$(git log --no-merges --format='- %s (%h)' "$prev..$built" -- . ':!releases' ':!.github' ':!sim' ':!*.md')"
fi
mkdir -p releases
cp "$src" "releases/$name.rbf"
printf '{\n "_Computer/%s.rbf": "releases/%s.rbf"\n}\n' "$name" "$name" > releases/ss-files.json

git config user.name manfredi90
git config user.email manfredi90@gmail.com
git add releases
git commit -q -m "Release $name" -m "Built from $(git rev-parse --short "$built"), $2" -m "$changes"
for i in 1 2 3 4 5; do
  git push -q origin HEAD:crt-adjust && { echo "::notice::published $name"; exit 0; }
  sleep 10
  git pull -q --rebase origin crt-adjust
done
exit 1
