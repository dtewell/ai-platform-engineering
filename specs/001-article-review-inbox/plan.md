# Implementation Plan: Article Review Inbox

**Branch**: `main` (active Spec Kit feature: `001-article-review-inbox`) | **Date**: 2026-12-03 | **Spec**: [spec.md](./spec.md)

**Input**: Feature specification from `specs/001-article-review-inbox/spec.md`

## Summary

Build a single-user, local-only article inbox: save interests, submit and review public
articles, search and edit results, and handle duplicates, failures, retries, and deletion.
A FastAPI service coordinates a Strands agent using Amazon Bedrock and a separate FastMCP
article-fetching service. Persist review data, not full source text, in SQLite. RSS remains
out of scope.

## Technical Context

**Language/Version**: Python 3.12; browser UI using server-rendered HTML with minimal JavaScript.

**Primary Dependencies**: FastAPI, Pydantic, Strands Agents, Amazon Bedrock, FastMCP over
Streamable HTTP, an article extractor, OpenTelemetry, and a DNS-pinning-capable HTTP transport.
Select and pin compatible versions during implementation.

**Storage**: SQLite on a persistent volume, single application replica and a single review
worker. Keep source text only in memory during an attempt.

**Testing**: pytest with deterministic article, DNS, HTTP, MCP, and model fixtures;
OpenAPI contract validation; browser accessibility and live acceptance checks.

**Target Platform**: OrbStack Kubernetes on the user's Mac, with a localhost-only
port-forward for the UI and ClusterIP services for internal traffic. Do not publish the
inbox through Gateway, Ingress, NodePort, or LoadBalancer. Defend state-changing requests
against cross-site browser requests, including DNS rebinding, using strict host/origin checks
and CSRF protection.

**Project Type**: Local web application and internal article-content tool service.

**Performance Goals**: Fetch within 15 seconds, including redirects; cloud analysis within
60 seconds. No general response-time or throughput SLA is specified.

**Constraints**: Public-IP-bound connections; 2 MiB decoded fetch limit, 5 redirects and
20,000 Unicode characters for model input; no article bodies in persistent storage or
diagnostic records; no Kubernetes API access; ~2.5 GB platform memory target.

**Scale/Scope**: One local reader, one article per submission, no RSS; a small personal
inbox, with no numerical capacity commitment.

## Constitution Check

**Pre-research: provisional pass.** The constitution is proposed, not ratified; maintainer
approval is a governance gate before implementation. This design applies its rules:

- The feature specification precedes design; the canonical OpenAPI contract is in
  `specs/api/`, with agent behavior and evaluations planned under `specs/agents/`.
- Contract, deterministic agent, SSRF, persistence, accessibility, and failure tests
  are required; live human review checks the separate 8/10 target.
- The fetcher pins validated public addresses at connection time, revalidates redirects,
  limits input, and treats content as untrusted. No source body is persisted.
- Application services do not read Kubernetes Secrets through the API or write cluster
  resources. Git-reviewed deployment manifests are reconciled by Argo CD; credentials
  are supplied out of band.
- Trace metadata is allowlisted to avoid article text, interests, and full URLs; workload
  limits and local access are required.

**Post-design: provisional pass**, subject to maintainer ratification and implementation
validation of each gate. No requested exception is identified.

## Project Structure

### Documentation (this feature)

```text
specs/001-article-review-inbox/
├── spec.md
├── plan.md
├── research.md
├── data-model.md
├── contracts/
│   └── README.md
├── quickstart.md
└── tasks.md                 # generated later
specs/api/article-inbox.openapi.yaml
specs/agents/                # behavior contract and evaluation fixtures during implementation
```

### Source Code (repository root)

```text
apps/article-review-service/  # API, UI, agent orchestration, SQLite, tests, Score workload
apps/article-content-mcp/     # safe retrieval and extraction, tests, Score workload
gitops/apps/                  # generated and Git-reviewed workload manifests
```

**Structure Decision**: Use the target directories in `PROJECT_PLAN.md`; the existing empty
`apps/orchestrator-agent` and `apps/mcp-platform-server` are placeholders, not implementations.
The inbox service owns state and exposes the public contract; the MCP service exposes only
article retrieval and has no cluster credentials.

## Complexity Tracking

No constitution exception is proposed. Separate MCP and inbox services are retained because
the project explicitly aims to exercise the MCP boundary; a single process would be simpler
but would not exercise that goal.
