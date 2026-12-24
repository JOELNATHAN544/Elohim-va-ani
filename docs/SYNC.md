# Accounts and sync (Phase 4)

Status: **Planned** (Phase 4, tracking #56). Last updated: 2026-12-24. Nothing here ships before Phase 4. It is written down now so the earlier phases (UUIDs, timestamps, tombstones in `user.db`) are built to fit it.

## Goal

A signed-in user sees the same bookmarks, highlights and notes on every device, and everything keeps working offline. **`user.db` on the device is always the source of truth for the UI.** Firestore is a replica used to move data between devices.

## Tools

| Concern | Choice |
|---|---|
| Identity | Firebase Authentication (Apple, Google, email) |
| Remote store | Cloud Firestore |
| Transport | The Firebase SDK talks gRPC over HTTP/2 (WebChannel fallback) inside TLS. We write no packet code; we only decide *what* is sent and *when* |
| Abuse protection | Firebase App Check |
| Local queue | The `dirty` flag and `updated_at` columns in `user.db` (no separate queue table) |

Firestore's own offline cache is **disabled** (`persistenceEnabled: false`) so data is not stored twice and `user.db` stays the single local truth.

## Remote data layout

```
users/{uid}/bookmarks/{id}
users/{uid}/highlights/{id}
users/{uid}/notes/{id}
```

`{id}` is the UUID created on the device, so writing the same row twice overwrites the same document (retries are **idempotent**; nothing is duplicated after a dropped connection). Document fields mirror `user.db` columns, plus:

- `serverUpdatedAt`: `FieldValue.serverTimestamp()`, set on every write. Used as the **pull cursor**, because device clocks cannot be trusted for ordering reads.
- `updatedAt` (client time): used only to decide which of two versions of the same row wins.

## Security Rules (outline)

```
match /users/{uid}/{collection}/{id} {
  allow read: if request.auth != null && request.auth.uid == uid;
  allow create: if request.auth != null && request.auth.uid == uid;
  // stale writes are rejected: last write wins by client updatedAt
  allow update: if request.auth != null && request.auth.uid == uid
                && request.resource.data.updatedAt >= resource.data.updatedAt;
  allow delete: if false;   // deletions are tombstones (deletedAt), never real deletes
}
```

Rules, plus size and field validation, live in the repository (`firebase/firestore.rules`) and are tested against the Firestore emulator.

## Sync algorithm

Triggered on app start, on app resume, after a local write (debounced ~5 s) and when connectivity returns. No real-time listeners at first; polling with a cursor keeps cost and complexity low.

**Push**

1. `SELECT ... WHERE dirty = 1` in each table.
2. Send them in Firestore batched writes (up to 500 per batch).
3. On success set `dirty = 0` for exactly the rows sent (and only if their `updated_at` did not change meanwhile).
4. If a batch is rejected because a document is newer remotely, retry its documents one by one; documents rejected as stale are dropped from the local dirty set and re-fetched by the pull.

**Pull**

1. For each collection: `where serverUpdatedAt > cursor orderBy serverUpdatedAt limit 300`, repeat until empty.
2. For each remote document: if the local row is missing, insert it. If it exists and is not dirty, overwrite it. If it exists and is dirty, keep whichever has the larger `updated_at`.
3. Store the new cursor (largest `serverUpdatedAt` seen) in preferences, per collection and per account.

**Conflicts.** Last-write-wins per row. For one person's own notes this is sufficient; if two devices edit the same note while offline, the later edit wins and the earlier text is lost. If this proves painful we can keep the losing version as a "conflict copy" note instead of discarding it. CRDTs are not warranted unless notes become shared.

**Clock skew.** A device with a wrong clock could win every conflict. Mitigation: on push, clamp `updatedAt` to at most a few minutes ahead of the last known server time.

**Deletes.** Setting `deleted_at` and `dirty = 1` syncs like any other edit. Tombstones are kept for at least 180 days. A device that has been offline longer than that does a full reconciliation on its next sync (pull everything; remove local non-dirty rows missing remotely).

## Account lifecycle

- **First sign-in on a device with existing local data:** local rows are marked dirty and uploaded; remote rows are pulled and merged. UUIDs make collisions impossible.
- **Sign-out:** local data stays on the device and the cursor is cleared.
- **Signing in as a different account on the same device:** ask whether to discard the local data first, so one person's notes are never uploaded to another person's account.
- **Account deletion** (required by both stores): the app deletes the user's documents in batches, then deletes the Firebase Auth user (this requires a recent login). A Cloud Function or the Firebase "Delete User Data" extension is the alternative; it needs the paid Blaze plan.
- **Export:** a JSON file of all notes, highlights and bookmarks, built from `user.db`.

## Cost and limits

Firestore bills per document read and write. The cursor means a sync only reads what changed, and the data is small text. Expected cost is negligible at the beginning; set a budget alert before launch.

## Lock-in and exit

Firestore is proprietary. Because the app only talks to a `SyncService` interface and `user.db` holds the full data, moving to another backend later means rewriting one data source and running a one-time export and import, not rewriting the app.
