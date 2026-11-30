#!/bin/sh
# ADR-0027: lock down, unlock or report Argo CD's `default` AppProject.
#
#   sh lab/argocd/default-project.sh status   - exit 0 locked, 3 open
#   sh lab/argocd/default-project.sh lock     - idempotent; refuses while any
#                                               Application is in `default`
#   sh lab/argocd/default-project.sh unlock --confirm
#                                             - Argo CD's open default again,
#                                               only for a rollback to a
#                                               revision whose root names it
#
# `lock` replaces the whole spec with lab/argocd/default-project.yaml's
# (JSON patch on /spec), so no field of the open default survives.
set -eu

if [ ! -f "scripts/lab/_lib.sh" ]; then
  echo "FAIL: must be run from the repository root (scripts/lab/_lib.sh not found)" >&2
  exit 1
fi
. scripts/lab/_lib.sh
require_repo_root
. scripts/argocd/_lib.sh
. scripts/argocd/default-project-lib.sh
check_cluster_identity >/dev/null || { echo "FAIL: cluster '$PROJECT_CLUSTER_NAME' is missing or does not match its expected identity" >&2; exit 1; }

action="${1:-}"
yq_bin=".tools/bin/yq"
[ -x "$yq_bin" ] || { echo "FAIL: $yq_bin not found - run 'make tools-install'" >&2; exit 1; }
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT INT TERM

# Argo CD creates `default` shortly after the application-controller starts.
n=0
until pkubectl -n "$ARGOCD_NAMESPACE" get appproject default >/dev/null 2>&1; do
  n=$((n + 1))
  [ "$n" -le 30 ] || { echo "FAIL: AppProject 'default' did not appear in '$ARGOCD_NAMESPACE' within 60s" >&2; exit 1; }
  sleep 2
done

live_locked() {
  pkubectl -n "$ARGOCD_NAMESPACE" get appproject default -o jsonpath='{.spec}' > "$work/live.json"
  [ -s "$work/live.json" ] || echo '{}' > "$work/live.json"
  argocd_default_spec_locked "$work/live.json"
}

case "$action" in
  status)
    if why="$(live_locked)"; then
      echo "OK: AppProject 'default' on '$PROJECT_CLUSTER_NAME' is locked (allows nothing)"
      exit 0
    fi
    echo "AppProject 'default' on '$PROJECT_CLUSTER_NAME' is OPEN: $why"
    exit 3
    ;;
  lock)
    if live_locked >/dev/null; then
      echo "OK: AppProject 'default' already locked - no-op"
      exit 0
    fi
    in_default="$(pkubectl -n "$ARGOCD_NAMESPACE" get applications -o jsonpath='{range .items[?(@.spec.project=="default")]}{.metadata.name}{" "}{end}')"
    if [ -n "$in_default" ]; then
      echo "FAIL: Application(s) still in AppProject 'default': $in_default- refusing to lock it (move them to their own project first; the root belongs in platform-bootstrap, make gitops-switch-revision)" >&2
      exit 1
    fi
    "$yq_bin" -o=json '[{"op": "replace", "path": "/spec", "value": .spec}]' "$ARGOCD_DEFAULT_PROJECT_FILE" > "$work/patch.json"
    pkubectl -n "$ARGOCD_NAMESPACE" patch appproject default --type json --patch-file "$work/patch.json" >/dev/null
    if ! why="$(live_locked)"; then
      echo "FAIL: AppProject 'default' still open after the patch: $why" >&2
      exit 1
    fi
    echo "OK: AppProject 'default' locked on '$PROJECT_CLUSTER_NAME' (no source, destination or kind; 0 Applications used it)"
    ;;
  unlock)
    [ "${2:-}" = "--confirm" ] || { echo "FAIL: unlocking 'default' lets any admin-created Application deploy anything anywhere - rerun with CONFIRM=yes, and only to roll back to a revision whose root still names 'default'" >&2; exit 1; }
    printf '%s' '[{"op":"replace","path":"/spec","value":{"sourceRepos":["*"],"destinations":[{"server":"*","namespace":"*"}],"clusterResourceWhitelist":[{"group":"*","kind":"*"}]}}]' > "$work/patch.json"
    pkubectl -n "$ARGOCD_NAMESPACE" patch appproject default --type json --patch-file "$work/patch.json" >/dev/null
    echo "OK: AppProject 'default' UNLOCKED on '$PROJECT_CLUSTER_NAME' (Argo CD's open default). Lock it again with make argocd-lock-default once the rollback is over."
    ;;
  *)
    echo "FAIL: usage: sh lab/argocd/default-project.sh <status|lock|unlock --confirm>" >&2
    exit 1
    ;;
esac
