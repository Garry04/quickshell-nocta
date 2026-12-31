#!/usr/bin/env bash
# Moves the patches to the newest upstream quickshell commit.
#   exit 0 = moved (PKGBUILD + *.patch rewritten), 10 = already newest,
#   20 = a patch no longer applies (its name is in $REPORT)
# The patched source is left in $WORK, on the branch "source".
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
here=$PWD
UPSTREAM=${UPSTREAM:-https://github.com/quickshell-mirror/quickshell.git}
WORK=${WORK:-$(mktemp -d)/quickshell}
REPORT=${REPORT:-/dev/null}

old=$(sed -n "s/^_commit='\(.*\)'/\1/p" PKGBUILD)
new=$(git ls-remote "$UPSTREAM" HEAD | awk '$2 == "HEAD" { print $1 }')
[[ $new =~ ^[0-9a-f]{40}$ ]] || { echo "could not read upstream" >&2; exit 1; }
if [[ $old == "$new" && ${FORCE:-0} != 1 ]]; then echo "already on $new"; exit 10; fi

git clone -q "$UPSTREAM" "$WORK"
cd "$WORK"
git checkout -q -B source "$new"
git config user.name "$(git -C "$here" config user.name || echo quickshell-nocta)"
git config user.email "$(git -C "$here" config user.email || echo quickshell-nocta@users.noreply.github.com)"

mapfile -t patches < <(sed -n 's/^_patches=(\(.*\))/\1/p' "$here/PKGBUILD" | tr ' ' '\n')
keep=() gone=()
out=$(mktemp -d)   # nothing in the repo changes until every patch has landed
for p in "${patches[@]}"; do
    before=$(git rev-parse HEAD)
    if ! git am -q -3 "$here/$p"; then
        { echo "$p no longer applies to upstream $new:"; git diff --name-only --diff-filter=U; } | tee "$REPORT" >&2
        git am --abort
        exit 20
    fi
    if [[ $(git rev-parse HEAD) == "$before" ]]; then
        echo "$p is in upstream now, dropping it"
        gone+=("$p")
        continue
    fi
    git format-patch -1 --full-index --zero-commit --no-signature --stdout HEAD >"$out/$p"
    keep+=("$p")
done

cd "$here"
for p in "${keep[@]}"; do mv "$out/$p" "$p"; done
for p in "${gone[@]}"; do rm -f "$p"; done
rel=$(sed -n 's/^pkgrel=//p' PKGBUILD)
# FORCE on the same commit only re-checks: no new version, or everyone would rebuild for nothing
[[ $old == "$new" ]] || rel=$((rel + 1))
sed -i -e "s/^_commit=.*/_commit='$new'/" -e "s/^pkgrel=.*/pkgrel=$rel/" \
    -e "s/^_patches=.*/_patches=(${keep[*]})/" PKGBUILD
echo "moved ${old:0:9} -> ${new:0:9}"
