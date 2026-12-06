#!/usr/bin/env bash
set -euo pipefail

root="${1:-.}"
if ! command -v tflint >/dev/null 2>&1; then
  echo "tflint is required but was not found in PATH" >&2
  exit 127
fi

mapfile -t roots < <(find "$root" -type f -name '*.tf' -not -path '*/.terraform/*' -printf '%h\n' | sort -u)
if ((${#roots[@]} == 0)); then
  echo "No Terraform files found under: $root"
  exit 0
fi

for directory in "${roots[@]}"; do
  echo "::group::TFLint $directory"
  tflint --chdir "$directory" --init
  tflint --chdir "$directory"
  echo "::endgroup::"
done
