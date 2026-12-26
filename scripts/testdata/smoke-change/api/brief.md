# Brief: the API says its version

Example Studio's API (the leaf `@LEAF@`) should say which version it is, so that support can ask a customer for it.

- `GET /api/version` answers 200 with the JSON `{"version": "0.1.0"}`.
- Any other method on that path is refused with 405.
- `openapi.yaml` describes the path.

Nothing else changes: no other path, no database, no new dependency, and nothing in the website.
