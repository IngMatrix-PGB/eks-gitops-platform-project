# ADR-0027: The root Application's own AppProject

**Status:** Accepted
**Date:** 2026-11-30
**Amended:** 2026-11-30 - `default` locked down (see Decision)

## Context

After ADR-0026, every generated Application is in a project limited to
one environment. The root Application, `platform-bootstrap`, was still
in Argo CD's `default` AppProject. Measured on the lab hub on
2026-11-30:

- `default` allows every source repository, every destination
  (`server: *`, `namespace: *`) and every cluster-scoped kind;
- the root is its only user;
- the root renders exactly two kinds, AppProject and ApplicationSet,
  both in the hub's `argocd` namespace, from this repository.

So the one Application that creates every project could, through a
change to `gitops/bootstrap`, deploy any kind anywhere, and any
Application an admin creates in `default` has no limit at all.

## Decision

- **The root is in its own AppProject, `platform-bootstrap`**
  (`gitops/bootstrap-project.yaml`; `gitops/bootstrap-project-aws-eks.yaml`
  for the aws-eks root, which reads the HTTPS URL). It allows:
  - only this repository;
  - only the hub's own cluster, namespace `argocd`;
  - nothing cluster-scoped;
  - exactly AppProject and ApplicationSet;
  - no roles.
- **It is applied imperatively, before the root,** by
  `lab/gitops/bootstrap.sh` and `lab/gitops/switch-revision.sh`, and
  deleted after the root by `lab/gitops/uninstall.sh`. It is not
  rendered by `gitops/bootstrap`: a project managed by the Application
  inside it would be deleted by that Application's own cascade.
- **The allowed kinds come from the render.** `make gitops-render`
  fails when the project's kinds differ from what `gitops/bootstrap`
  renders for any profile, so a new kind in the chart needs a reviewed
  change to the project too.
- **`default` is locked down in a second change** (empty source,
  destination and kinds), once no Application uses it. The first change
  left it as it was, so a switch back to a revision whose root names
  `default` still worked.
- **Amended 2026-11-30: `default` allows nothing.** Measured on the lab
  hub before the change: no Application in `default`.
  `lab/argocd/default-project.yaml` replaces its whole spec:
  - no source repository or namespace;
  - no destination;
  - no cluster kind;
  - every namespaced kind blacklisted (an unset whitelist would allow
    them all);
  - no role.

  `make argocd-install` and `make argocd-upgrade` apply it, and
  `make argocd-lock-default` applies it alone. All three refuse while
  any Application is in `default`. Argo CD creates `default` only when
  it is missing and keeps a modified one.
  `make argocd-unlock-default CONFIRM=yes` restores Argo CD's open
  `default`, only for a rollback to a revision whose root still names
  it.

## Alternatives Considered

- **Leave the root in `default`.** Rejected: `default` stays
  unbounded, and so does the root.
- **Render `platform-bootstrap` from `gitops/bootstrap`.** Rejected:
  deleting the root cascades to its own project first or in any order;
  the root would lose its project in the middle of its own deletion.
- **Lock down `default` and keep the root in it, widened to what the
  root needs.** Rejected: Argo CD treats `default` as the fallback
  project, and the EKS Argo CD capability creates its own; a named
  project with a narrow scope is clearer and carries over to AWS.
- **One change for the project and the lock.** Rejected: a switch back
  to a revision whose root names `default` would leave the root with
  no permissions until the switch completes.

## Consequences

- The root's project must exist before the root is applied; the
  scripts guarantee the order, and `gitops-bootstrap` refuses a root
  that matches but whose project is missing.
- A switch back to a revision whose root names `default` leaves
  `platform-bootstrap` in place, unused, until the next uninstall.
- A switch back to a revision whose root names `default` (before this
  ADR) leaves the root in `InvalidSpecError` until `default` is
  unlocked: nothing is deleted, because Argo CD does not sync an invalid
  Application. Unlock, switch, and lock again after rolling forward.
- The aws-eks root gets the same project at its first deployment
  (ADR-0024, `EKS_SESSION_APPLY=1`); never applied to AWS yet.

## Security and Cost Implications

- Security: no Application can use `default`, so every Application is
  in a project with a bounded source, destination and kinds. The root
  can now create only AppProjects and ApplicationSets in `argocd`, from
  this repository. It can still
  create any AppProject there, so whoever changes `gitops/bootstrap` in
  Git can open a broad project; that is no worse than before, and the
  protection is review of the repository (ruleset, 5.3). Admins keep
  `role:admin` and can still create AppProjects.
- Cost: none; an AppProject is a Kubernetes object in the hub.

## Validation Method

- `make gitops-render` (`check_bootstrap_project`): for local-kind,
  local-multicluster and aws-eks, the project allows exactly the root's
  repository, in-cluster `argocd`, no cluster kind and exactly the kinds
  the render contains; each root file names it. A self-test proves that
  an extra kind, a wildcard destination and a root left on `default`
  are refused.
- `make gitops-test-lifecycle`: bootstrap creates the project before the
  root; the root is in it; uninstall removes it.
- `make argocd-test-sso` (live): the root is in `platform-bootstrap`;
  an admin's Application in `platform-bootstrap` aimed at a spoke is
  refused at create; `default` is locked, and an admin's Application in
  it is refused at create.
- `make check-argocd-rbac`: `lab/argocd/default-project.yaml` allows
  nothing; four mutation cases (`check-argocd-rbac-regression`) prove an
  open source, a destination, a missing namespaced blacklist and a
  cluster kind are refused.
