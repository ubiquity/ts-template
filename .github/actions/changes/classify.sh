#!/usr/bin/env bash
set -euo pipefail

emit() {
  printf 'build=%s\ncypress=%s\njest=%s\nknip=%s\n' "$@" >> "$GITHUB_OUTPUT"
}

changed_paths=$(mktemp)
trap 'rm -f "$changed_paths"' EXIT

base=$BASE_SHA
if [[ $DIFF_EVENT == pull_request ]]; then
  base=$(git merge-base --all "$BASE_SHA" "$HEAD_SHA") || base=
fi

# A new branch, force push, or ambiguous merge base can leave no reliable comparison.
if [[ ! $base =~ ^[0-9a-f]{40}$ ]] ||
  ! git diff --no-renames --name-only -z "$base" "$HEAD_SHA" -- > "$changed_paths"; then
  echo 'Could not compare commits. Running all verification.'
  emit true true true true
  exit 0
fi

build=false cypress=false jest=false knip=false
while IFS= read -r -d '' path; do
  case "$path" in
    README.md|AGENTS.md|ci-optimization-report.md|docs/*.md|.github/pull_request_template.md|.github/CODEOWNERS)
      ;;
    tests/*|jest.config.*)
      jest=true knip=true ;;
    cypress/*|cypress.config.*)
      cypress=true knip=true ;;
    *)
      build=true cypress=true jest=true knip=true
      break ;;
  esac
done < "$changed_paths"

emit "$build" "$cypress" "$jest" "$knip"
