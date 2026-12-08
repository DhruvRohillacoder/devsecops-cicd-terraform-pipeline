#!/usr/bin/env bash
# Scan Terraform configuration locally for high- and critical-severity
# misconfigurations. This uses the same severity threshold as the CI workflow.
#
# Usage:
#   ./scripts/scan-terraform-security.sh [terraform-root]
#
# Trivy must be installed and available on PATH. The scan is read-only: it
# checks configuration files and does not initialize Terraform or contact a
# cloud provider.
set -euo pipefail

# Use the caller-provided root, or the current directory when no argument is
# supplied. Keeping this as a single path lets Trivy inspect nested modules too.
root="${1:-.}"

# Fail early with a clear message instead of letting Trivy report a confusing
# path error. This also protects the later file search from an invalid root.
if [[ ! -d "$root" ]]; then
  echo "Terraform root directory does not exist: $root" >&2
  exit 2
fi

# Ignore Terraform's downloaded provider/module cache when checking whether
# source configuration exists. Trivy receives the requested root afterward,
# matching the repository's CI workflow, which also scans the whole directory.
if ! find "$root" -type f -name '*.tf' -not -path '*/.terraform/*' -print -quit | grep -q .; then
  echo "No Terraform files found under: $root"
  exit 0
fi

# Check for Trivy only when there is something to scan. A clean/no-Terraform
# directory can therefore be used in a larger script without requiring Trivy.
if ! command -v trivy >/dev/null 2>&1; then
  echo "trivy is required but was not found in PATH" >&2
  exit 127
fi

# A nonzero Trivy exit status is intentional: --exit-code 1 makes CI/local
# callers fail when HIGH or CRITICAL misconfigurations are found. Lower
# severities are omitted to match the repository's security-scan workflow.
trivy config --severity HIGH,CRITICAL --exit-code 1 "$root"
