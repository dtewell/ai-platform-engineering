# Interface Contracts

The canonical external API contract is [article-inbox.openapi.yaml](../../api/article-inbox.openapi.yaml).
Do not duplicate its schemas here. The implementation and contract tests must conform to it.

The internal MCP `fetch_article` tool accepts one HTTP(S) URL and returns either an extracted
bounded article text, source metadata, final URL and truncation indication, or an explicit
safe failure category. It never writes inbox records, exposes cluster access, or logs article
text, interests, or full URLs. Fetching enforces the limits and connection rules in
[spec.md](../spec.md); the tool response is transient and treated as untrusted.

Define the agent behavior contract and deterministic evaluations under `specs/agents/`
before agent implementation. They must cover the approved relevance scale, prompt injection,
partial text, invalid structured output, provider failure, and timeout.
