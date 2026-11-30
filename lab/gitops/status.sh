#!/bin/sh
# Read-only Phase 2.3 GitOps status report: root Application, AppProject,
# ApplicationSet, generated Applications, environment ConfigMaps. Never
# mutates anything. Backs `make gitops-status`.
set -eu

if [ ! -f "scripts/lab/_lib.sh" ]; then
  echo "FAIL: must be run from the repository root (scripts/lab/_lib.sh not found)" >&2
  exit 1
fi
# shellcheck source=../../scripts/lab/_lib.sh
. scripts/lab/_lib.sh
require_repo_root
# shellcheck source=../../scripts/argocd/_lib.sh
. scripts/argocd/_lib.sh
# shellcheck source=../../scripts/gitops/_lib.sh
. scripts/gitops/_lib.sh

if ! check_cluster_identity; then
  echo "FAIL: project cluster '$PROJECT_CLUSTER_NAME' is missing or does not match its expected identity" >&2
  exit 1
fi

echo "--- repository authentication (read-only check) ---"
GITOPS_CHECK_ONLY=1 sh lab/gitops/repo-setup.sh || true

echo "--- root Application ---"
if gitops_root_app_exists; then
  read -r rsync rhealth <<EOF
$(gitops_app_sync_health "$GITOPS_ROOT_APP_NAME")
EOF
  echo "NAME=$GITOPS_ROOT_APP_NAME SYNC=$rsync HEALTH=$rhealth"
else
  echo "root Application '$GITOPS_ROOT_APP_NAME': absent"
fi

echo "--- AppProjects ---"
for p in $GITOPS_BOOTSTRAP_PROJECT_NAME $GITOPS_PROJECT_NAMES; do
  if pkubectl -n "$ARGOCD_NAMESPACE" get appproject "$p" >/dev/null 2>&1; then
    pkubectl -n "$ARGOCD_NAMESPACE" get appproject "$p" -o jsonpath='name={.metadata.name} sourceRepos={.spec.sourceRepos} destinations={.spec.destinations} roles={.spec.roles[*].name}{"\n"}'
  else
    echo "AppProject '$p': absent"
  fi
done

echo "--- ApplicationSet ---"
if gitops_appset_exists; then
  pkubectl -n "$ARGOCD_NAMESPACE" get applicationset "$GITOPS_APPSET_NAME"
else
  echo "ApplicationSet '$GITOPS_APPSET_NAME': absent"
fi

echo "--- generated Applications ---"
for app in $(gitops_generated_apps); do
  if gitops_generated_app_exists "$app"; then
    read -r sync health <<EOF
$(gitops_app_sync_health "$app")
EOF
    echo "NAME=$app SYNC=$sync HEALTH=$health"
  else
    echo "Application '$app': absent"
  fi
done

echo "--- environment ConfigMaps ---"
if [ "$GITOPS_PROFILE" = "local-multicluster" ]; then
  # Phase 2.7.4: the workloads live on the spokes, not the hub.
  echo "profile local-multicluster: workloads run on the spokes - see 'make lab-mc-status'"
  exit 0
fi
for ns in dev uat prod; do
  cm="platform-smoke-${ns}-standard-workload-config"
  if pkubectl -n "$ns" get configmap "$cm" >/dev/null 2>&1; then
    pkubectl -n "$ns" get configmap "$cm" -o jsonpath="namespace=${ns} configmap=${cm} data={.data}{\"\n\"}"
  else
    echo "namespace=${ns}: configmap/${cm} absent"
  fi
done
