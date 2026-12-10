# Changelog

## [0.1.0] - Unreleased

Initial release (PLA2-1530).

- `Pharmetika::Client` + `Pharmetika.configure` / `Pharmetika.client`.
- M2M token auth (`POST /api/auth/token`) with caching, refresh, and 401 retry.
- Resources: medication orders (validate, validate_demo, submit, request_fill, request_fill_by_items, cancel_prescription, cancel_fill), pharmacies (formulary, shipping_methods), brands (list).
- Configured `brand_identifier` applied to `submit`.
- Typed errors, including `DuplicateError` (409) and `BadGatewayError` (502, not auto-retried).
