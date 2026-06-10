# CI/CD workflows

| Workflow | Trigger | What it does |
|----------|---------|--------------|
| `ci.yml` | PR, push to main | `terraform fmt -check`, `validate` (matrix over every stack), `terraform test`, `tflint`, Trivy IaC scan. |
| `docs.yml` | PR, push to main | Regenerates module docs with the terraform-docs binary and fails if anything is out of date (run `make docs` to fix). |
| `plan.yml` | PR | `terraform plan` for each root stack via OIDC, posted as a PR comment. |
| `deploy.yml` | manual (`workflow_dispatch`) | `terraform apply` in dependency order (regions first, then global), gated by the `prod` environment. Not run on push: it needs the OIDC roles + secrets below first. |
| `_apply.yml` | called by `deploy.yml` | Reusable apply for a single stack (keeps the apply logic in one place). |
| `release.yml` | push to main | Semantic-version tag and GitHub release from conventional-commit messages. |

## One-time setup

These workflows use **GitHub OIDC** to assume AWS roles, so there are no long-lived keys.

1. Create two IAM roles with a trust policy for `token.actions.githubusercontent.com`:
   - a **plan/read** role and an **apply** role (least privilege; apply is broader).
2. Add a GitHub **Environment** named `prod` with required reviewers (gates `deploy.yml`).
3. Configure secrets:

   | Secret | Used by | Notes |
   |--------|---------|-------|
   | `AWS_PLAN_ROLE_ARN` | `plan.yml` | Read + plan only. |
   | `AWS_APPLY_ROLE_ARN` | `_apply.yml` | Apply permissions. |
   | `CI_TFVARS` | plan/apply | base64 of the stack tfvars (CIDRs, CGW IPs, role ARNs). Never commit real tfvars. |

4. Bootstrap the S3 state bucket and lock/KMS resources out of band before the first run.

> `CI_TFVARS` is intentionally generic for this assessment. In a real setup you would scope a
> separate secret per stack (or pull values from SSM/Secrets Manager inside the job).
