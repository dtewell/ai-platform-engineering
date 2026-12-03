# Project Plan: Local AI-Native Platform Engineering PoC (v2 — Lean 8 GB Edition)

## 1. Executive Summary & Objectives

**Goal:** Build a locally deployable, resource-efficient Proof of Concept (PoC) environment to develop hands-on skills across **AI-native application architecture**, **agentic workflows**, **spec-driven development**, **GitOps**, and **Internal Developer Platform (IDP)** engineering.

### Core Architectural Principles
1. **Strict Separation of Concerns:** Decouple developer workload intent (`score.yaml`), platform orchestration (Kratix), GitOps state reconciliation (Argo CD), and agent business logic (Strands Agents).
2. **Spec-First Enforcement:** Treat specifications (OpenAPI, JSON Schema, Score, and Markdown behavioral specs) as the source of truth, backed by automated codegen/contract tests to prevent drift during AI-assisted development.
3. **Agent-Accessible Platform:** Prioritize API and **Model Context Protocol (MCP)** interfaces over heavy web portals so both human developers and AI agents can interact with platform capabilities programmatically.
4. **GitOps-Only Mutation Boundary:** The article-review agent has no Kubernetes write access and cannot read Secrets. Any infrastructure or workload change goes through a Git pull request reconciled by Argo CD.
5. **Local Resource Efficiency (8 GB Workstation):** Keep the entire Kubernetes + platform stack under **~2.5 GB RAM** using OrbStack's built-in Kubernetes, lightweight single-replica components, and cloud LLM inference (0 MB local model RAM).

---

## 2. Target Architecture & Tech Stack

| Layer | Technology | Role & Justification |
| :--- | :--- | :--- |
| **Local Infrastructure** | **OrbStack Built-In Kubernetes** | Lightweight single-node Kubernetes (`orbstack` context, ~400 MB RAM) with shared local Docker image cache and native `*.k8s.orb.local` networking. |
| **Toolchain & Automation** | **`mise` (`mise.toml`)** | Declarative CLI version pinning (`kubectl`, `helm`, `python`, `uv`, `score-k8s`, `kyverno`), repo-scoped env vars, and local tasks. |
| **Local GitOps Server** | **Gitea (SQLite, in-cluster)** | Lightweight self-hosted Git server (~150 MB RAM) serving as the offline GitOps remote for Argo CD, `GitStateStore` for Kratix, and PR sandbox for agentic operations. |
| **Ingress & Routing** | **Kubernetes Gateway API + Envoy Gateway** *(or NGINX Gateway Fabric)* | Aligns natively with `score-k8s`'s default `route` provisioner (`HTTPRoute`) without legacy Ingress workarounds. |
| **Spec-Driven Layer** | **OpenAPI 3.1 + Score (`score.dev`) + `/specs`** | Markdown behavioral specs paired with machine-readable OpenAPI contracts, Pydantic codegen/contract tests, and `score.yaml` workload definitions. |
| **AI & Agent Runtime** | **AWS Strands Agents SDK (Python)** | Lightweight, code-first agent framework with native MCP support, built-in OpenTelemetry instrumentation, and strict iteration/timeout guardrails. |
| **Model Inference** | **Cloud API (Anthropic / Bedrock / Gemini)** | Zero local RAM footprint and high-reliability multi-step MCP tool calling (avoids 5 GB+ local model overhead on an 8 GB Mac). |
| **Tooling Interface** | **Model Context Protocol (MCP)** | Standardized tool layer using **Streamable HTTP** transport (`FastMCP`) for pod-to-pod communication, exposing safe article retrieval and extraction to the review agent. |
| **GitOps & Delivery** | **Trimmed Argo CD + `score-k8s`** | Automated reconciliation of `score-k8s` generated manifests and platform resources from in-cluster Gitea (Dex & Notifications disabled for low RAM). |
| **Observability** | **Jaeger v2 All-in-One** | Native OTLP (gRPC/HTTP) trace ingestion and distributed tracing UI (~120 MB RAM) to inspect Strands LLM calls, latency, and MCP tool spans. |
| **Platform Orchestration** | **Kratix + `cert-manager`** *(Phase 3)* | Co-located single-cluster Kratix installation (`cert-manager` required for webhooks) packaging infrastructure (Redis `AgentMemory`) as self-service **Promises**. |
| **Policy & Guardrails** | **Kyverno (Trimmed)** *(Phase 3)* | Single-replica admission control policies enforcing resource limits, non-root containers, pinned image tags, and standard labels on all workloads. |

---

## 3. Repository Topology

Organize the project as a monorepo with clear directory boundaries simulating separation between **Application Developers**, **Platform Engineers**, and **GitOps State**:

```text
ai-platform-engineering/
├── PROJECT_PLAN.md             # This architectural & phased learning plan
├── mise.toml                   # Pinned CLI toolchain, repo env vars, and local tasks (status/secrets/etc.)
├── .github/workflows/          # Stateless CI (spec lint, unit tests, score-k8s validate, kyverno dry-run, mocked evals)
├── specs/                      # Spec-Driven Development source of truth
│   ├── architecture/           # System ADRs and sequence diagrams
│   ├── agents/                 # Agent behavioral specs, prompt contracts, evals.yaml
│   └── api/                    # OpenAPI 3.1 & MCP tool JSON schemas
├── apps/
│   ├── article-review-service/ # FastAPI inbox/API, persistence, and Strands review orchestration
│   │   ├── src/
│   │   ├── tests/
│   │   ├── Dockerfile
│   │   ├── .score-k8s/         # Isolated Score state & patch templates
│   │   └── score.yaml          # Developer workload specification
│   └── article-content-mcp/    # FastMCP article retrieval/extraction tools (Streamable HTTP)
│       ├── src/
│       ├── tests/
│       ├── Dockerfile
│       ├── .score-k8s/         # Isolated Score state & patch templates
│       └── score.yaml
├── platform/
│   ├── bootstrap/              # Argo CD root app, Gitea bootstrap, out-of-band secret bootstrap
│   ├── infrastructure/         # Core add-ons (Gitea, Gateway API, Jaeger v2, cert-manager, Kyverno)
│   ├── score-provisioners/     # Custom score-k8s provisioners (Kratix AgentMemory) & security patch templates
│   └── kratix/                 # Single-cluster Kratix config, GitStateStore, Destination, & Promises (Phase 3)
│       └── promises/
│           └── agent-memory/   # Example Promise + pipeline container: provisions Redis for agent state
└── gitops/                     # Argo CD watched directories (synced via in-cluster Gitea)
    ├── apps/                   # Rendered Kubernetes manifests output by score-k8s
    └── platform/
        ├── infrastructure/     # Core platform add-on manifests
        ├── promises/           # Kratix Promise definitions & resource requests
        └── kratix-output/      # Dedicated path where Kratix GitStateStore writes Work manifests (avoids sync loops)
```

---

## 4. Phased Implementation Roadmap

### Phase 1: Local Kubernetes, In-Cluster Git & GitOps Foundation
**Objective:** Enable OrbStack Kubernetes, deploy an in-cluster Gitea GitOps remote, configure trimmed Argo CD (App-of-Apps), Gateway API routing, and Jaeger v2 tracing.

* **Tasks:**
  1. **Enable OrbStack Kubernetes & `mise` Workflow:** Turn on OrbStack's built-in Kubernetes (`orbstack` context), verify local image loading (`docker build` → cluster pod with pinned tags), and build `mise.toml` tasks (`mise run status`, `mise run secrets`) for out-of-band secret management.
  2. **In-Cluster Git Server (Gitea + SQLite):** Deploy lightweight single-replica Gitea (SQLite backend, no external Postgres/Redis) into the `gitea` namespace and configure it as a local Git remote (`git remote add gitea ...`).
  3. **Trimmed Argo CD App-of-Apps:** Install Argo CD in the `argocd` namespace with Dex and Notifications disabled to minimize RAM, pointing its root `Application` at Gitea (`gitops/`), with a Gitea webhook (or 30s reconciliation timeout) for fast feedback.
  4. **Gateway API & Jaeger v2:** Deploy Gateway API CRDs + a lightweight Gateway controller (Envoy Gateway or NGINX Gateway Fabric) and **Jaeger v2 all-in-one** (`observability` namespace, OTLP enabled on `4317`/`4318`) via Argo CD.
* **Milestone / Exit Criteria:**
  * `kubectl get nodes --context orbstack` shows a healthy node under ~500 MB baseline RAM.
  * Pushing a commit to the local `gitea` remote triggers an automatic Argo CD sync within seconds.
  * Jaeger v2 UI is accessible locally and ready to ingest OTLP traces.

---

### Phase 2: Article Review Inbox & Score Workload Pipeline
**Objective:** Build a personal inbox that accepts article URLs, suggests useful classifications and summaries, and lets a human decide what to read or keep. Use Spec-Driven Development, AWS Strands Agents, Streamable HTTP MCP, and `score.dev`.

**Spec-Driven Development workflow:** Agree on requirements and acceptance cases first; define the OpenAPI and agent behavior contracts before implementation; generate or validate models and tests from those contracts; then implement a small vertical slice against them. Any behavior change updates its spec and acceptance tests in the same change before the implementation is revised.

* **Tasks:**
  1. **Author & Enforce Specifications (`/specs`):**
     * Define acceptance criteria and an OpenAPI 3.1 contract (`specs/api/`) for submitting article URLs, listing/filtering the inbox, viewing an article, and updating its review status or suggested labels.
     * Define an article record with canonical URL, source metadata, summary, suggested tags, relevance score and rationale, review status, and timestamps. Do not retain full article bodies.
     * Define a behavioral spec (`specs/agents/`) for classification, uncertainty handling, allowed tools, iteration/time limits, and defenses against instructions embedded in article content.
     * Add deterministic evaluation cases for relevant and irrelevant articles, duplicate URLs, extraction failures, and prompt-injection text in page content.
     * Generate or validate Pydantic models and API contract tests from the OpenAPI document; make spec and generated-artifact drift a CI failure.
  2. **Build Article Content MCP Server (`apps/article-content-mcp`):**
     * Implement a Python `FastMCP` server using **Streamable HTTP** with a narrowly scoped `fetch_article` tool that retrieves public article content and returns normalized text plus source metadata.
     * Restrict retrieval to HTTP(S), reject loopback/private or otherwise non-public destinations, recheck destinations after redirects, and enforce redirect, response-size, and timeout limits.
     * Treat retrieved page content as untrusted data. The MCP server has no Kubernetes permissions and cannot update inbox records or trigger other tools.
  3. **Build Article Review Service (`apps/article-review-service`):**
     * Implement a lightweight API and inbox UI with the **Strands Agents SDK** orchestrating article retrieval and classification through the MCP server. Expose submission, filtering, and human review actions.
     * Persist article metadata, summaries, suggested labels, and review decisions in a single-replica local store; do not persist the full source text. Deduplicate by canonical URL.
     * Keep classification suggestions reviewable and editable; the agent must not publish, email, or otherwise act on articles automatically.
     * Export OTLP traces for URL ingestion, model calls, and MCP tool calls to Jaeger v2. Configure cloud model credentials out-of-band via a gitignored `.env.local` and Kubernetes Secret.
  4. **Adopt Score (`score.yaml`):**
     * Write isolated `score.yaml` files for both services declaring pinned container images, environment variables, Gateway API `route` resources, and resource requests/limits.
     * Add `score-k8s` patch templates for standard labels (`owner`, `cost-center`) and non-root security contexts so manifests are policy-ready before Phase 3.
     * Add a `mise` task running `score-k8s generate` into `gitops/apps/` and pushing to local Gitea to trigger Argo CD deployment.
* **Milestone / Exit Criteria:**
  * Submitting a public article URL creates an inbox item with source metadata, a concise summary, suggested labels, and a relevance rationale.
  * A human can change the suggested labels and move the article between review states; the agent performs no automatic publishing or external actions.
  * Unsafe URLs and pages containing prompt-injection attempts are handled safely, with focused tests covering these cases.
  * End-to-end traces (LLM latency, token counts, article-fetch and MCP tool invocations) appear in Jaeger v2.
  * Updating `score.yaml` and running the generate/push task updates the running Kubernetes deployment via Argo CD.

---

### Phase 3: Platform Abstractions with Kratix & Policy Guardrails
**Objective:** Evolve the environment into an Internal Developer Platform where infrastructure is provisioned via Kratix Promises and protected by Policy-as-Code.

* **Tasks:**
  1. **Install `cert-manager` & Single-Cluster Kratix:**
     * Deploy `cert-manager` via Argo CD (prerequisite for Kratix webhooks).
     * Deploy Kratix in co-located single-cluster mode (Platform + Worker `Destination` on the OrbStack cluster), configured with a `GitStateStore` writing to `gitops/platform/kratix-output/` in local Gitea, reconciled by a dedicated Argo CD `Application`.
  2. **Build an Optional "Agent Memory" Kratix Promise & Score Provisioner:**
     * Package **Redis** (~30 MB RAM) as a Kratix Promise (`agent-memory.platform.local`), building its workflow pipeline image locally into OrbStack's image daemon with a pinned tag.
     * Write a **custom `score-k8s` template provisioner** (`platform/score-provisioners/`) that translates a `score.yaml` `agent-memory` resource request into a Kratix `AgentMemory` CR. This is a separate platform-learning exercise, not a dependency of the article inbox's local persistent store.
  3. **Enforce Guardrails with Trimmed Kyverno:**
     * Deploy Kyverno (single-replica admission/background controllers) with policies blocking `:latest` image tags, requiring CPU/memory limits, enforcing non-root containers, and requiring `owner`/`cost-center` labels.
  4. **Preserve the GitOps-Only Mutation Boundary:**
     * Verify the article-review services have no Kubernetes write permissions and cannot read Kubernetes Secrets.
     * Require human-reviewed Git changes for workload and infrastructure updates; Argo CD remains the only cluster reconciliation path.
* **Milestone / Exit Criteria:**
  * Applying a 10-line `AgentMemory` CR (or declaring it in `score.yaml`) triggers Kratix to render manifests to `gitops/platform/kratix-output/`, which Argo CD reconciles into a running Redis pod, Service, and Secret.
  * Non-compliant manifests (e.g., `:latest` tag or missing resource limits) are rejected by Kyverno admission webhooks.
  * Article-review services have no cluster-write RBAC, and workload changes reach the cluster only through the Gitea-to-Argo CD GitOps path.

---

## 5. Evaluation & Testing Strategy

Clearly separate **stateless CI checks** (`.github/workflows/`) from **live cluster drills** (local `mise` tasks):

1. **Contract, Spec & Policy Validation (Pre-Commit / GitHub Actions CI):**
   * Lint OpenAPI specs with **Spectral**, generate or validate Pydantic models from the contract, and run **Schemathesis** or equivalent API contract tests against the implementation.
   * Fail CI when generated artifacts are stale or implementation behavior diverges from the OpenAPI or agent acceptance specs.
   * Validate `score.yaml` files by running `score-k8s generate` (and optional Score JSON Schema validation) in CI.
   * Run `kyverno apply` CLI dry-runs against all rendered manifests in `gitops/` before merging.
2. **Agent Behavioral & Security Evals (Mocked MCP Fixtures in CI):**
   * Maintain scenarios in `specs/agents/evals.yaml` and run them against a **mocked article-content MCP server** with deterministic article fixtures.
   * Assert on classification quality, output-schema validity, uncertainty handling, and allowed tool-call trajectories (for example, relevant articles receive suitable tags and extraction failures are not fabricated).
   * Include an **indirect prompt-injection eval** where article text attempts to override the agent's instructions; verify it is treated only as content and cannot trigger unauthorized tools or external actions.
3. **Platform Chaos & Resilience Drills (Local `mise` Tasks):**
   * Intentionally misconfigure a deployment (bad image tag, OOMKill, missing env var) and observe Argo CD self-healing, Kyverno admission blocks, and Jaeger v2 traces. Separately test article extraction failures and confirm they produce a reviewable error rather than fabricated metadata or summaries.

---

## 6. Resource Budget & Workstation Sizing (8 GB Mac)

OrbStack allocates VM memory dynamically—set its cap to **4–5 GB** in Settings so macOS and your editor always have comfortable headroom.

| Component | Est. Memory (Idle / Active) | Notes |
| :--- | :--- | :--- |
| OrbStack Built-In Kubernetes | 300 MB / 450 MB | Single-node k3s-based cluster + shared local image cache |
| In-Cluster Gitea (SQLite) | 100 MB / 150 MB | Lightweight GitOps remote & PR sandbox (no external DB) |
| Gateway API Controller | 120 MB / 200 MB | Envoy Gateway or NGINX Gateway Fabric for `score-k8s` `HTTPRoute` |
| Trimmed Argo CD | 350 MB / 450 MB | Dex & Notifications controllers disabled |
| Jaeger v2 All-in-One | 80 MB / 120 MB | Native OTLP trace ingest + UI (in-memory storage for local dev) |
| Article Review Service + Article Content MCP | 180 MB / 280 MB | Lightweight Python services; cloud LLM API = 0 MB local RAM |
| `cert-manager` + Kratix + Kyverno *(Phase 3)* | 450 MB / 650 MB | Single-replica local configuration |
| Redis `AgentMemory` *(Phase 3)* | 20 MB / 35 MB | Provisioned dynamically by the Kratix Promise |
| **Total Platform Footprint (All 3 Phases)** | **~1.6 GB / ~2.3 GB** | *Comfortably fits an 8 GB Mac with ~5.5 GB left for macOS + IDE* |
