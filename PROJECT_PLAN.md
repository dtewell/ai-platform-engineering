# Project Plan: Local AI-Native Platform Engineering PoC (v2 — Lean 8 GB Edition)

## 1. Executive Summary & Objectives

**Goal:** Build a locally deployable, resource-efficient Proof of Concept (PoC) environment to develop hands-on skills across **AI-native application architecture**, **agentic workflows**, **spec-driven development**, **GitOps**, and **Internal Developer Platform (IDP)** engineering.

### Core Architectural Principles
1. **Strict Separation of Concerns:** Decouple developer workload intent (`score.yaml`), platform orchestration (Kratix), GitOps state reconciliation (Argo CD), and agent business logic (Strands Agents).
2. **Spec-First Enforcement:** Treat specifications (OpenAPI, JSON Schema, Score, and Markdown behavioral specs) as the source of truth, backed by automated codegen/contract tests to prevent drift during AI-assisted development.
3. **Agent-Accessible Platform:** Prioritize API and **Model Context Protocol (MCP)** interfaces over heavy web portals so both human developers and AI agents can interact with platform capabilities programmatically.
4. **GitOps-Only Mutation Boundary:** Keep cluster-facing MCP tools strictly **read-only** (no direct `kubectl apply` and no `secrets` read access). Any agent-proposed infrastructure or workload change goes through a Git pull request reconciled by Argo CD.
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
| **Tooling Interface** | **Model Context Protocol (MCP)** | Standardized tool layer using **Streamable HTTP** transport (`FastMCP`) for pod-to-pod communication, exposing read-only cluster diagnostics and Git PR workflows. |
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
│   ├── orchestrator-agent/     # Strands Agents Python service
│   │   ├── src/
│   │   ├── tests/
│   │   ├── Dockerfile
│   │   ├── .score-k8s/         # Isolated Score state & patch templates
│   │   └── score.yaml          # Developer workload specification
│   └── mcp-platform-server/    # Custom FastMCP (Streamable HTTP) server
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

### Phase 2: Spec-Driven Agent & Score Workload Pipeline
**Objective:** Build an AI-native service using Spec-Driven Development, AWS Strands Agents, Streamable HTTP MCP, and `score.dev`.

* **Tasks:**
  1. **Author & Enforce Specifications (`/specs`):**
     * Define an OpenAPI 3.1 spec (`specs/api/`) for a task/incident triage API and generate or contract-test Pydantic models against it.
     * Define a behavioral spec (`specs/agents/`) for a **Triage Agent** (inputs, allowed MCP tools, max iterations/timeouts, indirect prompt-injection guardrails, and failure modes).
  2. **Build MCP Tool Server (`apps/mcp-platform-server`):**
     * Implement a Python `FastMCP` server using **Streamable HTTP** transport exposing read-only Kubernetes diagnostics (pod logs, events, deployment status) and read-only Gitea repository status.
     * Define a dedicated least-privilege `ServiceAccount` + `ClusterRole` (`get`/`list` only on pods, `pods/log`, events, deployments — explicitly **no** access to `secrets`).
  3. **Build Strands Agent Service (`apps/orchestrator-agent`):**
     * Implement the agent using the **Strands Agents SDK**, connected to `mcp-platform-server` over Streamable HTTP with `max_iterations` and timeout limits, exporting OTLP traces to Jaeger v2.
     * Configure cloud model provider credentials (Anthropic / Bedrock / Gemini) via out-of-band K8s Secrets loaded from a gitignored `.env.local`.
  4. **Adopt Score (`score.yaml`):**
     * Write isolated `score.yaml` files for both services declaring pinned container images (e.g., `orchestrator-agent:0.1.0`), environment variables, Gateway API `route` resources, and resource requests/limits.
     * Add `score-k8s` patch templates for standard labels (`owner`, `cost-center`) and non-root security contexts so manifests are policy-ready before Phase 3.
     * Add a `mise` task running `score-k8s generate` into `gitops/apps/` and pushing to local Gitea to trigger Argo CD deployment.
* **Milestone / Exit Criteria:**
  * Sending a prompt to the triage API triggers MCP tool calls over Streamable HTTP against the local cluster.
  * End-to-end execution traces (LLM latency, token counts, MCP tool invocations) appear in Jaeger v2.
  * Updating `score.yaml` and running the generate/push task updates the running Kubernetes deployment via Argo CD.

---

### Phase 3: Platform Abstractions with Kratix & Policy Guardrails
**Objective:** Evolve the environment into an Internal Developer Platform where infrastructure is provisioned via Kratix Promises and protected by Policy-as-Code.

* **Tasks:**
  1. **Install `cert-manager` & Single-Cluster Kratix:**
     * Deploy `cert-manager` via Argo CD (prerequisite for Kratix webhooks).
     * Deploy Kratix in co-located single-cluster mode (Platform + Worker `Destination` on the OrbStack cluster), configured with a `GitStateStore` writing to `gitops/platform/kratix-output/` in local Gitea, reconciled by a dedicated Argo CD `Application`.
  2. **Build an "Agent Memory" Kratix Promise & Score Provisioner:**
     * Package **Redis** (~30 MB RAM) as a Kratix Promise (`agent-memory.platform.local`), building its workflow pipeline image locally into OrbStack's image daemon with a pinned tag.
     * Write a **custom `score-k8s` template provisioner** (`platform/score-provisioners/`) that translates a `score.yaml` `agent-memory` resource request into a Kratix `AgentMemory` CR and wires the provisioned Secret back into the Strands Agent workload.
  3. **Enforce Guardrails with Trimmed Kyverno:**
     * Deploy Kyverno (single-replica admission/background controllers) with policies blocking `:latest` image tags, requiring CPU/memory limits, enforcing non-root containers, and requiring `owner`/`cost-center` labels.
  4. **Agentic Platform Operations (MCP + Kratix via GitOps PRs):**
     * Expose read-only Kratix Promise/resource status and a Gitea **create pull request** tool in `mcp-platform-server`.
     * Allow the agent to inspect Promise health and propose new resource requests or remediations strictly via Gitea PRs (human-approved before Argo CD merges and syncs).
* **Milestone / Exit Criteria:**
  * Applying a 10-line `AgentMemory` CR (or declaring it in `score.yaml`) triggers Kratix to render manifests to `gitops/platform/kratix-output/`, which Argo CD reconciles into a running Redis pod, Service, and Secret.
  * Non-compliant manifests (e.g., `:latest` tag or missing resource limits) are rejected by Kyverno admission webhooks.
  * Asking the agent to provision a new memory store opens a well-formed PR in local Gitea without granting the agent cluster-write RBAC.

---

## 5. Evaluation & Testing Strategy

Clearly separate **stateless CI checks** (`.github/workflows/`) from **live cluster drills** (local `mise` tasks):

1. **Contract, Spec & Policy Validation (Pre-Commit / GitHub Actions CI):**
   * Lint OpenAPI specs with **Spectral** and validate implementation conformance via Pydantic codegen or **Schemathesis** contract tests.
   * Validate `score.yaml` files by running `score-k8s generate` (and optional Score JSON Schema validation) in CI.
   * Run `kyverno apply` CLI dry-runs against all rendered manifests in `gitops/` before merging.
2. **Agent Behavioral & Security Evals (Mocked MCP Fixtures in CI):**
   * Maintain test scenarios in `specs/agents/evals.yaml` executed against a **mocked MCP server** with deterministic cluster state fixtures (fast, repeatable, no live cluster needed).
   * Assert on **tool-call trajectories** via OpenTelemetry spans / Strands hooks (e.g., *"Given a `CrashLoopBackOff` fixture, the agent invokes `get_pod_events` and `get_pod_logs` before proposing a remediation"*) with pass-rate thresholds rather than brittle string matching.
   * Include an **indirect prompt-injection eval** where untrusted pod logs contain malicious instructions attempting to trigger unauthorized tool calls or PR creation.
3. **Platform Chaos & Resilience Drills (Local `mise` Tasks):**
   * Intentionally misconfigure a deployment (bad image tag, OOMKill, missing env var) and observe Argo CD self-healing, Kyverno admission blocks, Jaeger v2 traces, and the Triage Agent's live diagnosis.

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
| Strands Agent + FastMCP Server | 180 MB / 280 MB | Lightweight Python services; cloud LLM API = 0 MB local RAM |
| `cert-manager` + Kratix + Kyverno *(Phase 3)* | 450 MB / 650 MB | Single-replica local configuration |
| Redis `AgentMemory` *(Phase 3)* | 20 MB / 35 MB | Provisioned dynamically by the Kratix Promise |
| **Total Platform Footprint (All 3 Phases)** | **~1.6 GB / ~2.3 GB** | *Comfortably fits an 8 GB Mac with ~5.5 GB left for macOS + IDE* |
