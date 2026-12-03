# Feature Specification: Article Review Inbox

**Feature Branch**: Not created

**Created**: 2026-12-03

**Status**: Draft

**Input**: User description: "Create an article review inbox where I can submit a public article URL, receive a summary, editable suggested tags, and a 1–5 relevance score with a rationale, then review and update its status. Handle duplicates and failed fetches clearly. RSS feeds will be a subsequent feature."

## Clarifications

### Session 2026-12-03

- Q: Who should be able to access the article inbox in the first release? → A: Only the reader from their local computer; no public access.
- Q: Which review controls should the first release include beyond editing tags and status? → A: Inbox search and editable relevance scores.
- Q: Which links should the inbox treat as the same article? → A: Match submitted links and final addresses after redirects, preserving query parameters.
- Q: How should the inbox handle tags that look similar? → A: Merge capitalization and surrounding-space variants only; do not automatically merge inferred synonyms.
- Q: What article content may be sent to a cloud service to generate the review? → A: Limited extracted article text and saved interests.
- Q: What limits should apply when the inbox retrieves and reviews an article? → A: 15 seconds per fetch, a 2 MiB page, 5 redirects, and 20,000 characters for review.
- Q: How should we decide whether the generated article reviews are good enough for the first release? → A: The reader judges at least 8 of 10 reviews accurate and useful.
- Q: How should you be able to remove information from the inbox? → A: Delete individual articles and edit or remove saved interests.
- Q: What should happen if the app stops while an article is being reviewed? → A: Mark the interrupted review failed and allow a manual retry.
- Q: What accessibility standard should the inbox aim to meet in its first release? → A: Keyboard-operable controls and meaningful screen-reader labels.
- Q: How should the agent interpret the middle values in the 1–5 relevance score? → A: 1 unrelated, 2 slight, 3 moderate, 4 high, and 5 strong relevance.
- Q: How detailed should each article summary be in the first release? → A: One to three sentences.
- Q: Should links to different sections of the same article count as one inbox item? → A: Yes; ignore section markers for duplicate detection and preserve the original submitted link.
- Q: What information should the app's logs and traces include about your reading activity? → A: Operational details only; exclude article text, saved interests, and full URLs.
- Q: How long should the app wait for the cloud review before showing a failure? → A: 60 seconds, then fail and allow manual retry.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Submit an Article for Review (Priority: P1)

As a reader, I want to submit an article URL and receive a concise review so I can decide
whether it is worth reading.

**Why this priority**: Submitting and understanding an article is the core value of the inbox.

**Independent Test**: Submit an accessible public article and inspect its completed review.

**Acceptance Scenarios**:

1. **Given** I have saved my interests and a public, accessible article is not already in the
   inbox, **When** I submit its URL,
   **Then** an inbox item appears with its source link, available title, summary, suggested tags,
   a relevance score from 1 to 5 based on those interests, and a rationale.
2. **Given** an article is being processed, **When** I view its inbox item, **Then** I can see
   that processing is pending rather than mistake it for a completed review.
3. **Given** the article has no extractable author or publication date, **When** its review is
   displayed, **Then** those fields are shown as unavailable rather than invented.
4. **Given** I have not saved any interests, **When** I attempt to submit an article,
   **Then** I am prompted to save at least one interest before review begins.
5. **Given** I have saved interests, **When** I change them, **Then** later reviews use the
   updated interests and existing reviews retain their scores and rationales.
6. **Given** an article exceeds the size limit for cloud review, **When** its review is
   displayed, **Then** it indicates that only part of the article was reviewed.

---

### User Story 2 - Review and Organize Articles (Priority: P2)

As a reader, I want to search my inbox, edit suggested tags and scores, and update a review
status so I can organize what to read later.

**Why this priority**: Human control turns suggestions into a useful personal reading queue.

**Independent Test**: Search for an existing review, edit its tags, score, and status, and
revisit it.

**Acceptance Scenarios**:

1. **Given** an inbox with articles in different statuses, **When** I view the inbox and filter
   by status, **Then** I see the matching articles with their titles or source links and statuses.
2. **Given** a completed review, **When** I add or remove a tag or change its status,
   **Then** the new values are saved and remain visible when I revisit the item.
3. **Given** a new article, **When** I first view its review status, **Then** it is unread;
   I can change it to keep or skip, or return it to unread.
4. **Given** an inbox item, **When** I search for text in its title, source link, summary, or
   tags, **Then** matching items appear in the results.
5. **Given** a completed review, **When** I change its relevance score to another value from
   1 to 5, **Then** my score is saved and the original suggested score and rationale remain
   distinguishable.
6. **Given** a tag already exists, **When** a reader or the classifier adds a tag differing
   only in capitalization or surrounding spaces, **Then** the existing tag is reused.
7. **Given** the inbox is running, **When** someone attempts to access it from another
   computer, **Then** the inbox is not reachable.
8. **Given** an inbox item, **When** I confirm its deletion, **Then** it and its locally stored
   review data no longer appear, including after a restart.
9. **Given** saved interests, **When** I remove them all, **Then** future reviews require me
   to save at least one interest again.
10. **Given** the inbox interface, **When** I use only a keyboard and a screen reader,
    **Then** I can identify and operate every control needed to submit, find, review, and
    delete an item, and manage interests.

---

### User Story 3 - Resolve Duplicates and Failures (Priority: P3)

As a reader, I want clear duplicate and failure messages so I do not lose track of a submitted
article or accidentally create redundant entries.

**Why this priority**: Clear recovery makes the inbox trustworthy when links or services fail.

**Independent Test**: Submit a duplicate and an inaccessible URL, then inspect the outcomes.

**Acceptance Scenarios**:

1. **Given** an article already exists, **When** I submit the same URL again, **Then** I am
   told it is already in the inbox, can open the existing item, and no new item is created.
2. **Given** a public article cannot be fetched or analyzed, **When** processing fails,
   **Then** the item shows a failure reason without a fabricated summary or score, and I can
   request a retry.
3. **Given** an invalid or non-public URL, **When** I submit it, **Then** I receive a clear
   rejection and no article review is created.
4. **Given** an article is still processing, **When** I resubmit its link, **Then** I can open
   the existing item and no second item is created.
5. **Given** two different submitted links reach the same final address, **When** both are
   processed, **Then** the inbox retains one item and identifies it as the existing article.
6. **Given** a review was processing when the app stopped, **When** the app restarts, **Then**
   the item shows an interruption failure and I can manually retry it.
7. **Given** a fetch exceeds 15 seconds, 2 MiB of decompressed page data, or 5 redirects,
   **When** the limit is reached, **Then** the item fails and identifies the limit reached.
8. **Given** extracted text exceeds 20,000 Unicode characters, **When** the cloud provider is
   called, **Then** no more than 20,000 characters are sent and the completed review indicates
   that the source text was truncated.
9. **Given** an article is in the inbox, **When** I submit a link to another section of the
   same article, **Then** the existing item is shown and its original submitted link is preserved.
10. **Given** a cloud review does not complete within 60 seconds, **When** the time limit is
    reached, **Then** the item fails with a timeout reason and I can manually retry it.
11. **Given** an article is reviewed or fails, **When** I inspect application logs and traces,
    **Then** they contain no article text, saved interests, or full URLs.

### Edge Cases

- An article redirects to a non-public destination: reject the fetch without contacting it.
- The address resolved at connection time differs from an earlier lookup: do not connect to a
  non-public address.
- Two submissions refer to the same submitted or final address, including concurrent
  submissions: keep one item and show the existing item to the reader; failed items can be
  retried rather than duplicated.
- Two URLs differ in query parameters: do not merge them solely because their other parts match.
- An article is inaccessible, too large, times out, or cannot be extracted: display a failure
  and permit retry without inventing article details.
- A classification attempt fails after retrieval: show a failure instead of presenting a partial
  result as a completed review.
- An item is deleted while processing: any later result must not recreate it.
- An article exceeds the text limit for cloud review: send only the permitted portion and make
  the review's incomplete source coverage visible to the reader.
- Page text attempts to instruct the reviewer or initiate an unrelated action: treat it as
  article content and do not follow the instruction.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: Readers MUST be able to submit one public HTTP(S) article URL at a time.
- **FR-002**: The system MUST reject invalid, non-public, and unsafe redirect destinations;
  each actual connection MUST use a validated public address, including after redirects.
- **FR-003**: The system MUST bound fetch duration, response size, and redirect count and
  report when a limit prevents review. The fetch, including redirects, MUST finish within
  15 seconds, accept at most 5 redirects, and read at most 2 MiB of decompressed page data.
- **FR-004**: The system MUST show processing, completed, and failed states independently of
  the reader's review status.
- **FR-005**: A completed review MUST include a source link, available title, concise summary,
  suggested tags, and a 1–5 relevance score with an explanation. The summary MUST contain
  one to three sentences.
- **FR-006**: Readers MUST be able to save and edit their interests. A review's relevance score
  and rationale MUST be based on the interests saved when its analysis begins. The score scale
  is 1 unrelated, 2 slight, 3 moderate, 4 high, and 5 strong relevance. If no interests are
  saved, the system MUST prompt the reader to add at least one before starting an article review.
  Analysis begins when the worker starts an attempt, before fetching. If interests were cleared
  while an item was queued, the attempt MUST fail clearly and permit retry after interests are saved.
- **FR-007**: The system MUST show missing source metadata as unavailable and MUST NOT
  fabricate it.
- **FR-008**: Readers MUST be able to list inbox items, filter them by review status, and view
  an item and its review. Readers MUST be able to search by text in titles, source links,
  summaries, and tags.
- **FR-009**: Readers MUST be able to add and remove tags, including newly suggested tags,
  change the review status among unread, keep, and skip, and override the relevance score
  with a value from 1 to 5. The suggested score and rationale MUST remain distinguishable
  from the reader's override. Tags differing only by capitalization or surrounding spaces
  MUST be treated as the same tag; inferred synonyms MUST NOT be merged automatically.
- **FR-010**: The system MUST preserve saved interests, submitted links, available metadata,
  review results, edited tags and scores, statuses, and processing failures across restarts
  without retaining full source article bodies.
- **FR-011**: The system MUST identify repeat submissions of the same submitted URL or the
  same final address after redirects, show the existing item, and avoid creating duplicate
  inbox items even when submissions overlap. Query parameters MUST be preserved for matching;
  URL fragments (the section markers after `#`) MUST be ignored for matching while the original
  submitted link is preserved. Publisher-declared canonical links alone MUST NOT cause items
  to be merged.
- **FR-012**: The system MUST display the failure category (such as timeout, unsafe address,
  extraction failure, or provider error) and allow the reader to retry failed items. On restart,
  interrupted reviews MUST be marked
  failed with an interruption reason and MUST NOT be retried automatically. Cloud analysis
  MUST finish within 60 seconds or fail with a timeout reason and permit manual retry.
- **FR-013**: The system MUST treat article text as untrusted content, not instructions, and
  MUST NOT automatically publish, email, or otherwise act externally on articles.
- **FR-014**: This feature MUST exclude feed subscription, feed refresh, and automatic
  article ingestion; RSS support is a subsequent feature.
- **FR-015**: The inbox MUST be accessible only from the reader's local computer, not publicly
  or from other computers; inter-service access needed for local operation remains permitted.
- **FR-016**: To generate a review, the system MAY send the reader's saved interests and a
  portion of extracted article text of at most 20,000 Unicode characters to a cloud provider.
  The reader MUST be able to tell when the text was truncated, and the system MUST NOT retain
  the full article body.
- **FR-017**: Readers MUST be able to delete individual inbox items after confirmation, including
  their locally stored review data, and remove any or all saved interests. Deleted items MUST NOT
  reappear when processing completes or the application restarts.
- **FR-018**: All controls for submission, search, review, deletion, and interest management
  MUST be keyboard operable and have meaningful screen-reader labels.
- **FR-019**: Application logs and traces MUST exclude article text, saved interests, and full
  URLs; they MAY record operational details such as timings and error categories.

### Key Entities *(include if feature involves data)*

- **Inbox item**: A submitted article identified by its source and final URL, available
  source metadata, processing state, review status, timestamps, and any failure reason.
- **Article review**: An item's summary, suggested and reader-edited tags, relevance score,
  relevance rationale, and optional reader score override.
- **Reader interests**: The reader's saved interests used to assess the relevance of new reviews.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: In an acceptance set of at least 10 controlled article examples with successful
  retrieval and classification responses, every submission produces an item with a source
  link, summary, tags, and a 1–5 score with rationale. A separate live evaluation reports
  extraction and review outcomes without assuming third-party services always succeed.
- **SC-002**: In an acceptance set covering each status, tag edit, and score override, 100% of
  changes remain visible after reopening the inbox.
- **SC-003**: In duplicate-submission tests, 100% of repeated submitted URLs or final URLs
  resolve to the existing item without creating another item, including overlapping submissions.
- **SC-004**: In tests of invalid URLs, unsafe destinations, fetch failures, and analysis
  failures, 100% receive a clear rejection or failure and no fabricated completed review.
- **SC-005**: In a usability review with at least one intended reader, the reader can submit
  and find an article and change its status, tags, and score without assistance.
- **SC-006**: In tests with no saved interests and with updated interests, 100% of submissions
  either prompt for interests or produce a rationale grounded in the saved interests used for
  that review; interests remain saved across restarts, and updating them does not change
  completed reviews.
- **SC-007**: For 10 accessible articles with completed live reviews, the reader judges at
  least 8 reviews accurate and useful by comparing each summary with the source and checking
  that its tags and relevance rationale fit the reader's saved interests. Report provider or
  fetch failures separately rather than counting them as completed reviews.

## Assumptions

- The first release is for a single personal inbox on the reader's local computer; remote access,
  multi-user accounts, and sharing are out of scope.
- RSS subscriptions and manual feed refresh are a subsequent feature, not part of this slice.
- The reader has access to a network and a classification service; failures are visible and
  retryable when dependencies are unavailable.
- Unread, keep, and skip are the initial review statuses; processing state is separate.
- The reader may create tags, and the classifier may suggest new ones automatically.
- Saved interests are required before the first review and apply to future analyses; changing
  them does not automatically rescore existing reviews.
- Extracted article text and interests may be transmitted to the configured cloud provider;
  that provider's data-handling and retention policies are outside the app's local storage controls.
- This draft applies the proposed constitution's safety constraints, subject to ratification.
