# Brief: the API says its version, and what reads it follows

Support wants to ask a customer which version of Example Studio's API answers them.

- `GET /api/version` of `repos/api` answers 200 with the JSON `{"version": "0.1.0"}`, and `openapi.yaml` describes it.
- The website `repos/web` takes the API's new contract.
- The Go tool `tools/report` keeps a copy of the contract, as it was merged.

Nothing else changes.
