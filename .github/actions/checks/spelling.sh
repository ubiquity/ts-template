#!/usr/bin/env bash
set -euo pipefail

if [[ $GITHUB_EVENT_NAME != pull_request ]]; then
  exec bun run format:cspell
fi

changed_paths=$(mktemp)
files_to_check=$(mktemp)
trap 'rm -f "$changed_paths" "$files_to_check"' EXIT

# Keep the full scan when the range, dictionary, or file selection may have changed.
if ! base=$(git merge-base --all "$BASE_SHA" "$HEAD_SHA") ||
  [[ ! $base =~ ^[0-9a-f]{40}$ ]] ||
  ! git diff --no-renames --name-only -z "$base" "$HEAD_SHA" -- > "$changed_paths"; then
  bun run format:cspell
  exit
fi

while IFS= read -r -d '' path; do
  case "$path" in
    .github/workflows/*|.github/actions/*|.nvmrc|.node-version|.bun-version|.tool-versions|.mise.toml|mise.toml|bunfig.toml|\
    package.json|bun.lock*|package-lock.json|npm-shrinkwrap.json|pnpm-lock.yaml|yarn.lock|.npmrc|.yarnrc*|\
    *cspell*|*.dic|*.aff|*/package.json|.gitignore|*/.gitignore|.gitattributes|*/.gitattributes|\
    *$'\n'*|*$'\r'*|[[:space:]]*|*[[:space:]])
      bun run format:cspell
      exit ;;
  esac
  if [[ -f $path ]]; then
    printf '%s/%s\n' "$PWD" "$path" >> "$files_to_check"
  fi
done < "$changed_paths"

bun run format:cspell --no-must-find-files --file-list stdin < "$files_to_check"
