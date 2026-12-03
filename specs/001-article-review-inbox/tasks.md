---
description: "Implementation tasks for the article review inbox"
---

# Tasks: Article Review Inbox

**Input**: [spec.md](./spec.md), [plan.md](./plan.md), [research.md](./research.md),
[data-model.md](./data-model.md), and [API contract](../api/article-inbox.openapi.yaml).

**Tests**: The proposed constitution and plan require focused behavior, contract, security,
and integration tests. Write each story's tests before its implementation.

**Gate**: The constitution is proposed. Obtain maintainer approval and record ratification
before starting implementation; no task authorizes assuming that approval.

## Format: `[ID] [P?] [Story] Description`

- `[P]` marks tasks that can run concurrently with other marked tasks in the same group.
- `[US1]`, `[US2]`, and `[US3]` map to the prioritized stories in `spec.md`.
- Paths are repository-relative. Field links point to the canonical data-model definition.

## Phase 1: Setup

**Purpose**: Establish approved governance and the two Python projects.

- [ ] T001 Obtain maintainer approval of `.specify/memory/constitution.md` and record its ratification date before implementation
- [ ] T002 [P] Create the Python 3.12 FastAPI/Strands/Bedrock service project and pinned runtime/test dependencies in `apps/article-review-service/pyproject.toml`
- [ ] T003 [P] Create the Python 3.12 FastMCP/content-extraction service project and pinned runtime/test dependencies in `apps/article-content-mcp/pyproject.toml`
- [ ] T004 [P] Define article-review behavior and deterministic evaluation cases for relevance, limits, injection, and failures in `specs/agents/article-review.md` and `specs/agents/evals.yaml`
- [ ] T005 [P] Configure out-of-band Bedrock credentials guidance and ensure `.env.local` is ignored in `.gitignore`

## Phase 2: Foundational (Blocking)

**Purpose**: Shared contracts, persistence, browser security, and diagnostics.

- [ ] T006 Add OpenAPI conformance, article-state invariant, and schema-drift checks for `specs/api/article-inbox.openapi.yaml` in `apps/article-review-service/tests/test_contract.py`
- [ ] T007 [P] Add tests for local-only host/origin and CSRF enforcement in `apps/article-review-service/tests/test_browser_security.py`
- [ ] T008 [P] Add tests for redaction of article text, interests, and full URLs from application logs and exported traces in `apps/article-review-service/tests/test_telemetry.py` and `apps/article-content-mcp/tests/test_telemetry.py`
- [ ] T009 Implement SQLite schema and repository in `apps/article-review-service/src/article_review_service/store.py` for [Reader interests.interests](./data-model.md#reader-interests), [Inbox item.ID](./data-model.md#inbox-item), [Inbox item.created timestamp](./data-model.md#inbox-item), [Inbox item.updated timestamp](./data-model.md#inbox-item), [Inbox item.review_status](./data-model.md#inbox-item), [Inbox item.processing_status](./data-model.md#inbox-item), and nullable [Inbox item.final URL identity](./data-model.md#inbox-item); enforce a single replica/worker and persistent local storage
- [ ] T010 Implement request/response models in `apps/article-review-service/src/article_review_service/models.py` against `specs/api/article-inbox.openapi.yaml` and the [Inbox item.title](./data-model.md#inbox-item), [Inbox item.author](./data-model.md#inbox-item), [Inbox item.publication date](./data-model.md#inbox-item), [Article review.summary](./data-model.md#article-review-and-tags), [Article review.model-suggested integer relevance score](./data-model.md#article-review-and-tags), [Article review.reader score override](./data-model.md#article-review-and-tags), and [Article review.tags](./data-model.md#article-review-and-tags) constraints
- [ ] T011 [P] Implement local-only host/origin validation and CSRF protection for mutations in `apps/article-review-service/src/article_review_service/security.py`
- [ ] T012 [P] Implement allowlisted logs and traces without prompt, tool result, article text, interests, or full URLs in `apps/article-review-service/src/article_review_service/telemetry.py` and `apps/article-content-mcp/src/article_content_mcp/telemetry.py`
- [ ] T013 Create the FastAPI application and error mapping in `apps/article-review-service/src/article_review_service/main.py`, using the canonical contract in `specs/api/article-inbox.openapi.yaml`

**Checkpoint**: Constitution approved; contracts, storage, request protection, and sanitized
diagnostics are ready for story implementations.

## Phase 3: User Story 1 — Submit an Article for Review (P1) 🎯 MVP

**Goal**: Configure interests, submit a public article, and view its completed or pending review.

**Independent Test**: Save an interest, submit a controlled public article, and see a source
link, metadata, one-to-three-sentence summary, tags, score, and rationale; verify unavailable
metadata and truncation without using real cloud calls.

### Tests for User Story 1

- [ ] T014 [P] [US1] Test `GET/PUT /interests`, submission, polling, missing interests, interest changes before and after an attempt starts, cleared interests while queued, and ten controlled successful reviews against `specs/api/article-inbox.openapi.yaml` in `apps/article-review-service/tests/test_submission.py`
- [ ] T015 [P] [US1] Test public-IP connection pinning, HTTPS hostname verification, DNS rebinding, IPv6, redirect validation, proxy bypass, and fetch limits in `apps/article-content-mcp/tests/test_fetch.py`
- [ ] T016 [P] [US1] Test the Bedrock/Strands agent with mocked MCP and model fixtures for structured output, relevance scale, truncation, prompt injection, timeout, and failure in `apps/article-review-service/tests/test_agent.py`
- [ ] T017 [P] [US1] Test interest and inbox UI submission, loading states, and keyboard/screen-reader labels in `apps/article-review-service/tests/test_submit_ui.py`

### Implementation for User Story 1

- [ ] T018 [P] [US1] Implement IP-validated DNS resolution, pinned HTTP(S) connections, certificate/Host checks, bounded redirects/time/decoded bytes, and proxy exclusion in `apps/article-content-mcp/src/article_content_mcp/fetch.py`
- [ ] T019 [P] [US1] Implement article extraction, optional metadata, and the 20,000-character truncation indicator in `apps/article-content-mcp/src/article_content_mcp/extract.py`
- [ ] T020 [US1] Expose the bounded `fetch_article` Streamable HTTP tool with in-cluster host/origin protection and no Kubernetes access in `apps/article-content-mcp/src/article_content_mcp/server.py`
- [ ] T021 [US1] Implement a fresh per-attempt Strands agent using Bedrock, MCP, `specs/agents/article-review.md`, structured validation, iteration limits, and the cloud timeout in `apps/article-review-service/src/article_review_service/agent.py`
- [ ] T022 [US1] Implement interests, submission, and `GET /articles/{articleId}` polling routes in `apps/article-review-service/src/article_review_service/routes.py`, respecting [Reader interests.interests](./data-model.md#reader-interests), [Inbox item.original submitted URL](./data-model.md#inbox-item), and [Inbox item.processing_status](./data-model.md#inbox-item)
- [ ] T023 [US1] Implement one review worker, an in-memory interest snapshot when each attempt begins, clear failure if queued interests were removed, and safe completed/failed transitions in `apps/article-review-service/src/article_review_service/worker.py`, respecting [Reader interests.interests](./data-model.md#reader-interests), [Article review.summary](./data-model.md#article-review-and-tags), [Article review.model-suggested integer relevance score](./data-model.md#article-review-and-tags), [Article review.truncation flag](./data-model.md#article-review-and-tags), and [Inbox item.processing_status](./data-model.md#inbox-item)
- [ ] T024 [US1] Implement keyboard-accessible interest editing, submission, pending state, and review display in `apps/article-review-service/src/article_review_service/templates/inbox.html`

**Checkpoint**: User Story 1 is independently demonstrable with deterministic fixtures.

## Phase 4: User Story 2 — Review and Organize Articles (P2)

**Goal**: Search/filter, edit tags and scores, change status, and delete items and interests.

**Independent Test**: Seed a completed item, search for it, edit tags/score/status, restart,
and confirm persisted changes and confirmed deletion; exercise keyboard and labels.

### Tests for User Story 2

- [ ] T025 [P] [US2] Test list/search/filter, tag normalization, status changes, score overrides, deletion, and restart persistence in `apps/article-review-service/tests/test_review.py`
- [ ] T026 [P] [US2] Test confirmation, keyboard operation, screen-reader labels, and interest removal in `apps/article-review-service/tests/test_review_ui.py`

### Implementation for User Story 2

- [ ] T027 [US2] Implement search, filters, normalized editable tags, and separate score overrides in `apps/article-review-service/src/article_review_service/store.py`, citing [Inbox item.review_status](./data-model.md#inbox-item), [Article review.tags](./data-model.md#article-review-and-tags), and [Article review.reader score override](./data-model.md#article-review-and-tags)
- [ ] T028 [US2] Implement `GET /articles`, `PATCH /articles/{articleId}`, and `DELETE /articles/{articleId}` in `apps/article-review-service/src/article_review_service/routes.py` against `specs/api/article-inbox.openapi.yaml`
- [ ] T029 [US2] Add searchable inbox, status/tag/score controls, interest removal, and deletion confirmation in `apps/article-review-service/src/article_review_service/templates/inbox.html`

**Checkpoint**: User Story 2 works against seeded review data without a live provider.

## Phase 5: User Story 3 — Resolve Duplicates and Failures (P3)

**Goal**: Explain duplicates and failures and support safe, manual recovery.

**Independent Test**: Use controlled redirect, failure, and interrupted-processing fixtures;
resubmit, retry, and restart to verify one item, clear outcomes, and no fabricated result.

### Tests for User Story 3

- [ ] T030 [P] [US3] Test simultaneous duplicate submissions, fragment variants, query distinctions, redirect aliases, and delete-while-processing in `apps/article-review-service/tests/test_duplicates.py`
- [ ] T031 [P] [US3] Test invalid/private URLs, fetch/analysis limits, interrupted restart, redacted failure categories, and manual retry in `apps/article-review-service/tests/test_failures.py`

### Implementation for User Story 3

- [ ] T032 [US3] Implement atomic submitted/final URL identity claims, winner aliases, and delete-safe attempt tokens in `apps/article-review-service/src/article_review_service/store.py`, citing [Inbox item.normalized submitted-URL identity](./data-model.md#inbox-item), [Inbox item.final URL identity](./data-model.md#inbox-item), and [Inbox item.processing_status](./data-model.md#inbox-item)
- [ ] T033 [US3] Implement safe failure categories, timeout handling, manual retries, interrupted-on-start recovery, and duplicate-alias resolution in the detail route in `apps/article-review-service/src/article_review_service/worker.py` and `apps/article-review-service/src/article_review_service/routes.py`, citing [Inbox item.processing_status](./data-model.md#inbox-item) and [Inbox item.failure category](./data-model.md#inbox-item)
- [ ] T034 [US3] Add duplicate links, failed-state reasons, retry controls, and safe pending-to-winner navigation in `apps/article-review-service/src/article_review_service/templates/inbox.html`

**Checkpoint**: All three stories meet their independent tests and the specified safety rules.

## Phase 6: Polish & Cross-Cutting Concerns

**Purpose**: Package, deploy through reviewed GitOps, and verify measurable outcomes.

- [ ] T035 [P] Create non-root, pinned-image container build files in `apps/article-review-service/Dockerfile` and `apps/article-content-mcp/Dockerfile`
- [ ] T036 [P] Define pinned Score workloads, resources, single-replica/recreate strategy, persistent storage, no Kubernetes API token, and ClusterIP-only access in `apps/article-review-service/score.yaml` and `apps/article-content-mcp/score.yaml`
- [ ] T037 Generate workload manifests into `gitops/apps/` from both Score workloads; add the required Argo CD application under `gitops/root/` and submit them for human-reviewed Gitea/Argo CD reconciliation
- [ ] T038 Add CI checks for specs, OpenAPI/model drift, deterministic regeneration and drift of Score workload manifests, both service test suites, and deterministic agent/security evaluations in `.github/workflows/article-inbox.yml`
- [ ] T039 Update and execute `specs/001-article-review-inbox/quickstart.md`, including localhost-only deployment, persistence, redacted traces, and a recorded 8-of-10 reader evaluation; report unavailable Bedrock or cluster prerequisites explicitly

## Dependencies & Execution Order

### Phase Dependencies

- Phase 1 follows explicit constitution approval; T002–T005 can proceed independently after T001.
- Phase 2 follows project setup and blocks all user-story implementation.
- US1 follows the foundation. US2 and US3 depend on US1's submission/review lifecycle and
  contract, although their tests can be designed against seeded or mocked data.
- Phase 6 follows all three stories; T035 and T036 are independent, and T037 requires both.
- T038 and T039 require implemented suites; T039 additionally requires deployment and Bedrock.

### User Story Dependencies

- **US1 (P1)**: Foundation only. Produces a demonstrable review using fixtures.
- **US2 (P2)**: Uses US1's stored review and UI; independently testable with seeded reviews.
- **US3 (P3)**: Uses US1's submission/worker flow; independently testable with failure fixtures.

### Parallel Opportunities

- Setup: T002, T003, T004, and T005 touch independent files after T001.
- Foundation: T007/T008 tests and T011/T012 implementations use separate files; run each
  implementation only after its corresponding tests exist.
- US1: T014–T017 tests can run in parallel; T018/T019 touch separate fetch and extraction files.
- US2: T025/T026 tests can run in parallel.
- US3: T030/T031 tests can run in parallel.
- Avoid concurrent changes to shared `store.py`, `routes.py`, `worker.py`, or `inbox.html`
  across story phases.

## Parallel Examples

### User Story 1

Write T015's fetch security tests and T016's agent tests independently; after their fixtures
exist, implement T018's transport and T019's extraction in separate files.

### User Story 2

Write T025's API/storage tests and T026's browser-accessibility tests independently, then
integrate the storage, routes, and shared UI sequentially.

### User Story 3

Write T030's duplicate-race tests and T031's failure/restart tests independently, then
integrate the shared store, worker, routes, and UI sequentially.

## Implementation Strategy

1. Ratify the constitution; complete setup and shared security/persistence foundations.
2. Deliver US1 with deterministic tests and validate it independently as the MVP.
3. Add US2, then US3; retain each story's independent fixture-based checks.
4. Package and deploy by reviewed GitOps; run the quickstart and the live 8-of-10 evaluation.
   RSS is intentionally deferred to another feature.
