# shellcheck shell=sh

# ADR-0027: Argo CD's `default` AppProject, locked down. Standalone (no
# other library needed), so the offline check (lab/argocd/rbac-check.sh)
# and the live lock/status (lab/argocd/default-project.sh) share it.
# argocd_default_spec_locked <spec.json> succeeds only for a spec that
# allows nothing: no source repo, source namespace, destination, cluster
# kind or namespaced kind (no whitelist, blacklist exactly */*), no role;
# otherwise it prints why and fails.
ARGOCD_DEFAULT_PROJECT_FILE="lab/argocd/default-project.yaml"
argocd_default_spec_locked() {
  python3 -I - "$1" <<'PY'
import json, sys
s = json.load(open(sys.argv[1])) or {}
why = []
for f in ("sourceRepos", "sourceNamespaces", "destinations", "clusterResourceWhitelist", "namespaceResourceWhitelist", "roles"):
    if s.get(f): why.append(f"{f}={s[f]}")
if s.get("namespaceResourceBlacklist") != [{"group": "*", "kind": "*"}]:
    why.append(f"namespaceResourceBlacklist={s.get('namespaceResourceBlacklist')} (want exactly */*)")
if why:
    print("; ".join(why)); sys.exit(1)
PY
}
