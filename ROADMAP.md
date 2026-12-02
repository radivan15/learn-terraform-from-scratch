# Roadmap — Learning Terraform

## Phase 1 — Foundations
> Get a single VPC running, then turn it into something reusable

- [x] Stage 1 — AWS Budgets alert, then initial VPC setup
  - [x] AWS Budgets alert in a separate `bootstrap/` folder with its own state (safety net first) — moved out of Terraform in Stage 4
  - [x] VPC in `vpc/`: provider with `default_tags`, `aws_vpc`, DNS settings
  - [x] Input variables (`region`, `vpc_cidr`)
  - [x] Outputs
  - [x] First `apply` + `destroy` of the VPC
- [x] Stage 2 — Move VPC resource into a reusable module (`moved` block for zero-downtime state migration)
  - [x] Re-apply the VPC so the state has something to migrate
  - [x] Reusable module in `modules/vpc/` (`required_providers` only, no `provider` block)
  - [x] Root `vpc/` calls the module; outputs read from `module.vpc.*`
  - [x] Plan without `moved` → 1 to add, 1 to destroy (the problem)
  - [x] `moved` block → 0 to add, 0 to change, 0 to destroy (same VPC ID, state address updated)
- [x] Stage 3 — Multi-environment folder structure (`environments/dev` + `environments/prod`, separate state per folder, committed `terraform.tfvars`)
  - [x] Module input `name` replaces the hardcoded `Name` tag (no default — fail fast if a caller forgets it)
  - [x] `environments/dev` calls the module; values live in `terraform.tfvars`, declarations in `variables.tf`
  - [x] Plan in dev → 1 to add, `Name = "learn-terraform-dev"`
  - [x] `environments/prod` with a non-overlapping CIDR (`10.1.0.0/16`) — ready for future peering/Transit Gateway
  - [x] Remove the old `vpc/` folder (after `terraform state list` was empty — no orphaned VPC)
  - [x] Apply + destroy dev; prod had no state file and still planned 1 to add (isolation proven)
- [ ] Stage 4 — Remote state with S3 backend (native locking via `use_lockfile`, no DynamoDB table)
  - [x] Budget removed from Terraform with `terraform state rm` (budget still exists in AWS — now created manually per account, so `bootstrap/` is infra only)
  - [x] State bucket + versioning in `bootstrap/` (dependency order inferred from the `aws_s3_bucket.tfstate.id` reference)
  - [x] Explicit public access block (all 4 settings `true`, verified with `aws s3api get-public-access-block`)
  - [x] `backend "s3"` with `use_lockfile` in `environments/dev` — `init -migrate-state` (not `-reconfigure`), same VPC ID, plan → no changes
  - [x] Lock lifecycle visible via `aws s3api list-object-versions` (each run leaves a `.tflock` version + delete marker because of bucket versioning)

## Phase 2 — Networking
> Public/private subnets and real routing

- [ ] Stage 5 — Data sources (account ID, region, AZs)
- [ ] Stage 6 — Locals and public/private subnets
- [ ] Stage 7 — Internet Gateway & public route table
- [ ] Stage 8 — NAT Gateway & private route table (conditional per environment: single NAT in dev, one per AZ in prod)
- [ ] Stage 9 — VPC Flow Logs (CloudWatch Logs + IAM Role)
- [ ] Stage 10 — VPC Endpoints (S3 Gateway + Interface)

## Phase 3 — Production-Grade Practices
> Validation, tagging, and safeguards a real team would require

- [ ] Stage 11 — Variable validation, `deprecated` inputs/outputs & full outputs
- [ ] Stage 12 — Tagging strategy (required tags, naming convention)
- [ ] Stage 13 — Lifecycle & production safeguards (`prevent_destroy`, `destroy = false`)
- [ ] Stage 14 — Cross-environment remote state references
- [ ] Stage 15 — `check` blocks for post-plan/apply invariants
- [ ] Stage 16 — Ephemeral resources & write-only arguments (standalone lab: ephemeral `random_password` → `aws_ssm_parameter` `value_wo`, since the VPC has no secrets)

## Phase 4 — Advanced HCL
> Language features for handling variation cleanly

- [ ] Stage 17 — Dynamic blocks
- [ ] Stage 18 — Explicit `depends_on` review
- [ ] Stage 19 — Declarative `import`, `moved` & `removed` blocks, plus `terraform query` to discover existing resources

## Phase 5 — Testing & CI/CD
> Prove it works automatically, every time

- [ ] Stage 20 — Native testing with `terraform test` (`.tftest.hcl`)
- [ ] Stage 21 — CI/CD pipeline (GitHub Actions + OIDC to AWS, third-party actions pinned to commit SHA)
- [ ] Stage 22 — Tooling (`tflint`, `trivy`, `terraform-docs`) & final README

## Bonus (optional)

- [ ] Integration testing with Terratest (Go)

### Production-level tooling to explore later (not scheduled yet)

- [ ] Cost estimation in CI with Infracost
- [ ] Policy-as-code with Checkov + OPA/Conftest
- [ ] Scheduled drift detection (`terraform plan` on a cron in CI — dedicated drift tools like driftctl are unmaintained)
- [ ] Terragrunt for DRY multi-environment config
- [ ] Module versioning via pinned git tags (`?ref=vX.Y.Z`)

## Conventions

- Never commit `.tfstate` files, or `*.tfvars` other than `terraform.tfvars` (non-secret values only) — already covered by `.gitignore`
- Set `required_version = "~> 1.16"` in `terraform {}` — `deprecated` (1.15) and `terraform query` (1.14) fail on older versions
- Always commit `.terraform.lock.hcl` — pins provider versions and checksums so local and CI stay identical
- Create an AWS Budgets alert manually in each AWS account before running anything here (not managed by Terraform) — a forgotten `destroy` should trigger an email, not a surprise bill
- Always run `terraform plan` before `apply` — never apply blind
- **Always run `terraform destroy` when done for the day** — NAT Gateway and VPC Endpoints cost money even when idle
