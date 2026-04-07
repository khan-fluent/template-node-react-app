# template-node-react-app

> GitHub template repo for new Node + React services in the khan-fluent stack. Click **"Use this template"** in GitHub to spin up a new service pre-wired to the shared workflows and Terraform modules.

## What you get

- **`app/server`** — Express 4 backend on Node 20, with health check and graceful shutdown
- **`app/client`** — React 18 + Vite frontend
- **`Dockerfile`** — multi-stage build (client → static, server → production image)
- **`docker-compose.yml`** — local dev with Postgres
- **`terraform/roots/dev`** — pre-wired root module consuming `khan-fluent/terraform-modules` (ECR, networking, RDS, ECS cluster, ECS service, monitoring)
- **`.github/workflows`** — CI, deploy, and infrastructure workflows that call `khan-fluent/workflows`
- Standard configs: `.editorconfig`, `.prettierrc.json`, `eslint.config.js`, `.gitignore`, `.dockerignore`, `.env.example`

## Quick start

After clicking "Use this template":

1. **Search-and-replace `MYAPP`** with your service name across the repo. Affected files:
   - `README.md`
   - `terraform/roots/dev/main.tf` (the `local.name` value)
   - `terraform/roots/dev/variables.tf`
   - `.github/workflows/deploy.yml`
   - `app/server/package.json`
   - `app/client/package.json`
   - `docker-compose.yml`

2. **Set repo secrets** in GitHub Settings → Secrets and variables → Actions:
   - `AWS_ACCESS_KEY_ID`
   - `AWS_SECRET_ACCESS_KEY`

3. **Create the S3 backend bucket** for Terraform state:
   ```bash
   aws s3api create-bucket --bucket myapp-tfstate-<account-id> --region us-east-1
   aws s3api put-bucket-versioning --bucket myapp-tfstate-<account-id> --versioning-configuration Status=Enabled
   ```
   Then update `backend "s3"` in `terraform/roots/dev/main.tf`.

4. **Initial deploy**:
   ```bash
   git add -A && git commit -m "init: from template" && git push origin main
   ```
   The infra workflow will create the AWS resources, then the deploy workflow will build and ship the first image.

5. **Local dev**:
   ```bash
   cp app/server/.env.example app/server/.env
   docker-compose up
   ```
   App available at http://localhost:3000.

## Conventions inherited from this template

| Concern | Convention |
|---|---|
| Project layout | `app/{client,server}` + root-level `terraform/`, `Dockerfile`, `docker-compose.yml` |
| Node version | 20 |
| Container port | 3000 (override via `PORT` env var) |
| Database | PostgreSQL via `DATABASE_URL` (or `DB_HOST` / `DB_PORT` / `DB_NAME` / `DB_USERNAME` / `DB_PASSWORD`) |
| Secrets | AWS Secrets Manager, injected via ECS task definition `secrets` block |
| Deploy trigger | Push to `main` touching `app/**` |
| Infra trigger | Push to `main` touching `terraform/**` (apply); PR (plan only) |
| Reusable workflows | Pinned to `khan-fluent/workflows@v1` |
| Reusable TF modules | Pinned to `khan-fluent/terraform-modules@v1` |

## When NOT to use this template

- **Static-only sites** — use plain HTML/CSS/JS + GitHub Pages instead, like `Original-Brothers`
- **Apps that don't need Postgres** — strip the `rds` and related ECS env vars from `terraform/roots/dev/main.tf`
- **Apps that don't need their own ECS cluster** — change `ecs_cluster_name` to consume the existing devops-portfolio cluster via a `data "aws_ecs_cluster"` block (see `terraform-generator` for an example)

---

Maintained by [khanfluent](https://khanfluent.digital).
