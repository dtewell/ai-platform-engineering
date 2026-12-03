# Project Plan: Local AI-Native Platform Engineering PoC (v2)

## 1. Executive Summary & Objectives

**Goal:** Build a locally deployable, resource-efficient Proof of Concept (PoC) environment to develop hands-on skills across **AI-native application architecture**, **agentic workflows**, **spec-driven development**, **GitOps**, and **Internal Developer Platform (IDP)** engineering.

### Core Architectural Principles
1. **Strict Separation of Concerns:** Decouple developer workload intent (`score.yaml`), platform orchestration (Kratix), GitOps state reconciliation (Argo CD), and agent business logic (Strands Agents).
2. **Spec-First Enforcement:** Treat specifications (OpenAPI, JSON Schema, Score, and Markdown behavioral specs) as the source of truth, backed by automated codegen/contract tests to prevent drift during AI-assisted development.
3. **Agent-Accessible Platform:** Prioritize API and **Model Context Protocol (MCP)** interfaces over heavy web portals so both human developers and AI agents can interact with platform capabilities programmatically.
4. **GitOps-Only Mutation Boundary:** Keep cluster-facing MCP tools strictly **read-only** (no direct `kubectl apply` and no `secrets` read access). Any agent-proposed infrastructure or workload change goes through a Git pull request reconciled by Argo CD.
5. **Local Resource Efficiency:** Optimize for a single developer workstation (target Docker/Kubernetes VM budget: 10–12 GB RAM, with Ollama running natively on the host OS for GPU acceleration).

---

## 2. Target Architecture & Tech Stack

| Layer | Technology | Role & Justification |
| :--- | :--- | :--- |
| **Local Infrastructure** | **Docker (or OrbStack/Colima) + `kind`** | Upstream-conformant Kubernetes cluster (`1` control-plane, `1` worker node) with a local container registry (`localhost:5001`). |
| **Local GitOps Server** | **Gitea (or Forgejo)** *(in-cluster)* | Lightweight self-hosted Git server serving as the GitOps remote for Argo CD, the `GitStateStore` for Kratix, and a safe PR sandbox for agentic operations—completely offline. |
| **Ingress & Routing** | **Kubernetes Gateway API + Envoy Gateway** *(or NGINX Gateway Fabric)* | Aligns natively with `score-k8s`'s default `route` provisioner (`HTTPRoute`) without requiring custom legacy Ingress workarounds. |
| **Spec-Driven Layer** | **OpenAPI 3.1 + Score (`score.dev`) + `/specs`** | Markdown behavioral specs paired with machine-readable OpenAPI contracts, Pydantic codegen/contract tests, and `score.yaml` workload definitions. |
| **AI & Agent Runtime** | **AWS Strands Agents SDK (Python)** | Lightweight, code-first agent framework with native MCP support, built-in OpenTelemetry instrumentation, and strict iteration/timeout guardrails. |
| **Model Inference** | **Ollama (Host-Native) / Bedrock or Anthropic (Cloud)** | Run Ollama natively on macOS (for Apple Silicon Metal GPU) reached via `host.docker.internal:11434` (`qwen2.5:7b` / `qwen3:8b` for reliable tool calling); toggle to cloud frontier models for complex multi-step reasoning. |
| **Tooling Interface** | **Model Context Protocol (MCP)** | Standardized tool layer using **Streamable HTTP** transport (`FastMCP`) for pod-to-pod communication, exposing read-only cluster diagnostics and Git PR workflows. |
| **GitOps & Delivery** | **Argo CD + `score-k8s`** | Automated reconciliation of `score-k8s` generated manifests and platform resources from local Gitea onto the cluster, triggered via webhooks or shortened sync intervals. |
| **Observability** | **Grafana `otel-lgtm` Stack** | Single-container OpenTelemetry collector, Tempo (traces), Loki (logs), and Prometheus (metrics) to inspect agent execution loops. |
| **Platform Orchestration** | **Kratix + `cert-manager`** *(Phase 3)* | Co-located single-cluster Kratix installation (`cert-manager` required for webhooks) packaging infrastructure as self-service **Promises**. |
| **Policy & Guardrails** | **Kyverno** *(Phase 3)* | Admission control policies enforcing resource limits, non-root containers, pinned image tags, and standard labels on all workloads. |

---

## 3. Repository Topology

Organize the project as a monorepo with clear directory boundaries simulating separation between **Application Developers**, **Platform Engineers**, and **GitOps State**:

```text
ai-platform-engineering/
├── PROJECT_PLAN.md             # This architectural & phased learning plan
├── Taskfile.yml                # Local workflow automation (cluster up/down, build/push, secrets, sync)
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
│   ├── bootstrap/              # kind cluster config, local registry script, Argo CD root app, secret bootstrap
│   ├── infrastructure/         # Core add-ons (Gitea, Gateway API / Envoy Gateway, otel-lgtm, cert-manager, Kyverno)
│   ├── score-provisioners/     # Custom score-k8s provisioners (e.g., Kratix AgentMemory) & security patch templates
│   └── kratix/                 # Single-cluster Kratix config, GitStateStore, Destination, & Promises (Phase 3)
│       └── promises/
│           └── agent-memory/   # Example Promise + pipeline container: provisions pgvector/Redis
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
**Objective:** Establish a reproducible local cluster, local image registry, in-cluster Git server, Gateway API routing, observability stack, and GitOps engine.

* **Tasks:**
  1. **Local Cluster & Registry:** Create `platform/bootstrap/kind-config.yaml` with `1` control-plane node and `1` worker node, port mappings (`80`, `443`), and local container registry wiring (`localhost:5001`).
  2. **Workflow Automation:** Write a `Taskfile.yml` (`task up`, `task down`, `task status`, `task secrets`) to automate cluster lifecycle and out-of-band local secret injection (so API keys and Git tokens never enter Git).
  3. **In-Cluster Git Server:** Deploy **Gitea** (or Forgejo) into a `gitea` namespace and mirror/push the local repo to it as the cluster's GitOps remote.
  4. **Argo CD App-of-Apps:** Install **Argo CD** in the `argocd` namespace pointing at the in-cluster Gitea repo (`gitops/`), configured with a Gitea webhook (or 30s reconciliation interval) for fast local feedback loops.
  5. **Gateway API & Observability:** Deploy Gateway API CRDs + **Envoy Gateway** (with a default `Gateway`) and **Grafana `otel-lgtm`** (`observability` namespace, 24h retention) via Argo CD.
* **Milestone / Exit Criteria:**
  * `kubectl get nodes` shows 2 healthy nodes (`control-plane` + `worker`).
  * Pushing an image to `localhost:5001` is pullable inside cluster pods.
  * Pushing a commit to local Gitea triggers an automatic Argo CD sync within seconds.
  * Grafana UI is reachable via Gateway API (`HTTPRoute`) and ready to receive OTLP telemetry.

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
     * Implement the agent using the **Strands Agents SDK**, connected to `mcp-platform-server` over Streamable HTTP with `max_iterations` and timeout limits, exporting OpenTelemetry traces to `otel-lgtm`.
     * Configure model provider abstraction: host-native Ollama (`OLLAMA_HOST=0.0.0.0`, reached via `http://host.docker.internal:11434` using `qwen2.5:7b` or `qwen3:8b`) for local dev, or cloud API keys loaded via out-of-band K8s Secrets.
  4. **Adopt Score (`score.yaml`):**
     * Write isolated `score.yaml` files for both services declaring container images, environment variables, Gateway API `route` resources, and resource requests/limits.
     * Add `score-k8s` patch templates for standard labels (`owner`, `cost-center`) and non-root security contexts so manifests are policy-ready before Phase 3.
     * Add a `Taskfile` target running `score-k8s generate` into `gitops/apps/` and pushing to local Gitea to trigger Argo CD deployment.
* **Milestone / Exit Criteria:**
  * Sending a prompt to the triage API triggers MCP tool calls over Streamable HTTP against the local cluster.
  * End-to-end execution traces (LLM latency, token counts, MCP tool invocations) appear in Grafana Tempo.
  * Updating `score.yaml` and running the generate/push task updates the running Kubernetes deployment via Argo CD.

---

### Phase 3: Platform Abstractions with Kratix & Policy Guardrails
**Objective:** Evolve the environment into an Internal Developer Platform where infrastructure is provisioned via Kratix Promises and protected by Policy-as-Code.

* **Tasks:**
  1. **Install `cert-manager` & Single-Cluster Kratix:**
     * Deploy `cert-manager` via Argo CD (prerequisite for Kratix webhooks).
     * Deploy Kratix in co-located single-cluster mode (Platform + Worker `Destination` on the same `kind` cluster), configured with a `GitStateStore` writing to `gitops/platform/kratix-output/` in local Gitea, reconciled by a dedicated Argo CD `Application`.
  2. **Build an "Agent Memory" Kratix Promise & Score Provisioner:**
     * Package PostgreSQL with `pgvector` (or Redis) as a Kratix Promise (`agent-memory.platform.local`), pushing its workflow pipeline container image to `localhost:5001`.
     * Write a **custom `score-k8s` template provisioner** (`platform/score-provisioners/`) that translates a `score.yaml` `agent-memory` resource request into a Kratix `AgentMemory` CR and wires the provisioned Secret back into the Strands Agent workload.
  3. **Enforce Guardrails with Kyverno:**
     * Deploy Kyverno (trimmed to minimal local footprint) with admission policies blocking `:latest` image tags, requiring CPU/memory limits, enforcing non-root containers, and requiring `owner`/`cost-center` labels.
  4. **Agentic Platform Operations (MCP + Kratix via GitOps PRs):**
     * Expose read-only Kratix Promise/resource status and a Gitea **create pull request** tool in `mcp-platform-server`.
     * Allow the agent to inspect Promise health and propose new resource requests or remediations strictly via Gitea PRs (human-approved before Argo CD merges and syncs).
* **Milestone / Exit Criteria:**
  * Applying a 10-line `AgentMemory` CR (or declaring it in `score.yaml`) triggers Kratix to render manifests to `gitops/platform/kratix-output/`, which Argo CD reconciles into a running database pod, Service, and Secret.
  * Non-compliant manifests (e.g., `:latest` tag or missing resource limits) are rejected by Kyverno admission webhooks.
  * Asking the agent to provision a new memory store opens a well-formed PR in local Gitea without granting the agent cluster-write RBAC.

---

## 5. Evaluation & Testing Strategy

Clearly separate **stateless CI checks** (`.github/workflows/`) from **live cluster drills** (local `Taskfile`):

1. **Contract, Spec & Policy Validation (Pre-Commit / GitHub Actions CI):**
   * Lint OpenAPI specs with **Spectral** and validate implementation conformance via Pydantic codegen or **Schemathesis** contract tests.
   * Validate `score.yaml` files by running `score-k8s generate` (and optional Score JSON Schema validation) in CI.
   * Run `kyverno apply` CLI dry-runs against all rendered manifests in `gitops/` before merging.
2. **Agent Behavioral & Security Evals (Mocked MCP Fixtures in CI):**
   * Maintain test scenarios in `specs/agents/evals.yaml` executed against a **mocked MCP server** with deterministic cluster state fixtures (fast, repeatable, no live cluster needed).
   * Assert on **tool-call trajectories** via OpenTelemetry spans / Strands hooks (e.g., *"Given a `CrashLoopBackOff` fixture, the agent invokes `get_pod_events` and `get_pod_logs` before proposing a remediation"*) with pass-rate thresholds rather than brittle string matching.
   * Include an **indirect prompt-injection eval** where untrusted pod logs contain malicious instructions attempting to trigger unauthorized tool calls or PR creation.
3. **Platform Chaos & Resilience Drills (Local `Taskfile`):**
   * Intentionally misconfigure a deployment (bad image tag, OOMKill, missing env var) on the worker node and observe Argo CD self-healing, Kyverno admission blocks, OpenTelemetry traces, and the Triage Agent's live diagnosis.

---

## 6. Resource Budget & Workstation Sizing

Target Docker VM allocation: **10–12 GB RAM** (with Ollama running natively on macOS outside the Docker VM).

| Component | Est. Memory (Idle / Active) | Notes |
| :--- | :--- | :--- |
| `kind` (1 Control Plane + 1 Worker) | 1.4 GB / 2.2 GB | Saves ~700 MB vs. 2 workers while still isolating workload chaos from control plane |
| Local Gitea + Gateway Controller | 350 MB / 600 MB | In-cluster GitOps remote + Envoy Gateway / NGINX Gateway Fabric |
| Argo CD (Core + Repo Server) | 600 MB / 1.0 GB | Disable unused Dex/Notifications controllers if tight on RAM |
| Grafana `otel-lgtm` | 800 MB / 1.5 GB | Set retention to 24h for local development |
| Strands Agent + FastMCP Server | 300 MB / 600 MB | Lightweight Python services |
| `cert-manager` + Kratix + Kyverno *(Phase 3)* | 900 MB / 1.5 GB | Trim Kyverno replicas to 1 for local dev |
| Provisioned `AgentMemory` DB *(Phase 3)* | 250 MB / 500 MB | Single-instance Postgres (`pgvector`) or Redis |
| **Total Docker/K8s Footprint** | **~4.6 GB / ~7.9 GB** | *Host-native Ollama adds 4–8 GB host RAM when active (outside Docker VM)* |
