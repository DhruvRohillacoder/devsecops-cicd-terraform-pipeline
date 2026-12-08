# DevSecOps CI/CD Pipeline for Terraform

[![GitHub Actions](https://img.shields.io/badge/GitHub%20Actions-reusable%20workflows-2088FF?logo=githubactions&logoColor=white)](.github/workflows)
[![Terraform](https://img.shields.io/badge/Terraform-validation-7B42BC?logo=terraform)](https://developer.hashicorp.com/terraform)
[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)

Reusable GitHub Actions workflows and local helper scripts for Terraform formatting, validation, TFLint, Trivy IaC scanning, and reviewed plan previews. Workflows require no cloud credentials for static checks. A plan preview may need non-secret `TF_VAR_*` values and a separately configured backend when used by a consuming repository.

## Pipeline

```mermaid
flowchart LR
    PR[Pull Request] --> FORMAT[Terraform Format]
    FORMAT --> VALIDATE[Init and Validate]
    VALIDATE --> LINT[TFLint]
    LINT --> SCAN[Trivy Configuration Scan]
    SCAN --> PLAN[Plan Preview]
    PLAN --> HUMAN[Human Review]
    HUMAN --> APPLY[Approved Deployment Outside This Template]
```

## Layout

```text
.
├── .github
│   └── workflows
│       ├── lint-tflint.yml
│       ├── plan-preview.yml
│       ├── security-scan.yml
│       └── validate.yml
└── scripts
    ├── lint-tflint.sh
    ├── scan-terraform-security.sh
    └── validate-terraform.sh
```

## Quick start

Prerequisites: Terraform >= 1.6, TFLint, and Trivy for local execution. Each workflow is reusable through `workflow_call`.

```bash
./scripts/validate-terraform.sh .
./scripts/lint-tflint.sh .
./scripts/scan-terraform-security.sh .
```

`scan-terraform-security.sh` requires Trivy on `PATH`. It scans Terraform
configuration for HIGH and CRITICAL misconfigurations, matching the CI security
workflow; it does not initialize Terraform or require cloud credentials.

Call the validation workflow from a consumer workflow:

```yaml
jobs:
  validate:
    uses: DhruvRohillacoder/devsecops-cicd-terraform-pipeline/.github/workflows/validate.yml@main
```

Call `plan-preview.yml` only after setting its `working_directory` input and providing required variables through the caller's protected workflow context. Keep deployment credentials and apply permissions outside pull-request jobs.

## Security standards

- Read-only repository permissions for static workflows.
- No cloud credentials are required by formatting, validation, lint, or configuration scan jobs.
- Do not upload Terraform state, plan files, tfvars, or private credentials as public artifacts.
- Treat plan output as potentially sensitive; use protected logs and human review.
- Pin reusable workflow references and actions to reviewed immutable SHAs in production.
- Applying infrastructure is deliberately not automated by these templates.
