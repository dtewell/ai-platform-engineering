# Validation Quickstart

This is a future validation guide; the application and its commands do not exist yet.
Implement the commands as part of the feature rather than treating this guide as evidence
that the feature already works.

## Prerequisites

- In a fresh checkout, select this feature for Spec Kit commands with
  `export SPECIFY_FEATURE_DIRECTORY=specs/001-article-review-inbox`. The ignored
  `.specify/feature.json` is local checkout state and is not shared through Git.
- OrbStack Kubernetes enabled with `orbstack` context; `mise install` supplies Python, uv,
  kubectl, Helm, and score-k8s as configured in `mise.toml`.
- A configured Amazon Bedrock account, region, model access, and out-of-band credentials.
  Do not commit credentials; the provider's data policies apply to transmitted text.
- Gitea and Argo CD bootstrapped; see `PROJECT_PLAN.md`. Deploy generated Score manifests
  through the Git-reviewed Gitea/Argo CD path, with a persistent volume for the inbox.

## Local Git checks

Run `mise install` and `mise exec -- pre-commit install` once per checkout. The installed
hook scans staged changes for secrets, merge-conflict markers, and oversized new files.
Ensure `mise` is on the PATH of the Git client, including GUI clients. To run the checks
manually, use `mise exec -- pre-commit run --all-files`; the secret scanner still checks
only staged changes. Hooks can be bypassed and cannot guarantee detection of every secret.

## Automated validation

After implementation creates the service projects and their test dependencies, run:

```sh
uv run --project apps/article-review-service pytest apps/article-review-service/tests
uv run --project apps/article-content-mcp pytest apps/article-content-mcp/tests
```

These planned test suites must include OpenAPI contract validation and deterministic fixtures
for SSRF address pinning and redirects,
input limits, prompt injection, timeout, duplicate races, deletion, restart recovery,
diagnostic redaction, and keyboard/screen-reader labels. Verify generated contracts and
Score workload manifests are not stale. These commands are not runnable until the service
projects are implemented.

## Local end-to-end checks

1. Confirm Argo CD reports the application healthy and synced:

   ```sh
   kubectl --context orbstack -n argocd get applications
   kubectl --context orbstack -n apps get pods,services
   ```

   Once the planned `article-review` service on port `8080` is implemented and deployed,
   forward it to localhost and open `http://127.0.0.1:8080`:

   ```sh
   kubectl --context orbstack -n apps port-forward --address 127.0.0.1 service/article-review 8080:8080
   ```

   This binds the forward to the local computer only; do not expose an ingress or gateway route.
2. Save an interest, submit a public article, and confirm the review, score, rationale,
   tags, and source link appear. Review a truncated source and confirm its indicator.
3. Search, edit tags and score, and change status. Restart the pod and verify edits and
   interests persist; verify an interrupted review is failed with a manual retry.
4. Submit a duplicate and a fragment variant, test a failed fetch and retry, and delete an
   article. Verify no duplicate or deleted item reappears.
5. Test non-public URLs and redirect targets; verify denial without network access to them.
   Verify access from another computer is refused and logs/traces contain no source text,
   interests, or full URLs.
6. Review 10 accessible real articles and record whether at least 8 are accurate and
   useful; report unavailable sites and provider failures separately. Verify traces appear
   in Jaeger without sensitive fields.
