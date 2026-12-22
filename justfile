# Portfolio task recipes

default:
    @just --list

# Audit open GitHub issues against repository workflow rules
issues-check:
    tools issues check

# Audit GitHub repository settings, labels, and milestones against tools.toml
repo-check:
    tools repo check

# Synchronize all GitHub repository configuration (settings, labels, milestones) to match tools.toml
repo-sync:
    tools repo sync

# Synchronize GitHub repository settings only to match tools.toml
repo-sync-settings:
    tools repo sync --settings

# Synchronize GitHub repository labels only to match tools.toml
repo-sync-labels:
    tools repo sync --labels

# Synchronize GitHub repository milestones only to match tools.toml
repo-sync-milestones:
    tools repo sync --milestones

# Bootstrap and reconcile all repository configuration (settings, labels, milestones)
repo-bootstrap: repo-sync

# Run Biome linter across workspace
lint:
    pnpm exec biome lint .

# Format all files across workspace with Biome and Terraform
format: tf-fmt
    pnpm exec biome format --write .

# Check architectural boundaries and import cycles
architecture:
    pnpm exec fallow architecture

# Check for unused exports and dead code
dead-code:
    pnpm exec fallow dead-code

# Check formatting and validate Terraform configurations
tf-check:
    terraform fmt -check -recursive terraform/
    terraform -chdir=terraform/bootstrap init -backend=false -input=false
    terraform -chdir=terraform/bootstrap validate
    terraform -chdir=terraform init -backend=false -input=false
    terraform -chdir=terraform validate

# Format all Terraform configurations across terraform/
tf-fmt:
    terraform fmt -recursive terraform/

# Run Terraform commands in terraform/ (e.g. just tf init, just tf plan, just tf apply)
tf *args:
    terraform -chdir=terraform {{args}}

# Run Terraform commands in terraform/bootstrap (e.g. just tf-bootstrap init, just tf-bootstrap apply)
tf-bootstrap *args:
    terraform -chdir=terraform/bootstrap {{args}}

# Verify architecture, dead code, formatting, linting, imports, and Terraform configurations
check: architecture dead-code tf-check
    pnpm exec biome check .

# Run the Lighthouse and axe quality gate on a fresh indexable build (docs/workflows/quality-gate.md)
quality:
    rm -rf .lighthouseci quality/reports
    NEXT_PUBLIC_SITE_URL=https://example.com NEXT_PUBLIC_ROBOTS_NOINDEX= pnpm build
    pnpm quality:axe; axe=$?; pnpm quality:lighthouse; lighthouse=$?; pnpm quality:lighthouse:summary; summary=$?; exit $((axe || lighthouse || summary))

# Audit the live production site; state is "noindex" before the launch flip, "indexable" after (docs/workflows/launch.md)
quality-production state:
    rm -rf .lighthouseci quality/reports
    export QUALITY_TARGET=production QUALITY_EXPECT={{state}}; pnpm quality:live; live=$?; pnpm quality:axe:audit; axe=$?; pnpm quality:lighthouse:audit; lighthouse=$?; pnpm quality:lighthouse:summary; summary=$?; exit $((live || axe || lighthouse || summary))
