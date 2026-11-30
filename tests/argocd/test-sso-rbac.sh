#!/bin/sh
# Phase 4b (ADR-0025): the live role matrix on the lab-multicluster hub.
# Backs `make argocd-test-sso` (LAB_CLUSTER=hub). Read-only: syncs are
# dry runs, nothing in the cluster changes.
#   1. the client Secret argocd-oidc exists and the local admin is off;
#   2. a Keycloak id_token per test user against the Argo CD API:
#      - platform-admins: every Application, dry-run sync of any;
#      - developers-<env>: lists and gets only platform-*-<env>, dry-run
#        syncs them; 403 on the other environment and the root;
#      - auditors: every Application, 403 on sync;
#      - no group: lists nothing, 403 on get;
#   3. ADR-0026: every generated Application is in its environment's
#      AppProject, and the project refuses a destination in another
#      environment - an Application in platform-dev aimed at spoke-uat is
#      rejected at create, even for an admin (nothing is created);
#   4. a forged token gets 401, and the local admin's login 401.
set -eu
[ -f scripts/lab/_lib.sh ] || { echo "FAIL: must be run from the repository root" >&2; exit 1; }
[ "${LAB_CLUSTER:-}" = hub ] || { echo "FAIL: the role matrix runs on the hub (Keycloak and Argo CD) - LAB_CLUSTER=hub" >&2; exit 1; }
. scripts/lab/_lib.sh
require_repo_root
. scripts/argocd/_lib.sh
. scripts/identity/_lib.sh
check_cluster_identity >/dev/null || { echo "FAIL: cluster '$PROJECT_CLUSTER_NAME' is missing or does not match its expected identity" >&2; exit 1; }
work="$(mktemp -d)"
. tests/argocd/_sso.sh
trap sso_cleanup EXIT INT TERM

fail=0
ok() { echo "OK: $*"; }
bad() { echo "FAIL: $*" >&2; fail=1; }

# 1
pkubectl -n "$ARGOCD_NAMESPACE" get secret "$IDP_ARGOCD_SECRET" -o jsonpath='{.metadata.labels.app\.kubernetes\.io/part-of}' 2>/dev/null \
  | grep -qx argocd && ok "Secret $ARGOCD_NAMESPACE/$IDP_ARGOCD_SECRET present, labeled part-of=argocd" \
  || bad "Secret $ARGOCD_NAMESPACE/$IDP_ARGOCD_SECRET missing or unlabeled - make idp-install"
admin="$(pkubectl -n "$ARGOCD_NAMESPACE" get configmap argocd-cm -o jsonpath='{.data.admin\.enabled}')"
[ "$admin" = false ] && ok "argocd-cm: admin.enabled=false" || bad "argocd-cm: admin.enabled='$admin' - make argocd-breakglass-status"

sso_up
all="$(pkubectl -n "$ARGOCD_NAMESPACE" get applications -o jsonpath='{range .items[*]}{.metadata.name}{"\n"}{end}' | sort | tr '\n' ' ')"
only() { printf '%s\n' $all | grep -E -e "$1" | tr '\n' ' '; }

# 2
B='{"dryRun":true,"prune":false}'
# idle <app> - waits (up to 60 s) until the Application runs no operation:
# a dry-run sync is an operation too, and a second one while the first
# runs is refused with "another operation is already in progress".
idle() {
  for _ in $(seq 1 30); do
    ph="$(pkubectl -n "$ARGOCD_NAMESPACE" get application "$1" -o jsonpath='{.status.operationState.phase}' 2>/dev/null || true)"
    [ "$ph" != Running ] && [ "$ph" != Terminating ] && return 0
    sleep 2
  done
}
# expect <user> <METHOD> <app|-> <code> - one API call, compared.
expect() {
  if [ "$3" = - ]; then path="/api/v1/applications"; else path="/api/v1/applications/$3"; fi
  if [ "$2" = SYNC ]; then idle "$3"; code="$(sso_api "$work/tok.$1" POST "$path/sync" "$B")"
  else code="$(sso_api "$work/tok.$1" GET "$path")"; fi
  [ "$code" = "$4" ] && ok "$1: $2 ${3} -> $code" || bad "$1: $2 ${3} -> $code (want $4; $(head -c 160 "$work/body"))"
}
# lists <user> <expected space-separated names>
lists() {
  code="$(sso_api "$work/tok.$1" GET /api/v1/applications)"
  got="$(jq -r '.items // [] | .[].metadata.name' "$work/body" | sort | tr '\n' ' ')"
  [ "$code" = 200 ] && [ "$got" = "$2" ] && ok "$1 sees [${got% }]" || bad "$1 sees [${got% }] ($code), want [${2% }]"
}
for u in admin-user dev-user uat-user auditor-user nogroup-user; do sso_token "$u"; done

lists admin-user "$all"
expect admin-user SYNC platform-bootstrap 200
expect admin-user SYNC platform-smoke-uat 200

lists dev-user "$(only '-dev$')"
expect dev-user GET platform-smoke-dev 200
expect dev-user SYNC platform-smoke-dev 200
expect dev-user GET platform-smoke-uat 403
expect dev-user SYNC platform-smoke-uat 403
expect dev-user GET platform-bootstrap 403

lists uat-user "$(only '-uat$')"
expect uat-user SYNC platform-smoke-uat 200
expect uat-user GET platform-smoke-dev 403
expect uat-user SYNC platform-smoke-dev 403

lists auditor-user "$all"
expect auditor-user GET platform-smoke-dev 200
expect auditor-user SYNC platform-smoke-dev 403
expect auditor-user SYNC platform-bootstrap 403

lists nogroup-user ""
expect nogroup-user GET platform-smoke-dev 403
expect nogroup-user SYNC platform-smoke-dev 403

# 3
for a in $all; do
  case "$a" in platform-*-dev|platform-*-uat|platform-*-prod) ;; *) continue ;; esac
  want="platform-${a##*-}"
  got="$(pkubectl -n "$ARGOCD_NAMESPACE" get application "$a" -o jsonpath='{.spec.project}')"
  [ "$got" = "$want" ] && ok "$a is in project $got" || bad "$a is in project '$got', want $want"
done
got="$(pkubectl -n "$ARGOCD_NAMESPACE" get application platform-bootstrap -o jsonpath='{.spec.project}')"
[ "$got" = platform-bootstrap ] && ok "platform-bootstrap is in project $got" || bad "platform-bootstrap is in project '$got', want platform-bootstrap (ADR-0027)"
repo="$(pkubectl -n "$ARGOCD_NAMESPACE" get appproject platform-dev -o jsonpath='{.spec.sourceRepos[0]}')"
probe="probe-project-boundary"
P="{\"metadata\":{\"name\":\"$probe\"},\"spec\":{\"project\":\"platform-dev\",\"source\":{\"repoURL\":\"$repo\",\"path\":\"charts/standard-workload\",\"targetRevision\":\"main\"},\"destination\":{\"name\":\"spoke-uat\",\"namespace\":\"uat\"}}}"
code="$(sso_api "$work/tok.admin-user" POST /api/v1/applications "$P")"
if pkubectl -n "$ARGOCD_NAMESPACE" get application "$probe" >/dev/null 2>&1; then
  pkubectl -n "$ARGOCD_NAMESPACE" patch application "$probe" --type json -p '[{"op":"remove","path":"/metadata/finalizers"}]' >/dev/null 2>&1 || true
  pkubectl -n "$ARGOCD_NAMESPACE" delete application "$probe" --wait=false >/dev/null 2>&1 || true
  bad "an Application in platform-dev aimed at spoke-uat was CREATED ($code) - removed again; the project does not hold the boundary"
elif grep -q "do not match any of the allowed destinations in project" "$work/body"; then
  ok "platform-dev refuses a destination in uat ($code: $(head -c 140 "$work/body"))"
else
  bad "the probe was refused, but not for its destination ($code: $(head -c 160 "$work/body"))"
fi
# ADR-0027: the root's project reaches only the hub's argocd namespace.
probe="probe-bootstrap-boundary"
P="{\"metadata\":{\"name\":\"$probe\"},\"spec\":{\"project\":\"platform-bootstrap\",\"source\":{\"repoURL\":\"$repo\",\"path\":\"charts/standard-workload\",\"targetRevision\":\"main\"},\"destination\":{\"name\":\"spoke-dev\",\"namespace\":\"dev\"}}}"
code="$(sso_api "$work/tok.admin-user" POST /api/v1/applications "$P")"
if pkubectl -n "$ARGOCD_NAMESPACE" get application "$probe" >/dev/null 2>&1; then
  pkubectl -n "$ARGOCD_NAMESPACE" patch application "$probe" --type json -p '[{"op":"remove","path":"/metadata/finalizers"}]' >/dev/null 2>&1 || true
  pkubectl -n "$ARGOCD_NAMESPACE" delete application "$probe" --wait=false >/dev/null 2>&1 || true
  bad "an Application in platform-bootstrap aimed at spoke-dev was CREATED ($code) - removed again; the project does not hold the boundary"
elif grep -q "do not match any of the allowed destinations in project" "$work/body"; then
  ok "platform-bootstrap refuses a spoke destination ($code: $(head -c 140 "$work/body"))"
else
  bad "the bootstrap probe was refused, but not for its destination ($code: $(head -c 160 "$work/body"))"
fi
# ADR-0027: `default` allows nothing - locked, and an admin's Application
# in it is refused at create.
if sh lab/argocd/default-project.sh status >/dev/null 2>&1; then ok "AppProject default is locked"; else bad "AppProject default is OPEN ($(sh lab/argocd/default-project.sh status 2>&1 | tail -1))"; fi
probe="probe-default-project"
P="{\"metadata\":{\"name\":\"$probe\"},\"spec\":{\"project\":\"default\",\"source\":{\"repoURL\":\"$repo\",\"path\":\"charts/standard-workload\",\"targetRevision\":\"main\"},\"destination\":{\"server\":\"https://kubernetes.default.svc\",\"namespace\":\"argocd\"}}}"
code="$(sso_api "$work/tok.admin-user" POST /api/v1/applications "$P")"
if pkubectl -n "$ARGOCD_NAMESPACE" get application "$probe" >/dev/null 2>&1; then
  pkubectl -n "$ARGOCD_NAMESPACE" patch application "$probe" --type json -p '[{"op":"remove","path":"/metadata/finalizers"}]' >/dev/null 2>&1 || true
  pkubectl -n "$ARGOCD_NAMESPACE" delete application "$probe" --wait=false >/dev/null 2>&1 || true
  bad "an Application in default was CREATED ($code) - removed again; default is not locked"
elif grep -q "InvalidSpecError" "$work/body"; then
  ok "default refuses any Application ($code: $(head -c 140 "$work/body"))"
else
  bad "the default probe was refused, but not as an invalid spec ($code: $(head -c 160 "$work/body"))"
fi

# 4
printf 'eyJhbGciOiJub25lIn0.eyJzdWIiOiJ4In0.' > "$work/tok.forged"
code="$(sso_api "$work/tok.forged" GET /api/v1/applications)"
[ "$code" = 401 ] && ok "a forged token -> 401" || bad "a forged token -> $code (want 401)"
code="$(sso_admin_login)"
[ "$code" = 401 ] && ok "local admin login -> 401 (break-glass off)" || bad "local admin login -> $code (want 401 while break-glass is off)"

[ "$fail" -eq 0 ] || { echo "argocd-test-sso: FAILED" >&2; exit 1; }
echo "argocd-test-sso: OK"
exit 0
