# Research: Article Review Inbox

## Application and model

**Decision**: Use the planned Python 3.12 FastAPI inbox with server-rendered HTML, Strands
Agents, and Amazon Bedrock as the initial cloud provider, selected by the user. Create a
fresh agent per review and validate structured output against a Pydantic schema. Constrain
tool access, iterations, and the 60-second analysis deadline; failed or invalid output must
be surfaced, not silently replaced.

**Rationale**: This follows the agreed platform and keeps the first UI simple. Strands
documents per-call structured outputs and exposes the validated result to the application.
Credentials and a permitted model/region remain deployment prerequisites, not repository data.

**Alternatives considered**: Anthropic and Gemini APIs (not selected for the initial
provider); a separate frontend framework (additional build and runtime complexity).

**Source**: [Strands structured output](https://strandsagents.com/latest/documentation/docs/user-guide/concepts/agents/structured-output/).

## MCP and safe article retrieval

**Decision**: Run FastMCP Streamable HTTP as an internal ClusterIP service. Enable and
configure host/origin protection for the actual in-cluster service hostname. Disable
automatic redirects; for each hop, validate the HTTP(S) URL and DNS results, connect
directly to an allowed public address, and revalidate the next hop. Disable untrusted
environment proxies for article fetching. For HTTPS, preserve the original hostname for
TLS SNI, certificate verification, and the HTTP Host header. Stream and bound decompressed
bytes, elapsed time, redirects, and model input; test all limits and mixed public/private
DNS, rebinding, IPv6, redirect, TLS, and proxy cases.

**Rationale**: Validating the name before a separate connection does not prevent DNS
rebinding. urllib3 documents connecting to an IP with a custom SNI hostname; verify the
chosen pinned client version and certificate/Host behavior with integration tests before
shipping. OWASP recommends defense in depth and disabling automatic redirects.

**Alternatives considered**: Ordinary hostname-based HTTP fetching (cannot guarantee the
connected address); a generic proxy (may perform its own resolution and bypass validation);
combining fetch into the inbox process (does not exercise the planned MCP boundary).

**Sources**: [FastMCP HTTP deployment](https://gofastmcp.com/docs/deployment/http),
[OWASP SSRF prevention](https://cheatsheetseries.owasp.org/cheatsheets/Server_Side_Request_Forgery_Prevention_Cheat_Sheet.html),
[urllib3 advanced usage: custom SNI](https://urllib3.readthedocs.io/en/stable/advanced-usage.html#custom-sni-hostname).

## Storage and local access

**Decision**: Persist one SQLite database on a writable local filesystem-backed PVC; one
application replica and one worker own processing. Use a rollout strategy that avoids
overlapping application pods. Keep database journals alongside the database; verify the
actual OrbStack StorageClass filesystem and restart behavior. Expose only ClusterIP and a
loopback-bound port-forward, never a public route. Protect mutations with host/origin and
CSRF checks; loopback access alone does not prevent a hostile web page from issuing requests.

**Rationale**: SQLite fits a single-reader local application but its WAL mode requires all
processes on the same host and does not work on a network filesystem. Kubernetes PVC access
modes alone are not a substitute for application-level single-writer enforcement.

**Alternatives considered**: PostgreSQL (extra services and memory for this scope); in-memory
storage (loses data on restart); publicly routed Gateway (violates local-only access).

**Sources**: [SQLite WAL](https://www.sqlite.org/wal.html),
[SQLite network filesystems](https://www.sqlite.org/useovernet.html),
[Kubernetes persistent volumes](https://kubernetes.io/docs/concepts/storage/persistent-volumes/).

## Privacy-preserving traces

**Decision**: Explicitly configure and test diagnostic export to allow only safe operational
metadata, including duration, outcome, and token counts. Do not export prompts, completions,
tool arguments/results, article text, interests, or full URLs. If the selected SDK/exporter
cannot enforce the allowlist, do not export its raw spans; emit sanitized application spans
instead and fail the privacy verification until it passes.

**Rationale**: Strands documents that its traces may include user prompts, completions, and
tool results. Unfiltered default traces would violate the feature's privacy requirement.

**Alternatives considered**: Enabling default automatic tracing without inspection (leaks
content); disabling all tracing (fails the project's observability goal).

**Source**: [Strands tracing](https://strandsagents.com/latest/documentation/docs/user-guide/observability-evaluation/traces/).
