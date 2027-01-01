#!/bin/bash
# Merge a commit of the official core into the current branch. Usage: merge.sh <commit>
# readme.md and releases/ stay the ones of this repo; a conflict anywhere else stops the merge.
set -e
new=$1
git merge-base --is-ancestor "$new" HEAD && exit 0
git merge --no-ff --no-commit "$new" || true
git rev-parse -q --verify MERGE_HEAD > /dev/null || { echo "::error::the merge has not started"; exit 1; }
git rm -rqf --cached --ignore-unmatch releases
rm -rf releases
git checkout -q HEAD -- releases readme.md
left=$(git diff --name-only --diff-filter=U | sort -u | tr '\n' ' ')
if [ -n "$left" ]; then
  echo "::error::merge conflict with the official core $(git rev-parse --short "$new"): $left"
  git merge --abort
  exit 1
fi
git commit -q -m "Merge the official core $(git rev-parse --short "$new")"
python3 .github/check-conf.py X68000.sv
