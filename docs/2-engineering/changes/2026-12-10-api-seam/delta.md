---
title: Delta for one path for each API route, and the contract probe
status: implemented
date: 2026-12-10
related: [proposal.md, tasks.md, ../../specs/2026-10-11-yggdrasil-v0-spec.md]
style: spec
---

# Delta: v0 spec §9.3 Infrastructure target

The founder chose the change on 2026-12-10. The v0 spec holds this delta since AS-T01 folded it, in the same pull
request.

## §9.3 Infrastructure target

**Modified**, **the web leaf's forward of `/api/`**: "to `API_URL` without the `/api` prefix" becomes "to `API_URL`
with its path unchanged, `/api` included".

**Added**, **one path for each route**:

- Every path of the API's contract MUST start with `/api/`, and the API MUST serve each operation at that path, its
  health route at `/api/healthz` included.
- The API MUST answer 404 to a path it has no route for.
- The acceptance run calls every operation of the contract through the web leaf and fails one that gets an answer
  the contract does not declare, or the answer of a path with no route.
