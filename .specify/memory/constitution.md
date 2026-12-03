<!--
Sync Impact Report (remove before committing)
Version change: 2.0.0 (proposed) -> 2.0.0 (ratified)
Modified principles: none
Added sections: none
Removed sections: none
Follow-up TODOs: none
-->
# AI Platform Engineering Constitution

## Core Principles

### I. Specifications Govern Behavior

Changes MUST start with agreed requirements and acceptance cases. API contracts and agent
behavior specifications MUST be defined before implementation. Behavioral changes MUST update
their specifications and acceptance tests in the same change. The OpenAPI document in
`specs/api/` is the API contract; agent behavior and evaluations belong in `specs/agents/`.
Feature artifacts MUST reference these contracts rather than maintain competing copies.

### II. Test Against Contracts and Risks

Changes MUST include focused tests for introduced or corrected behavior. API implementations
MUST be checked against their OpenAPI contract; agent behavior MUST be evaluated with
deterministic fixtures, including failure and prompt-injection cases. Generated artifacts,
when used, MUST be checked for drift. Tests MUST surface failures rather than silently
substituting successful results.

### III. Safe, Human-Controlled Article Review

Article and feed content MUST be treated as untrusted data, never as instructions. Fetching
MUST accept only public HTTP(S) destinations and enforce limits on redirects, response size,
and time. Every connection, including each redirect, MUST be bound to a validated public IP
address so that DNS changes cannot redirect it to a non-public destination. The application
MUST NOT retain full article bodies. People MUST be able to review and edit classification
suggestions; the agent MUST NOT automatically publish, email, or otherwise act externally on
articles.

### IV. Separation of Concerns and GitOps

Application logic, MCP tools, workload intent, and cluster reconciliation MUST remain
separate. Article-review services MUST have no Kubernetes write access and MUST NOT read
Kubernetes Secrets. Infrastructure and workload changes MUST go through human-reviewed Git
changes reconciled by Argo CD. Documented initial platform bootstrap and out-of-band secret
setup are exceptions and MAY be performed outside Argo CD; secrets MUST NOT be committed.
Application review data is not a GitOps resource.

### V. Observable and Resource-Conscious Operation

Agent and MCP operations MUST expose traces to the project's observability stack, and errors
MUST be reported explicitly. Designs MUST target the local OrbStack environment and the
project's approximately 2.5 GB platform memory budget; resource requests and limits MUST be
specified for deployed workloads. Cloud inference avoids requiring a local model.

## Operational Constraints

- Model credentials MUST be supplied out of band and MUST NOT be committed to the repository.
- Article data storage MUST persist review data without persisting full source article text.
- The article-content MCP server MUST have no Kubernetes permissions and MUST NOT update
  inbox records or trigger other tools.
- Local-first deployment MUST retain the existing separation between GitOps state and
  application data.

## Development Workflow

1. Establish requirements and acceptance cases, then define or update the relevant contracts.
2. Resolve ambiguities, plan a bounded implementation, and derive dependency-ordered tasks.
3. Implement against the agreed specifications and run focused contract, behavior, and
   security checks; validate generated artifacts if applicable.
4. Review the resulting implementation, specs, tests, and deployment changes together.
   CI MUST reject spec drift and failing applicable checks before changes are merged.

## Governance

This constitution was ratified by the project maintainer and governs project specifications,
plans, implementation, and review. Changes to it MUST be documented in the constitution and
reviewed and approved by the project maintainer before merging.
Amendments MUST explain their impact and identify any affected contracts, tests, or migration
work; reviewers MUST check each change for compliance or require an explicit, approved
constitution amendment.

Versions use semantic versioning: MAJOR for incompatible principle removals or redefinitions,
MINOR for new principles or materially expanded guidance, and PATCH for clarifications and
other non-semantic corrections. The ratification date remains the original adoption date;
the last-amended date changes with each amendment.

**Version**: 2.0.0 | **Ratified**: 2026-12-03 | **Last Amended**: 2026-12-03
