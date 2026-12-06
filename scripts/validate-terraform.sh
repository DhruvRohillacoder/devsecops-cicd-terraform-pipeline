#!/usr/bin/env bash
set -euo pipefail

root="${1:-.}"
if ! command -v terraform >/dev/null 2>&1; then
  echo "terraform is required but was not found in PATH" >&2
  exit 127
fi

mapfile -t roots < <(find "$root" -type f -name '*.tf' -not -path '*/.terraform/*' -printf '%h\n' | sort -u)
if ((${#roots[@]} == 0)); then
  echo "No Terraform files found under: $root"
  exit 0
fi

terraform -chdir="$root" fmt -check -recursive
for directory in "${roots[@]}"; do
  echo "::group::Validate $directory"
  terraform -chdir="$directory" init -backend=false -input=false
  terraform -chdir="$directory" validate
  echo "::endgroup::"
done
