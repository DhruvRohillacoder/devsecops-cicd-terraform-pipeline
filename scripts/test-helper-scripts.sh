#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
tmp_dir="$(mktemp -d)"
trap 'rm -rf "$tmp_dir"' EXIT

fake_bin="$tmp_dir/bin"
empty_root="$tmp_dir/empty"
fixture_root="$tmp_dir/fixture"
mkdir -p "$fake_bin" "$empty_root" "$fixture_root/modules/network"

for tool in terraform tflint trivy; do
  cat >"$fake_bin/$tool" <<'STUB'
#!/usr/bin/env bash
printf '%s %s\n' "${0##*/}" "$*" >>"$COMMAND_LOG"
STUB
  chmod +x "$fake_bin/$tool"
done

export PATH="$fake_bin:$PATH"
export COMMAND_LOG="$tmp_dir/commands.log"
: >"$COMMAND_LOG"

"$repo_root/scripts/validate-terraform.sh" "$empty_root"
"$repo_root/scripts/lint-tflint.sh" "$empty_root"
"$repo_root/scripts/scan-terraform-security.sh" "$empty_root"
if "$repo_root/scripts/scan-terraform-security.sh" "$tmp_dir/missing" 2>/dev/null; then
  echo "Security scan should fail when the requested root does not exist." >&2
  exit 1
fi
if [[ -s "$COMMAND_LOG" ]]; then
  echo "Terraform tools should not run when no Terraform files exist." >&2
  exit 1
fi

touch "$fixture_root/modules/network/main.tf"
"$repo_root/scripts/validate-terraform.sh" "$fixture_root"
"$repo_root/scripts/lint-tflint.sh" "$fixture_root"
"$repo_root/scripts/scan-terraform-security.sh" "$fixture_root"

grep -Fqx "terraform -chdir=$fixture_root fmt -check -recursive" "$COMMAND_LOG"
grep -Fqx "terraform -chdir=$fixture_root/modules/network init -backend=false -input=false" "$COMMAND_LOG"
grep -Fqx "terraform -chdir=$fixture_root/modules/network validate" "$COMMAND_LOG"
grep -Fqx "tflint --chdir $fixture_root/modules/network --init" "$COMMAND_LOG"
grep -Fqx "tflint --chdir $fixture_root/modules/network" "$COMMAND_LOG"
grep -Fqx "trivy config --severity HIGH,CRITICAL --exit-code 1 $fixture_root" "$COMMAND_LOG"
