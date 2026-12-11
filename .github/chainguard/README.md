# Proposed Octo STS consumer identities

These org-level policies propose secretless access for approved DigitalInnovation
Actions workflows. They require identity/security-owner review before merge.
Merging into the policy repository may activate issuance immediately if the
service already reads this location. Do not merge merely to test the policy.

**Current validation blocker (observed 2026-12-11):** the deployed M&S `Trust
Policy Validation` check rejects `repository_ids` and `caller_repository` as
unknown fields. The upstream Octo STS schema is newer than the deployed validator.
This PR intentionally retains the requested least-privilege policies; do not
remove target scoping or fall back to caller-selected cross-repository access to
make the check pass. Resolve the STS version/capability gap with its service owner
before merging or activating either identity.

## Separate permissions and targets

| Identity | Caller | Target | Permissions |
| --- | --- | --- | --- |
| `gh-aw-caller-write` | Default-branch Finisher/Sous Chef output or conclusion jobs with the matching environment claim | Only the signed caller repository ID | Contents, issues and pull requests write |
| `apm-marketplace-read` | Manually dispatched default-branch `marketplace-refresh.yml` | Only `DigitalInnovation/apm-marketplace` (ID `1226358167`) | Contents read |

Both exchanges use **organisation scope `DigitalInnovation`**, not a repo scope.
Consumers use the M&S STS domain `api.sts-dev.identity.marksandspencer.app`, declare
`id-token: write`, and select the relevant identity through a pinned Octo STS action.
No App private key or long-lived token is placed in consumer repository/org secrets.
The service must already possess and protect its own App credentials.

Write and marketplace tokens must remain separate: GitHub installation tokens
apply one permission map across their selected repositories. A combined write
credential must never reach the marketplace install or an agent executing code.
Mask job-local tokens; never store them in artifacts or caches; revoke after use.

## Authorization limits

These policies admit all ordinary named repositories owned by immutable
DigitalInnovation owner ID `2510002`; dot-prefixed policy repositories are excluded.
This is org-wide delegated trust in the maintainers of each caller's default
branch, **not approval of arbitrary untrusted PR code**. Main branch and environment
protections must be reviewed. Merely checking an environment claim does not prove
reviewers or deployment protection rules exist; GitHub may create environments
without protections. Filename matching likewise does not pin workflow content.

The proposed write identity is deliberately restricted to the two output workflows,
three events and output/conclusion environments; it does not admit agent jobs,
feature-branch refs, pull-request events or `pull_request_target`. Finisher's
contents-write grant is also available to matching Sous Chef jobs: this is a
single union permission profile, not per-operation isolation. If finer isolation
is required, split the write identity into operation-specific policies before
merge. No Actions, workflows, administration, secrets or organisation writes are
granted. Consumer workflows must respect existing provenance and fork gates.

The marketplace identity currently authorizes this one source repository only.
It can be used by matching approved callers across DigitalInnovation, but not
other organisations. Additional source repositories or caller organisations
require separately reviewed policy changes.

## Merge prerequisites and verification

The schema is pinned to upstream Octo STS revision
`230a1d356f2c5a95364b84cd9119095de2a82b52`; it is **not evidence of the deployed
M&S service version**. Confirm with the service owner:

1. The service reads org-level policies from this `.github` repository (upstream
   `ORG_POLICY_REPO` default), under `.github/chainguard`. `.github-private` is not
   implicitly consulted by upstream. Do not change service settings in this PR.
2. The deployed service supports `caller_repository`, `repository_ids`, required
   claim matching and the issuer used by this GitHub Enterprise organisation.
3. The backing App can read the policy repository and marketplace, and access
   eligible caller repositories. App installation permissions bound what STS can
   issue; YAML cannot grant an App access to an uninstalled repository.
4. Main branch and policy paths have required review/protection; caller job
   environments are protected appropriately. Required identity/security review is
   an operational prerequisite, not an invented CODEOWNERS team in this PR.
5. The upstream authorisation/security fixes appropriate for this deployment are
   present. Review service version and security advisories before rollout.

After approval, pilot on a controlled caller with matching workflow/ref/event
claims. Confirm caller-write token sees only that caller and cannot read the
marketplace; marketplace-read token reads the exact released commit, cannot read
another private repository and cannot write. Wrong owner, workflow, ref, event,
missing environment (write policy) and attempts to include dot-repositories must
fail. Test revocation. Never print tokens or use live writes as a casual probe.

This PR supplies policy proposals only. It adds no consumer workflow, modifies no
App installation, and proves neither live issuance nor skill installation or
runtime delivery. Coordinate with IDP-722/IDP-723 and skill-delivery IDP-738.
