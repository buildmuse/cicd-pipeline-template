# CI/CD Pipeline Template — The 10 Components

A production-grade CI/CD template you can fork. Every step from a `git push` to traffic-shifted production, with the trap that bites you in each.

> CI proves your code is shippable. CD ships it. Build once. Promote the same artifact. Gate every transition. Make rollback as routine as deploy.

---

## The 10 components

| # | Component | What it does | The trap |
|---|-----------|--------------|----------|
| 1 | **Trigger** | Push / PR fires the pipeline; `main` is protected. | Branch protection is *part of* the pipeline. Treat it as config, not policy theater. |
| 2 | **Build** | Compile + resolve deps with a warm cache. | No cache → slow pipeline → people skip it. |
| 3 | **Test** | Unit first, then integration on real Postgres via Testcontainers. | H2 lies. Green on H2 still dies in prod. |
| 4 | **Scan** | SAST, dep CVEs, secrets, image scan. | A critical CVE breaks the build — it doesn't become a ticket. |
| 5 | **Artifact** | Build the image **once**, tag by git SHA, push to registry. | Rebuild per environment and you ship something you never tested. |
| 6 | **Deploy** | Terraform applies infra. Reviewable, reproducible. | Console-clicked infra is unreviewable and unreproducible. |
| 7 | **Migrations** | Flyway runs as a gated step, backward-compatible, before traffic shifts. | A failed migration must *halt* the deploy — not leave you half-applied. |
| 8 | **Smoke + gate** | Health check → critical-path test → manual approval. | Automate the gate only when you trust the signal. |
| 9 | **Rollout** | Canary or blue/green. Auto-rollback on signal regression. | A bad deploy hits 5% of traffic, not 100%. |
| 10 | **Observability** | Metrics, logs, traces decide "done." | Container started ≠ deploy done. Green signals = deploy done. |

**Three cross-cutting concerns** wrap all of it:
- **Secrets** injected at runtime (never baked into images).
- **Config** externalized per environment.
- **Cheapest checks first** — fail fast, save the slow stuff for later stages.

---

## Repo layout

```
.
├── .github/
│   ├── workflows/
│   │   ├── ci.yml                 # Components 1-5: build, test, scan, artifact
│   │   ├── cd-staging.yml         # Components 6-10 against staging
│   │   ├── cd-production.yml      # Components 6-10 against prod, gated
│   │   └── pr-checks.yml          # Fast PR-only checks
│   ├── CODEOWNERS                 # Required reviewer rules
│   ├── dependabot.yml             # Dep CVE intake
│   └── branch-protection.md       # How to wire component 1
├── app/                           # Spring Boot 3.x + Java 21 example service
│   ├── pom.xml
│   ├── Dockerfile                 # Multi-stage, distroless runtime
│   └── src/
│       ├── main/
│       │   ├── java/.../          # Application + HealthController + WidgetController
│       │   └── resources/
│       │       ├── application.yml
│       │       └── db/migration/  # Flyway V1__init.sql
│       └── test/java/.../         # Unit + Testcontainers Postgres integration
├── infra/terraform/               # Component 6: IaC
│   ├── main.tf
│   ├── variables.tf
│   └── envs/{staging,production}.tfvars
├── scripts/
│   ├── smoke-test.sh              # Component 8
│   └── canary-rollout.sh          # Component 9
└── docs/
    └── runbook.md                 # Rollback playbook
```

---

## How each component maps to a file

| # | Lives in |
|---|----------|
| 1 | `.github/branch-protection.md` + `.github/workflows/pr-checks.yml` |
| 2 | `.github/workflows/ci.yml` (the `build` job, Maven cache) |
| 3 | `app/src/test/...` + `ci.yml` (the `test` job with Testcontainers) |
| 4 | `ci.yml` (the `scan` job: Semgrep, Trivy, Gitleaks) |
| 5 | `ci.yml` (the `artifact` job: build Docker image, tag with `${GITHUB_SHA}`, push to GHCR) |
| 6 | `infra/terraform/` + `cd-staging.yml` / `cd-production.yml` (the `terraform` job) |
| 7 | Flyway migrations in `app/src/main/resources/db/migration/` + the `migrate` job |
| 8 | `scripts/smoke-test.sh` + the `smoke` job + GitHub Environments `required reviewers` |
| 9 | `scripts/canary-rollout.sh` + the `rollout` job |
| 10 | `cd-*.yml` `verify` job: query Prometheus / CloudWatch SLO before declaring success |

Cross-cutting:
- **Secrets:** GitHub OIDC → AWS IAM role → Secrets Manager at runtime. No long-lived keys in CI.
- **Config:** `application.yml` + per-env Spring profiles; never compile env into the image.
- **Cheapest first:** `pr-checks.yml` runs lint + unit in <2 min so contributors get fast feedback.

---

## Quickstart

```bash
# 1. Use this template (GitHub UI → "Use this template")
# 2. Wire branch protection (one-time):
gh api -X PUT repos/$OWNER/$REPO/branches/main/protection \
  --input .github/branch-protection.json

# 3. Add secrets:
#    - AWS_ROLE_ARN     (OIDC role; no static creds)
#    - GHCR_TOKEN       (or use GITHUB_TOKEN with packages:write)

# 4. Push to a feature branch. Watch the PR pipeline.
```

---

## The four-line summary

1. **Build once.**
2. **Promote the same artifact.**
3. **Gate every transition.**
4. **Make rollback as routine as deploy.**

---

Follow [@buildmuse](https://github.com/buildmuse) for more senior backend.
