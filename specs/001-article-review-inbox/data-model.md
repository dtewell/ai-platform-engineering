# Data Model: Article Review Inbox

## Reader interests

`interests`: a single persisted ordered list of non-empty text interests. An empty list
blocks new submissions. Analysis begins when the worker starts an attempt, before fetching;
snapshot the current interests in memory at that point. Updates affect only attempts started
afterward. If interests were cleared while an item was queued, fail it with a safe reason and
allow retry after interests are saved. Do not log snapshots or persist them as diagnostic data.
Edits, including clearing the list, survive restart.

## Inbox item

Persistent fields: opaque ID; original submitted URL; normalized submitted-URL identity;
nullable final URL identity; nullable title, author, publication date; created timestamp;
updated timestamp; `review_status` (`unread`, `keep`, `skip`); and `processing_status`
(`processing`, `completed`, `failed`). Processing failure includes a safe failure category, not raw
provider or URL text. An item has zero or one completed review. URL identities ignore
fragments, preserve query strings, and normalize scheme/host case and default ports without
reordering queries or using publisher-declared canonical links. Preserve the submitted URL
separately for display.

## Article review and tags

Persistent fields: a one-to-three-sentence summary; model-suggested integer relevance score
1–5 and rationale; nullable reader score override 1–5; truncation flag; and editable tags.
Store the suggested score and override separately. Deduplicate tags after trimming surrounding
whitespace and case-insensitive comparison; do not merge inferred synonyms. Neither article
body nor unredacted model prompts/responses are persisted in data, logs, or traces.

## Identity, concurrency, and lifecycle

- Atomic submission claims the submitted URL identity; repeated submissions return the existing
  item. The single worker resolves final-URL identity before review. A uniqueness constraint
  on non-null final identities selects one item; the losing submission resolves to the winning
  item without exposing a second completed review. Keep an alias from a losing item ID to the
  winner so clients already polling can find it.
- New items start `processing` / `unread`. Successful attempts move `processing` to `completed`;
  fetch, extraction, analysis, timeout, or validation errors move it to `failed` with a safe
  category. A manual retry moves `failed` to `processing`. On startup, previously processing
  items become `failed` / interrupted, never silently restarted.
- Review status can move among `unread`, `keep`, and `skip` independently of processing.
  Finalization uses an attempt token and a conditional write so a deleted item cannot reappear.
- Confirmed deletion removes the item, review, and its aliases atomically. Concurrent results
  are discarded; deletion cannot revoke information previously sent to the cloud provider.
- A persistent volume holds the SQLite database. Restart tests verify persistence, interrupted
  recovery, atomic duplicate handling, and deletion; no source body is stored.
