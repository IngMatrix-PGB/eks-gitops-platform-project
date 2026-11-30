.DEFAULT_GOAL := help

.PHONY: help validate check-markdown check-links check-adr check-secrets check-forbidden-terms check-forbidden-terms-regression check-tad check-private-untracked \
	check-standard-workload-chart check-spoke-access check-spoke-access-regression argocd-upgrade argocd-lock-default argocd-unlock-default check-supply-chain check-tool-platforms-regression check-repo-governance check-repo-governance-regression governance-diff \
	tools-check tools-install lab-create lab-status lab-destroy lab-test lab-test-lifecycle lab-test-eks-identity-offline eks-test-spoke-secret image-build image-scan image-sbom image-all image-build-multi image-publish image-scan-remote image-sign image-verify image-test-verify promote promotion-verify check-promotion promote-test \
	argocd-chart-fetch argocd-render argocd-install argocd-status argocd-uninstall argocd-port-forward \
	argocd-test-runtime-health argocd-test-lifecycle \
	argocd-breakglass argocd-breakglass-off argocd-breakglass-status argocd-test-sso argocd-test-breakglass check-argocd-rbac check-argocd-rbac-regression check-grafana-sso check-grafana-sso-regression obs-test-sso check-elevations check-elevations-regression \
	gitops-repo-setup gitops-repo-check gitops-repo-remove gitops-render gitops-bootstrap \
	gitops-status gitops-test gitops-uninstall gitops-test-lifecycle \
	gitops-switch-revision gitops-retire-appproject-kind gitops-resume-appproject-kind \
	gitops-test-revision-switch gitops-test-appproject-kind-retirement \
	eso-chart-fetch eso-render check-eso-chart eso-crds-install eso-install eso-status eso-uninstall \
	eso-test-runtime-health eso-test-lifecycle \
	eso-provision-source-secret eso-test-secret-lifecycle eso-test-provision-source-secret-idempotency \
	terraform-fmt terraform-init terraform-validate terraform-test terraform-validate-offline \
	check-terraform-offline check-terraform-offline-regression \
	tf-emulator-up tf-emulator-down tf-emulator-plan tf-emulator-apply tf-emulator-coverage tf-emulator-ci tf-static \
	lab-mc-create lab-mc-destroy lab-mc-status mc-spoke-register mc-spoke-deregister \
	mc-spoke-rotate mc-spoke-rotate-schedule mc-spoke-rotate-unschedule mc-spoke-rotate-schedule-status mc-spoke-rotate-regression \
	lab-mc-test-lifecycle mc-test-registration \
	mc-spoke-eso-install mc-spoke-source-secret mc-bootstrap mc-up mc-test-e2e \
	workload-test-resilience \
	metrics-server-chart-fetch metrics-server-render check-metrics-server-chart metrics-server-install \
	metrics-server-status metrics-server-uninstall mc-spoke-metrics-server workload-test-autoscaling \
	workload-hpa-handover \
	check-observability check-observability-regression obs-chart-fetch obs-render obs-install obs-status obs-uninstall \
	backup-chart-fetch backup-render backup-store-up backup-store-down backup-store-status backup-install backup-status \
	backup-uninstall backup-now backup-restore-check backup-drill-spoke backup-drill-hub \
	check-postgres-lab-chart eso-provision-db-secret db-dump-key db-restore-check \
	check-docs-consistency check-docs-consistency-regression diagrams check-diagrams check-diagrams-regression docs-docx docs-release docs-release-regression \
	charts-fetch backup-store-regression \
	eks-session-preflight eks-session-plan eks-session-apply eks-session-kubeconfig eks-session-hub eks-session-verify eks-session-teardown eks-session-destroy eks-session-sweep eks-session-regression \
	idp-install idp-status idp-uninstall check-identity check-identity-regression

help: ## Show this help
	@echo "eks-gitops-platform-project - available targets:"
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "  %-24s %s\n", $$1, $$2}'

validate: check-markdown check-links check-adr check-docs-consistency check-docs-consistency-regression check-diagrams check-diagrams-regression docs-release-regression backup-store-regression check-secrets check-forbidden-terms check-forbidden-terms-regression check-tad check-private-untracked check-standard-workload-chart check-spoke-access check-spoke-access-regression check-postgres-lab-chart gitops-render check-supply-chain check-repo-governance check-repo-governance-regression check-promotion check-tool-platforms-regression check-terraform-offline check-terraform-offline-regression lab-test-eks-identity-offline eks-test-spoke-secret eks-session-regression check-identity check-identity-regression check-argocd-rbac check-argocd-rbac-regression check-grafana-sso check-grafana-sso-regression check-elevations check-elevations-regression mc-spoke-rotate-regression image-test-verify promote-test check-observability check-observability-regression ## Run every Phase 1 documentation validation check plus the standard-workload chart contract

check-markdown: ## Basic Markdown formatting checks on every versionable .md file
	@bash scripts/validate/check-markdown-basic.sh

check-links: ## Verify local Markdown links resolve to existing files
	@bash scripts/validate/check-links.sh

check-adr: ## Verify ADR files use recognized statuses and required sections
	@bash scripts/validate/check-adr-structure.sh

check-secrets: ## Scan versionable files for secret-shaped patterns
	@bash scripts/validate/check-secrets.sh

check-forbidden-terms: ## Scan versionable files for confidentiality-restricted terms
	@bash scripts/validate/check-forbidden-terms.sh

check-forbidden-terms-regression: ## Regression-test the forbidden-terms validator's narrow GitHub Actions SHA-pin exception
	@bash tests/validate/test-forbidden-terms.sh

check-docs-consistency: ## Phase 7a: README, TAD and ADRs agree (ADR titles/statuses, phase statuses, every runbook linked)
	@bash scripts/validate/check-docs-consistency.sh

check-docs-consistency-regression: ## Phase 7a: mutation tests for check-docs-consistency
	@sh tests/validate/test-docs-consistency.sh

diagrams: ## Phase 7b: LOCAL ONLY - export docs/architecture/diagrams/*.drawio to SVG with the draw.io CLI (DRAWIO=<path>), then check-diagrams
	@sh scripts/docs/diagrams.sh

docs-docx: ## Phase 7c: LOCAL ONLY - DOCX of the TAD plus the ADR Decision appendix into dist/ (pandoc, draw.io), then checks its content
	@sh scripts/docs/docx.sh

docs-release-regression: ## Phase 7c: every refusal of docs-release, in a throwaway repo with a fake gh (no network)
	@sh tests/docs/test-release-guards.sh

docs-release: ## Phase 7c: LOCAL ONLY, PUBLIC - GitHub Release docs-v<version> with the DOCX and SVGs (CONFIRM=yes; main, clean, built by docs-docx from this commit)
	@sh scripts/docs/release.sh

check-diagrams: ## Phase 7b: every draw.io source has an SVG export that embeds the same shapes, and the TAD links each SVG (no draw.io needed)
	@sh scripts/validate/check-diagrams.sh

check-diagrams-regression: ## Phase 7b: mutation tests for check-diagrams
	@sh tests/validate/test-diagrams.sh

check-tad: ## Verify the Technical Architecture Document has all required sections
	@bash scripts/validate/check-tad-sections.sh

check-private-untracked: ## Verify local-only reference material is excluded and untracked
	@bash scripts/validate/check-private-untracked.sh

check-standard-workload-chart: ## Offline lint/render/schema/PSS/dry-run validation of charts/standard-workload for both environments
	@sh scripts/validate/check-standard-workload-chart.sh

check-spoke-access: ## Phase 3.4.4a/6.3a: the spoke Role, the AppProject and Argo CD's spoke resource.inclusions name exactly the same kinds - no ClusterRole, no secrets, no wildcard
	@bash scripts/validate/check-spoke-access.sh

check-postgres-lab-chart: ## Phase 6.3b: offline contract of charts/postgres-lab - object set, digest, restricted pod, passwords only as ESO files, PVC retained, NetworkPolicy, schema negatives
	@bash scripts/validate/check-postgres-lab-chart.sh

db-dump-key: ## Phase 6.3d: store user + bucket dumps-<ENV> and its key as eso-source-<ENV>/dumps-<ENV> (reconciled from the store, never printed) with reader RBAC; LAB_CLUSTER defaults to ENV
	@sh lab/backup/db-dump-key.sh "$(ENV)"

db-restore-check: ## Phase 6.3d: non-destructive - restore the newest dump of ENV into a throwaway database and compare rows with the live table
	@sh lab/backup/db-restore-check.sh "$(ENV)"

eso-provision-db-secret: ## Phase 6.3b: eso-source-<ENV>/db-<ENV> with two random passwords (kept if present) and its reader RBAC (always ensured); LAB_CLUSTER defaults to ENV
	@sh lab/eso/provision-db-secret.sh "$(ENV)"

check-spoke-access-regression: ## Phase 6.3a: check-spoke-access against mutated copies of the three places
	@sh tests/validate/test-spoke-access.sh

argocd-upgrade: ## Phase 6.3a: apply a reviewed lab/argocd/values-lab.yaml change to a running Argo CD (LAB_CLUSTER=); shows the change, needs CONFIRM=yes, rolls back on mismatch
	@sh lab/argocd/upgrade.sh $(if $(filter yes,$(CONFIRM)),--confirm,)

check-observability: ## Phase 6.1b: offline - promtool on the hub and every spoke Prometheus config (agent mode), per-environment scoping, no inline credential, dashboards valid with one datasource and parseable queries
	@sh scripts/validate/check-observability.sh

check-observability-regression: ## Phase 6.1b: offline - check-observability against mutated copies of platform/observability
	@sh tests/observability/test-check-observability.sh

check-supply-chain: ## Phase 5.1a: SHA-pinned GitHub-owned actions only, no write permissions, digest-pinned non-root Dockerfiles, scan threshold, dated .trivyignore, Dependabot coverage
	@bash scripts/validate/check-supply-chain.sh

check-repo-governance: ## Phase 5.3a: offline - the main ruleset file (no bypass, strict checks pinned to GitHub Actions) and that every required check is one job in a workflow that runs on every PR
	@bash scripts/validate/check-repo-governance.sh

check-repo-governance-regression: ## Regression-test check-repo-governance.sh and scripts/ci/changed-paths.sh against throwaway fixtures
	@sh tests/governance/test-repo-governance.sh

governance-diff: ## Phase 5.3: read-only - compare the live main ruleset on GitHub with .github/rulesets/main.json (needs gh as a repo admin)
	@bash scripts/governance/ruleset.sh diff

check-tool-platforms-regression: ## Regression-test the darwin-arm64/linux-amd64 platform support in install-tools.sh and check-prerequisites.sh
	@sh tests/lab/test-tool-platforms.sh

tools-check: ## Verify the project-local kind/kubectl are installed and match pinned checksums (read-only)
	@sh scripts/lab/check-prerequisites.sh

tools-install: ## Download and verify the pinned project-local kind/kubectl into .tools/bin/ (mutates .tools/ only)
	@sh scripts/lab/install-tools.sh

charts-fetch: argocd-chart-fetch eso-chart-fetch metrics-server-chart-fetch ## Phase 7d: the three pinned charts make mc-up needs (Argo CD, ESO, metrics-server), checksum-verified into .tools/charts/

backup-store-regression: ## Phase 7d: bk_store_ensure_user retries a failed bucket-owner change and never reports an unowned bucket (fake docker, no network)
	@sh tests/backup/test-store-ensure-user.sh

lab-create: ## Create the project-local kind cluster if absent; no-op if it already matches the pinned baseline
	@sh lab/kind/create.sh

lab-status: ## Report project-local kind cluster health and identity (read-only)
	@sh lab/kind/status.sh

lab-destroy: ## Destroy only the exact project-local kind cluster; no-op if it does not exist
	@sh lab/kind/destroy.sh

lab-test: ## Read-only shape/identity checks against the existing project cluster
	@sh tests/lab/test-cluster-shape.sh

lab-test-lifecycle: ## Mutating: proves create/destroy idempotency end-to-end (cluster must be absent first)
	@sh tests/lab/test-idempotency.sh

# Phase 2.7.3 (ADR-0015): lab-multicluster profile - the `management` hub
# plus one kind cluster per spoke. Every lab target above also accepts
# LAB_CLUSTER=lab-lite|hub|dev|uat|prod (default lab-lite), e.g.
# `make argocd-install LAB_CLUSTER=hub`.
lab-mc-create: ## Phase 2.7.3: create the hub + spokes (SPOKES=dev,uat default; prod opt-in); refuses while lab-lite exists or Docker memory is short
	@sh lab/multicluster/create.sh

lab-mc-destroy: ## Phase 2.7.3: destroy every lab-multicluster member (spokes first, hub last); never touches lab-lite
	@sh lab/multicluster/destroy.sh

lab-mc-status: ## Phase 2.7.3: read-only identity, registration (never the token), and memory report for every member
	@sh lab/multicluster/status.sh

mc-spoke-register: ## Phase 2.7.3: register SPOKE=<dev|uat|prod> with the hub's Argo CD (namespace-scoped RBAC, 24h token; re-run rotates it)
	@sh lab/multicluster/spoke-register.sh $(SPOKE)

mc-spoke-rotate: ## Rotate every registered spoke's hub token with less than MIN_HOURS left (default 8); skips unregistered spokes and a stopped lab
	@MIN_HOURS="$(or $(MIN_HOURS),8)" sh lab/multicluster/spoke-rotate.sh

mc-spoke-rotate-schedule: ## Opt-in: install a user LaunchAgent (macOS) running mc-spoke-rotate every 6 hours; on Linux, print the crontab line
	@sh lab/multicluster/rotate-schedule.sh install

mc-spoke-rotate-unschedule: ## Remove the LaunchAgent installed by mc-spoke-rotate-schedule
	@sh lab/multicluster/rotate-schedule.sh uninstall

mc-spoke-rotate-schedule-status: ## Report whether the rotation LaunchAgent is installed and its last log lines
	@sh lab/multicluster/rotate-schedule.sh status

mc-spoke-deregister: ## Phase 2.7.3: remove SPOKE=<dev|uat|prod> from the hub and delete its access objects (keeps the workload namespace)
	@sh lab/multicluster/spoke-deregister.sh $(SPOKE)

lab-mc-test-lifecycle: ## Phase 2.7.3: mutating create/no-op/destroy/no-op proof for the multicluster profile (no member may exist first)
	@sh tests/multicluster/test-lifecycle.sh

mc-test-registration: ## Phase 2.7.3: mutating registration/rotation/RBAC/cross-token/probe/deregistration proof (requires REVISION=<pushed branch>)
	@sh tests/multicluster/test-registration.sh

mc-spoke-eso-install: ## Phase 2.7.4: install ESO on SPOKE=<dev|uat|prod> - one scoped release that owns that spoke's own webhook/cert-controller
	@case "$(SPOKE)" in dev|uat|prod) ;; *) echo "FAIL: SPOKE must be exactly one of: dev uat prod (got '$(SPOKE)')" >&2; exit 1 ;; esac
	@LAB_CLUSTER=$(SPOKE) sh lab/eso/install.sh

mc-spoke-source-secret: ## Phase 2.7.4: ensure (or ACTION=--rotate/--delete) the ESO source Secret on SPOKE=<dev|uat|prod>; value from stdin or a hidden prompt, never an argument
	@case "$(SPOKE)" in dev|uat|prod) ;; *) echo "FAIL: SPOKE must be exactly one of: dev uat prod (got '$(SPOKE)')" >&2; exit 1 ;; esac
	@LAB_CLUSTER=$(SPOKE) sh lab/eso/provision-source-secret.sh $(SPOKE) $(ACTION)

mc-bootstrap: ## Phase 2.7.4: hub root Application, profile local-multicluster (one Application per registered spoke; accepts REVISION=)
	@LAB_CLUSTER=hub sh lab/gitops/bootstrap.sh

mc-up: ## Phase 2.7.4: idempotent end-to-end bring-up - clusters, hub Argo CD + repo, per-spoke register/ESO/source Secret, hub bootstrap (SPOKES=, REVISION=)
	@sh lab/multicluster/up.sh

mc-test-e2e: ## Phase 2.7.4: mutating end-to-end proof - generator selection, per-spoke ESO/rotation/self-heal isolation, safe deregistration, hub uninstall (requires REVISION=<pushed branch>)
	@sh lab/multicluster/token-preflight.sh
	@sh tests/multicluster/test-e2e.sh

metrics-server-chart-fetch: ## Phase 2.8.2: download and checksum-verify the pinned metrics-server chart into .tools/charts/
	@sh lab/metrics-server/chart-fetch.sh

metrics-server-render: ## Phase 2.8.2: fully offline render of metrics-server with the lab values; proves object set, digest-pinned image, no RBAC wildcard, restricted security context
	@sh lab/metrics-server/render.sh

check-metrics-server-chart: metrics-server-render ## Phase 2.8.2: alias of metrics-server-render (needs the chart fetched; not part of validate, like check-eso-chart)

metrics-server-install: ## Phase 2.8.2: fail-closed idempotent install on lab-lite or LAB_CLUSTER=dev|uat|prod (never the hub); LAB-ONLY --kubelet-insecure-tls
	@sh lab/metrics-server/install.sh

metrics-server-status: ## Phase 2.8.2: read-only release/Deployment/APIService/node-metrics check (LAB_CLUSTER=)
	@sh lab/metrics-server/status.sh

metrics-server-uninstall: ## Phase 2.8.2: idempotent removal of the metrics-server release (LAB_CLUSTER=)
	@sh lab/metrics-server/uninstall.sh

mc-spoke-metrics-server: ## Phase 2.8.2: install metrics-server on SPOKE=<dev|uat|prod>
	@case "$(SPOKE)" in dev|uat|prod) ;; *) echo "FAIL: SPOKE must be exactly one of: dev uat prod (got '$(SPOKE)')" >&2; exit 1 ;; esac
	@LAB_CLUSTER=$(SPOKE) sh lab/metrics-server/install.sh

obs-chart-fetch: ## Phase 6.1b: download and checksum-verify the pinned prometheus and grafana charts into .tools/charts/
	@sh lab/observability/chart-fetch.sh

obs-render: ## Phase 6.1b: fully offline render of hub and spoke stacks; proves object sets, pinned digests, restricted pods, least RBAC, no Secret, NetworkPolicy, agent/receiver wiring (needs the charts; not in validate)
	@sh lab/observability/render.sh

obs-install: ## Phase 6.1b: fail-closed idempotent install, LAB_CLUSTER=hub first, then dev|uat|prod; generates per-spoke remote-write credentials; LAB-ONLY plain HTTP
	@sh lab/observability/install.sh

obs-status: ## Phase 6.1b: read-only health; hub: 401 without credentials, series by cluster (EXPECT_CLUSTERS=), Grafana datasource and dashboards; spoke: samples sent, none failed
	@sh lab/observability/status.sh

obs-uninstall: ## Phase 6.1b: idempotent removal (LAB_CLUSTER=); a spoke also loses its user on the hub
	@sh lab/observability/uninstall.sh

backup-chart-fetch: ## Phase 6.2a: download and checksum-verify the pinned velero chart into .tools/charts/
	@sh lab/backup/chart-fetch.sh

backup-render: ## Phase 6.2a: fully offline render of Velero for hub/dev/uat/prod; pinned images, least RBAC (no cluster-admin), restricted pod, own bucket, schedule scope (needs the chart; not in validate)
	@sh lab/backup/render.sh

backup-store-up: ## Phase 6.2a: start the lab backup store (versitygw on the kind network, S3 port only, data under .local/backups)
	@sh lab/backup/store.sh up

backup-store-down: ## Phase 6.2a: remove the store container; backups, metadata and keys stay in .local/backups
	@sh lab/backup/store.sh down

backup-store-status: ## Phase 6.2a: store running; buckets and owners
	@sh lab/backup/store.sh status

backup-install: ## Phase 6.2a: fail-closed idempotent Velero install on LAB_CLUSTER=hub|dev|uat|prod; own bucket and key in the store
	@sh lab/backup/install.sh

backup-status: ## Phase 6.2a: read-only - release, Velero, BackupStorageLocation Available, newest completed backup under 13h (LAB_CLUSTER=)
	@sh lab/backup/status.sh

backup-uninstall: ## Phase 6.2a: remove Velero from LAB_CLUSTER=; its backups and key stay in the store
	@sh lab/backup/uninstall.sh

backup-now: ## Phase 6.2a: on-demand backup with the schedule's spec; fails unless Completed with no error (LAB_CLUSTER=)
	@sh lab/backup/now.sh

backup-restore-check: ## Phase 6.2a: non-destructive - restore the newest backup into throwaway namespaces, compare Secrets by SHA-256, remove them (LAB_CLUSTER=)
	@sh lab/backup/restore-check.sh

backup-drill-spoke: ## Phase 6.2b: DESTRUCTIVE drill - delete SPOKE=<dev|uat|prod>, rebuild it from Git plus its newest backup, verify by hashes, print the RTO (needs CONFIRM=yes)
	@sh lab/multicluster/token-preflight.sh
	@sh lab/backup/drill-spoke.sh "$(SPOKE)" $(if $(filter yes,$(CONFIRM)),--confirm,)

backup-drill-hub: ## Phase 6.2b: DESTRUCTIVE drill - delete the hub, rebuild it, restore argocd and monitoring, verify the spokes reconnect and keep writing, print the RTO (needs CONFIRM=yes)
	@sh lab/multicluster/token-preflight.sh
	@sh lab/backup/drill-hub.sh $(if $(filter yes,$(CONFIRM)),--confirm,)

workload-hpa-handover: ## Phase 2.8.2: before Git enables an HPA for an existing Deployment, give its current spec.replicas a second field owner so Argo CD letting go never drops it to 1 (NS= DEPLOYMENT=, LAB_CLUSTER=)
	@sh lab/workload/hpa-handover.sh $(NS) $(DEPLOYMENT)

workload-test-autoscaling: ## Phase 2.8.2: mutating proof of the prod HPA - metrics served, static->HPA hand-over never below minReplicas, scale-up under load with Argo CD Synced, scale-down, static Deployments still reconciled (lab-lite or LAB_CLUSTER=prod)
	@sh tests/workload/test-autoscaling.sh

workload-test-resilience: ## Phase 2.8.1: mutating proof of the chart's resilience contract on the prod workload (zero-error rollout, PDB eviction, NetworkPolicy, spread, self-heal); lab-lite by default or LAB_CLUSTER=prod; RESILIENCE_BASELINE=1 adds an informational run without preStop
	@sh tests/workload/test-resilience.sh

lab-test-eks-identity-offline: ## Phase 3.3.4b: fully offline positive/negative matrix for check_eks_cluster_identity() (fake kubectl/aws, no cluster, no AWS, no network - DESIGNED/NOT DEPLOYED)
	@sh tests/lab/test-eks-identity-offline.sh

eks-test-spoke-secret: ## Phase 3.4.4b: offline matrix for lab/eks/spoke-cluster-secret.sh (EKS cluster Secret with awsAuthConfig, no token) + its selection contract with the aws-eks profile
	@sh tests/eks/test-spoke-cluster-secret.sh

# Phase 4a (ADR-0025): Keycloak, the lab-only identity provider, on the
# lab-multicluster hub.
idp-install: ## Phase 4a: install Keycloak on the hub (LAB_CLUSTER=hub): generated secrets kept in-cluster, realm from Git, test-user passwords in .local/identity/
	@sh lab/identity/install.sh

idp-status: ## Phase 4a: read-only live check: Ready, in-cluster issuer, one token per test user with its groups claim, wrong password refused (LAB_CLUSTER=hub)
	@sh lab/identity/status.sh

idp-uninstall: ## Phase 4a: delete namespace keycloak and .local/identity/ (LAB_CLUSTER=hub, CONFIRM=yes)
	@sh lab/identity/uninstall.sh

check-identity: ## Phase 4a: offline checks of the identity provider: pinned image, restricted pod, in-cluster issuer, realm without secrets matching the tables
	@sh lab/identity/render.sh

check-identity-regression: ## Phase 4a: 16 mutation cases for check-identity (secrets in the realm, public client, unpinned image, escalation, ...)
	@sh tests/identity/test-identity-render.sh

check-argocd-rbac: ## Phase 4b: offline checks of Argo CD's SSO and roles: admin off, OIDC to the lab issuer with the secret by reference, every group mapped, developers limited to their environment
	@sh lab/argocd/rbac-check.sh

check-argocd-rbac-regression: ## Phase 4b: mutation cases for check-argocd-rbac (admin on, wildcard grant, cross-environment developer, literal secret, ...)
	@sh tests/argocd/test-rbac-check.sh

check-elevations: ## Phase 4d: offline - fails when an Identity Center elevation in terraform/envs/identity-center/elevations.auto.tfvars.json has expired or starts more than 7 days ahead
	@sh scripts/validate/check-elevations.sh

check-elevations-regression: ## Phase 4d: 12 accept/reject cases for check-elevations with a fixed clock
	@sh tests/validate/test-elevations.sh

mc-spoke-rotate-regression: ## 18 cases for the spoke token rotation decision and the token lifetime bound, with a fixed clock (no cluster)
	@sh tests/multicluster/test-spoke-rotate.sh

check-grafana-sso: ## Phase 4c: offline checks of Grafana's Keycloak sign-in: lab issuer, PKCE, no secret in the values, callback allowed by the realm, roles from the realm's groups, unmapped users refused
	@sh lab/observability/sso-check.sh

check-grafana-sso-regression: ## Phase 4c: 13 mutation cases for check-grafana-sso (secret in the values, Viewer default, Admin for auditors, ...)
	@sh tests/observability/test-grafana-sso-check.sh

obs-test-sso: ## Phase 4c: live on the hub - the real Grafana -> Keycloak -> Grafana sign-in per test user with curl: Admin, Viewer without datasources:write, no group refused, no session 401
	@sh tests/observability/test-grafana-sso.sh

argocd-breakglass: ## Phase 4b: turn the Argo CD local admin on for HOURS (1..8, default 1) with a REASON, recorded and alerted (LAB_CLUSTER=, CONFIRM=yes)
	@sh lab/argocd/breakglass.sh on $(if $(filter yes,$(CONFIRM)),--confirm,)

argocd-breakglass-off: ## Phase 4b: turn the Argo CD local admin off again and resolve the break-glass alert (LAB_CLUSTER=)
	@sh lab/argocd/breakglass.sh off

argocd-breakglass-status: ## Phase 4b: read-only - is the local admin on, by whom, why, until when; fails when expired or unrecorded (LAB_CLUSTER=)
	@sh lab/argocd/breakglass.sh status

argocd-test-sso: ## Phase 4b: read-only live role matrix on the hub - a Keycloak token per test user against the Argo CD API (list, get, dry-run sync), local admin refused
	@sh lab/multicluster/token-preflight.sh
	@sh tests/argocd/test-sso-rbac.sh

argocd-test-breakglass: ## Phase 4b: live break-glass cycle on the hub - on, admin login works and the alert is active, off, old token and login refused, alert resolved
	@sh tests/argocd/test-breakglass.sh

# Phase 6.4a (ADR-0024): the sandbox AWS session, run by an operator in
# Phase 6.4b only (docs/runbooks/eks-sandbox-session.md). Every target
# needs AWS_PROFILE set to the sandbox profile; none runs in validate or CI.
eks-session-preflight: ## Phase 6.4a: read-only check of the sandbox account (profile, allowlist, budget, leftovers, add-on versions)
	@bash scripts/terraform/aws-session.sh preflight

eks-session-plan: ## Phase 6.4a: saved plan for one stack (STACK=budget|network-platform|eks-platform|network-dev|eks-dev|identity-dev)
	@bash scripts/terraform/aws-session.sh plan "$(STACK)"

eks-session-apply: ## Phase 6.4a: apply the saved plan of one stack (STACK=..., CONFIRM=yes)
	@bash scripts/terraform/aws-session.sh apply "$(STACK)"

eks-session-kubeconfig: ## Phase 6.4a: write .local/kubeconfig-eks-hub and .local/kubeconfig-eks-dev
	@bash scripts/terraform/aws-session.sh kubeconfig

eks-session-hub: ## Phase 6.4a: spoke access + ESO on dev, the dev secret's synthetic value, Argo CD + spoke registration + root Application on the hub
	@sh lab/eks/session-hub.sh up

eks-session-verify: ## Phase 6.4a: read-only evidence (Applications, ExternalSecret through Pod Identity, /api/info) into .local/eks-sandbox/evidence/
	@sh lab/eks/session-verify.sh

eks-session-teardown: ## Phase 6.4a: remove what Argo CD deployed and its root, before any destroy
	@sh lab/eks/session-hub.sh teardown

eks-session-destroy: ## Phase 6.4a: destroy one stack, last one first (STACK=..., CONFIRM=yes)
	@bash scripts/terraform/aws-session.sh destroy "$(STACK)"

eks-session-sweep: ## Phase 6.4a: read-only; fails while anything billable is left in the sandbox region
	@bash scripts/terraform/aws-session.sh sweep

eks-session-regression: ## Phase 6.4a: every guard of scripts/terraform/aws-session.sh, with fake aws and terraform (no AWS, no network)
	@sh tests/eks/test-aws-session-guards.sh

image-build: ## Phase 5.1a: docker build of apps/smoke (unit tests in the build stage) + non-root check, saved as .tools/out/image/smoke.tar
	@sh scripts/image/image.sh build

image-scan: ## Phase 5.1a: trivy - fails on any fixable HIGH/CRITICAL vulnerability or HIGH/CRITICAL Dockerfile misconfiguration
	@sh scripts/image/image.sh scan

image-sbom: ## Phase 5.1a: syft - CycloneDX SBOM at .tools/out/image/smoke.cdx.json
	@sh scripts/image/image.sh sbom

image-all: ## Phase 5.1a: image-build + image-scan + image-sbom
	@sh scripts/image/image.sh all

image-build-multi: ## Phase 5.1b: linux/amd64 + linux/arm64 OCI index (cross-compiled, pinned BuildKit), both platforms required
	@sh scripts/image/image.sh build-multi

image-publish: ## Phase 5.1b: push the multi-platform index to GHCR (CI on main only; IMAGE_PUBLISH_CONFIRM=yes to override)
	@sh scripts/image/image.sh publish

image-scan-remote: ## Phase 5.1b: trivy on every platform of IMAGE=<repo>@sha256:... (default: the last published reference)
	@sh scripts/image/image.sh scan-remote

image-sign: ## Phase 5.1b: cosign keyless signature of the index + CycloneDX SBOM attestation per platform (CI OIDC)
	@sh scripts/image/image.sh sign

image-verify: ## Phase 5.1b: cosign verify + verify-attestation of IMAGE=<repo>@sha256:... against the exact main-workflow identity
	@sh scripts/image/image.sh verify

image-test-verify: ## Phase 5.1b: offline - fake cosign/docker pin the exact signer identity, the verified references, fail-closed paths and publish's CI-only guard
	@sh tests/image/test-image-verify.sh

promote: ## Phase 5.1c/6.3c: promote APP=smoke (default) or notes into ENV=dev (DIGEST=sha256:... from main) | uat (from dev) | prod (from uat); verifies the signature first, edits the two overlays + ledger, never commits
	@APP="$(APP)" ENV="$(ENV)" DIGEST="$(DIGEST)" sh scripts/promote/promote.sh

promotion-verify: ## Phase 5.1c: online - every overlay image of our repository verifies (signature + SBOM attestations, exact identity)
	@sh scripts/promote/verify-overlays.sh

check-promotion: ## Phase 5.1c: offline - per-overlay pinned images, local/aws agree, ledger order dev<-main uat<-dev prod<-uat, append-only
	@bash scripts/validate/check-promotion.sh

promote-test: ## Phase 5.1c: offline - promote.sh + check-promotion end to end in a scratch copy with fake cosign/docker
	@sh tests/promote/test-promote.sh

argocd-chart-fetch: ## Download and checksum-verify the pinned Argo CD chart into .tools/charts/ (the only target allowed to fetch it)
	@sh lab/argocd/chart-fetch.sh

argocd-render: ## Fully offline Helm render of the pinned chart/values; proves every image is approved and digest-pinned
	@sh lab/argocd/render.sh

argocd-install: ## Fail-closed idempotent install: absent->install, exact match->no-op, any drift->fail closed
	@sh lab/argocd/install.sh

argocd-status: ## Report Argo CD release/workload/CRD status (read-only)
	@sh lab/argocd/status.sh

argocd-lock-default: ## ADR-0027: lock Argo CD's default AppProject (no source, destination or kind); refuses while any Application uses it; argocd-install/upgrade run it too (LAB_CLUSTER=)
	@sh lab/argocd/default-project.sh lock

argocd-unlock-default: ## ADR-0027: Argo CD's open default AppProject again, ONLY to roll back to a revision whose root still names it (LAB_CLUSTER=, CONFIRM=yes)
	@sh lab/argocd/default-project.sh unlock $(if $(filter yes,$(CONFIRM)),--confirm,)

argocd-uninstall: ## Uninstall the Argo CD release; CRDs retained; namespace deleted only if owned and inventory-clean
	@sh lab/argocd/uninstall.sh

argocd-port-forward: ## Foreground port-forward to the Argo CD server UI/API at https://localhost:8443
	@sh lab/argocd/port-forward.sh

argocd-test-runtime-health: ## Read-only runtime health checks against an installed Argo CD release
	@sh tests/argocd/test-runtime-health.sh

argocd-test-lifecycle: ## Mutating: proves install/no-op/uninstall idempotency and CRD retention end-to-end
	@sh tests/argocd/test-idempotency.sh

# --- Phase 2.3: private repository GitOps bootstrap ---
# Network effects: gitops-repo-setup contacts api.github.com (reads/adds
#   exactly one deploy key) and reads the argocd-ssh-known-hosts-cm
#   ConfigMap; gitops-bootstrap/-test-lifecycle contact GitHub over SSH
#   (git ls-remote only, via the project's own deploy key). No other
#   target performs any network access.
# Filesystem effects: gitops-repo-setup writes .local/gitops/github-
#   deploy-key(.pub) only if absent (mode 600, never overwritten);
#   gitops-bootstrap may write a temporary rendered root manifest under
#   .local/gitops/ for a non-"main" REVISION. gitops-repo-remove deletes
#   those same two key files. No other target writes to disk.
# GitHub mutation: only gitops-repo-setup (adds a read-only deploy key,
#   only if absent) and gitops-repo-remove (deletes it) ever mutate
#   GitHub. gitops-repo-check is the read-only equivalent of
#   gitops-repo-setup - it inspects and reports, it never adds/removes
#   anything.
# Cluster mutation: gitops-repo-setup creates the Argo CD repository
#   Secret (only if absent); gitops-bootstrap applies the root
#   Application (only if absent, fails closed on drift); gitops-uninstall
#   deletes the root Application/its cascade/owned namespaces only
#   (never Argo CD, its CRDs, the repository Secret, or the deploy key);
#   gitops-test-lifecycle performs all of the above plus a deliberate,
#   self-healed ConfigMap drift. gitops-render, gitops-status, and
#   gitops-test never mutate the cluster.
# Preconditions: the project kind cluster and Argo CD must already be
#   installed and healthy (`make lab-create argocd-install`) for every
#   target except gitops-render (fully offline).
# Idempotency: gitops-repo-setup, gitops-bootstrap, and gitops-uninstall
#   are all safe to run repeatedly - each is a true no-op once its goal
#   state is already met. No target here implicitly deletes the deploy
#   key; only gitops-repo-remove does, and only with CONFIRM=REMOVE.

gitops-repo-setup: ## Idempotently provision the deploy key, GitHub deploy key, and Argo CD repository Secret (mutates GitHub + cluster + .local/gitops/)
	@sh lab/gitops/repo-setup.sh

gitops-repo-check: ## Read-only inspection of the same repository-authentication state (no mutation)
	@GITOPS_CHECK_ONLY=1 sh lab/gitops/repo-setup.sh

gitops-repo-remove: ## Remove the repository Secret, GitHub deploy key, and local key files (requires CONFIRM=REMOVE; never run by the lifecycle test)
	@sh lab/gitops/repo-remove.sh

gitops-render: ## Fully offline Helm render of gitops/bootstrap (in validate since 6.3c); proves 1 AppProject, smoke's ApplicationSet + one per enabled component, 3 generators/0 Secrets/no wildcards (accepts REVISION=<value>)
	@sh lab/gitops/render.sh

gitops-bootstrap: ## Fail-closed idempotent apply of the root Application only (accepts REVISION=<value>, default main)
	@sh lab/gitops/bootstrap.sh

gitops-status: ## Report root Application/AppProject/ApplicationSet/generated Applications/ConfigMaps status (read-only)
	@sh lab/gitops/status.sh

gitops-test: ## Read-only runtime health checks against an already-bootstrapped Phase 2.3 state
	@sh tests/gitops/test-runtime-health.sh

gitops-uninstall: ## Two-phase transactional uninstall (Phase 2.6.3a): read-only preflight classification of dev/uat/prod, zero mutation on any unclassifiable object; then deletes the root Application (foreground cascade) and only namespaces Phase A cleared; retains a namespace an active ESO scoped release still targets; preserves Argo CD/CRDs/repo Secret/deploy key
	@sh lab/gitops/uninstall.sh

gitops-switch-revision: ## Phase 2.6.3a: safely switch the root Application's targetRevision in place (patch, never delete+recreate); preserves UID/finalizers; requires 3 stable reads; rolls back automatically on failure (REVISION=<value>)
	@if [ "$(LAB_CLUSTER)" = hub ]; then sh lab/multicluster/token-preflight.sh; fi
	@sh lab/gitops/switch-revision.sh

gitops-retire-appproject-kind: ## Phase 2.6.3a: drain SecretStore/ExternalSecret from one environment before narrowing the AppProject whitelist (ENV=dev|uat|prod ACTION=--drain)
	@sh lab/gitops/retire-appproject-kind.sh $(ENV) $(ACTION)

gitops-resume-appproject-kind: ## Phase 2.6.3a: resume automated sync after retire-appproject-kind's drain + the whitelist-narrowing Git change have both landed (ENV=dev|uat|prod)
	@sh lab/gitops/retire-appproject-kind.sh $(ENV) --resume

gitops-test-lifecycle: ## Mutating: proves bootstrap/no-op/self-heal/isolation/uninstall/no-op end-to-end (requires REVISION=<pushed branch>)
	@sh tests/gitops/test-lifecycle.sh

gitops-test-revision-switch: ## Phase 2.6.3a: mutating, proves switch-revision.sh converges/rolls-back correctly (requires REVISION=<pushed branch>; switches back to BASE_REVISION, default main)
	@sh tests/gitops/test-revision-switch.sh

gitops-test-appproject-kind-retirement: ## Phase 2.6.3a: mutating, proves the 8-step SecretStore/ExternalSecret drain/resume sequence end-to-end
	@sh tests/gitops/test-appproject-kind-retirement.sh

eso-chart-fetch: ## Download and checksum-verify the pinned External Secrets Operator chart (only target allowed to fetch it)
	@sh lab/eso/chart-fetch.sh

eso-render: ## Fully offline render + collision/ownership proof for the decoupled CRD set and both scoped controller releases
	@sh lab/eso/render.sh

check-eso-chart: ## Offline lint + collision/ownership proof for the ESO chart (standalone - requires a network chart fetch, so not part of `make validate`)
	@sh scripts/validate/check-eso-chart.sh

eso-crds-install: ## R-13: apply only the 25 ESO CRDs (kubectl server-side apply, no Helm release) - run before gitops-bootstrap on a fresh lab-lite
	@sh lab/eso/install-crds.sh

eso-install: ## Fail-closed idempotent install: 25 CRDs (kubectl apply, no Helm ownership) + two scoped Helm releases
	@sh lab/eso/install.sh

eso-status: ## Report CRD/release/Deployment health for both scoped releases (read-only)
	@sh lab/eso/status.sh

eso-uninstall: ## Uninstall all three scoped releases (prod, dev, then uat; accepts ENV=dev|uat|prod for one at a time); never touches the 25 CRDs; refuses to uninstall uat while dev or prod still exists
	@sh lab/eso/uninstall.sh $(ENV)

eso-test-runtime-health: ## Read-only runtime health checks against an already-installed ESO bootstrap
	@sh tests/eso/test-runtime-health.sh

eso-test-lifecycle: ## Mutating: proves install/no-op/uninstall(CRDs retained)/no-op/restore end-to-end
	@sh tests/eso/test-idempotency.sh

eso-provision-source-secret: ## Phase 2.6.2: create/rotate (default) or delete (ACTION=--delete) the imperative, out-of-Git source Secret for ENV=dev|uat|prod; value is read from stdin or an echo-disabled prompt, never a CLI argument
	@sh lab/eso/provision-source-secret.sh $(ENV) $(ACTION)

eso-test-secret-lifecycle: ## Phase 2.6.2: mutating end-to-end proof of the SecretStore/ExternalSecret contract (provision/reconcile/mount/rotate/propagate/delete-recreate/no-op/uninstall/restore); prints only hashes and states, never secret values; reconciles from the current pushed branch, restores to RESTORE_REVISION (default main)
	@sh tests/eso/test-secret-lifecycle.sh

eso-test-provision-source-secret-idempotency: ## Phase 2.6.3b: mutating proof of provision-source-secret.sh's ensure/--rotate/--delete semantics and the global kubeconfig fingerprint helper's isolation (restores the pre-test value/state on exit)
	@sh tests/eso/test-provision-source-secret-idempotency.sh

# Phase 2.7.1: Terraform toolchain and offline validation only. No
# target below ever runs `plan`/`apply` against real AWS, contacts an
# AWS endpoint, or requires an AWS account/credential/profile - see
# .local/evidence/phase-2.7-eks-aws-foundation-plan.md and
# docs/adr/0011-terraform-foundation.md. `terraform` itself is
# installed exclusively via `make tools-install` (the same pinned,
# checksum-verified .tools/bin/ pipeline as kind/kubectl/helm) - never
# globally, never via a GitHub Action.
terraform-fmt: ## Phase 3.1: terraform fmt -check against every terraform/*.tf file, recursively (fully offline, zero AWS contact) - a single recursive check from terraform/ already covers every root module and child module, since formatting is independent of root-module/state boundaries
	@.tools/bin/terraform -chdir=terraform fmt -check -diff -recursive

terraform-init: ## Phase 3.1: terraform init -backend=false in EVERY discovered Terraform root module (terraform/, terraform/bootstrap/, each terraform/envs/*/ - see scripts/lab/terraform-root-modules.sh, the single source of truth for this list); only network contact is the public Terraform Registry fetching pinned providers/modules; zero AWS contact, no backend, no state
	@for m in $$(sh scripts/lab/terraform-root-modules.sh); do \
		echo "terraform-init: $$m"; \
		.tools/bin/terraform -chdir="$$m" init -backend=false || exit 1; \
	done

terraform-validate: ## Phase 3.1: terraform validate in EVERY discovered Terraform root module (syntax/internal-consistency only; run terraform-init first; never contacts AWS or any provider API)
	@for m in $$(sh scripts/lab/terraform-root-modules.sh); do \
		echo "terraform-validate: $$m"; \
		.tools/bin/terraform -chdir="$$m" validate || exit 1; \
	done

terraform-test: ## Phase 3.1: terraform test in EVERY discovered Terraform root module using mock_provider "aws" where applicable (zero AWS credentials, zero AWS network contact, zero real resources created; run terraform-init first)
	@for m in $$(sh scripts/lab/terraform-root-modules.sh); do \
		echo "terraform-test: $$m"; \
		.tools/bin/terraform -chdir="$$m" test || exit 1; \
	done

terraform-validate-offline: ## Phase 3.1: full offline Terraform toolchain validation in one pass, across every discovered root module (fmt -check, init -backend=false, validate, test/mock_provider); never plan/apply against AWS, zero AWS contact
	@.tools/bin/terraform -chdir=terraform fmt -check -diff -recursive
	@for m in $$(sh scripts/lab/terraform-root-modules.sh); do \
		echo "terraform-validate-offline: $$m"; \
		.tools/bin/terraform -chdir="$$m" init -backend=false || exit 1; \
		.tools/bin/terraform -chdir="$$m" validate || exit 1; \
		.tools/bin/terraform -chdir="$$m" test || exit 1; \
	done
	@echo "OK: terraform-validate-offline passed for every discovered root module - fmt/init(-backend=false)/validate/test all offline, zero AWS contact"

check-terraform-offline: ## Phase 3.1: deterministic enforcement of the Terraform offline contract across every root module (exact pins per root, lockfile per root names the expected provider, no configured backend anywhere, no real AWS resource outside bootstrap/envs/*, no real AWS data source outside the narrow allowlist, no operative provider "aws" block, every AWS-referencing Terraform test declares mock_provider, no real terraform plan/apply in scripts/Makefile/workflows, no id-token/aws-actions/AWS-credential surface, no real account id/ARN, offline targets use -backend=false, nothing tracked that should not be)
	@bash scripts/validate/check-terraform-offline.sh

check-terraform-offline-regression: ## Regression-test check-terraform-offline.sh's accept/reject matrix against throwaway fixture repositories
	@sh tests/terraform/test-offline-contract.sh

# Phase 5.2a (ADR-0018): Terraform against a local AWS emulator (moto,
# pinned by digest) on loopback. Never AWS: scripts/terraform/emulator.sh
# is the only place plan/apply run, and check-terraform-offline keeps its
# guards. ROOT= limits the run to one or more root modules.
tf-emulator-up: ## Phase 5.2a: start the local AWS emulator container on loopback (needs docker)
	@bash scripts/terraform/emulator.sh up

tf-emulator-down: ## Phase 5.2a: remove the local AWS emulator container
	@bash scripts/terraform/emulator.sh down

tf-emulator-plan: ## Phase 5.2a: plan root modules against the local emulator (ROOT=..., default all)
	@bash scripts/terraform/emulator.sh plan $(ROOT)

tf-emulator-apply: ## Phase 5.2a: plan, apply, re-plan (must be empty) and destroy against the local emulator (ROOT=..., default all)
	@bash scripts/terraform/emulator.sh apply $(ROOT)

tf-emulator-coverage: ## Phase 5.2a: like tf-emulator-apply for every root, recording each step's result in .tools/out/terraform/summary.tsv
	@bash scripts/terraform/emulator.sh coverage $(ROOT)

tf-emulator-ci: ## Phase 5.2c: tf-emulator-coverage for every root, failing unless each result equals its row in terraform/emulator-coverage.tsv (run by .github/workflows/terraform.yml)
	@bash scripts/terraform/emulator.sh ci


tf-static: ## Phase 5.2b: trivy config on the tracked Terraform code - fails on HIGH/CRITICAL unless terraform/.trivyignore.yaml accepts it (dated, one file), or on a stale exception
	@bash scripts/terraform/static-analysis.sh