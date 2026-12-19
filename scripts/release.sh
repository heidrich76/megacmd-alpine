#!/usr/bin/env bash
# Run from a checkout of megacmd-alpine after editing build.env.
set -euo pipefail

die() {
    printf 'Error: %s\n' "$*" >&2
    exit 1
}

case "$#" in
    0) dry_run=false ;;
    1)
        [[ $1 == --dry-run ]] || die "Usage: $0 [--dry-run]"
        dry_run=true ;;
    *) die "Usage: $0 [--dry-run]" ;;
esac

repo_root=$(git rev-parse --show-toplevel)
cd "$repo_root"
git ls-files --error-unmatch -- README.md build.env >/dev/null
git rev-parse --verify HEAD >/dev/null

unset MEGA_VERSION RELEASE_TAG RELEASE_NAME
source ./build.env
for variable in MEGA_VERSION RELEASE_TAG RELEASE_NAME; do
    [[ -n ${!variable:-} ]] || die "Set $variable in build.env."
done

tag_pattern='v[0-9]+\.[0-9]+\.[0-9]+b[0-9]+'
[[ $RELEASE_TAG =~ ^${tag_pattern}$ ]] ||
    die 'Set RELEASE_TAG in build.env (for example v2.8.1b1).'

updated_readme=$(mktemp .README.md.XXXXXX)
trap 'rm -f -- "$updated_readme"' EXIT
cp -p -- README.md "$updated_readme"
sed -E "s/$tag_pattern/$RELEASE_TAG/g" README.md > "$updated_readme"

tag_ref="refs/tags/$RELEASE_TAG"
if "$dry_run"; then
    git diff --no-index -- README.md "$updated_readme" || [[ $? == 1 ]]
    printf '\nRelease tag: %s\nTag message: %s\n' "$RELEASE_TAG" "$RELEASE_NAME"
    exit 0
fi

# Check the actual push target before changing the README or creating a commit.
push_url=$(git remote get-url --push origin)
remote_tag=$(git ls-remote --refs "$push_url" "$tag_ref")
if git show-ref --verify --quiet "$tag_ref"; then
    # A previous attempt may have committed and tagged successfully before a failed push.
    tag_object=$(git rev-parse "$tag_ref")
    [[ $(git cat-file -t "$tag_object") == tag ]] &&
        [[ $(git rev-parse "${tag_ref}^{commit}") == "$(git rev-parse HEAD)" ]] &&
        [[ $(git for-each-ref --format='%(contents)' "$tag_ref") == "$(printf '%s' "$RELEASE_NAME")" ]] &&
        git diff --quiet HEAD -- README.md build.env &&
        cmp -s README.md "$updated_readme" ||
        die "Local tag $RELEASE_TAG already exists and does not match the prepared release."
    if [[ -n $remote_tag ]]; then
        [[ ${remote_tag%%$'\t'*} == "$tag_object" ]] ||
            die "Remote tag $RELEASE_TAG already points to a different object."
        printf 'Tag %s is already on origin.\n' "$RELEASE_TAG"
        exit 0
    fi
else
    [[ -z $remote_tag ]] || die "Tag $RELEASE_TAG already exists on origin."
    if ! cmp -s README.md "$updated_readme"; then
        mv -- "$updated_readme" README.md
    fi
    if ! git diff --quiet HEAD -- README.md build.env; then
        git commit --only -m "$RELEASE_NAME" -- README.md build.env
    fi
    git tag --cleanup=verbatim -a -m "$RELEASE_NAME" -- "$RELEASE_TAG"
fi

git push --no-follow-tags origin "$tag_ref:$tag_ref"
