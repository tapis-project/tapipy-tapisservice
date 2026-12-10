# Change Log
All notable changes to this project will be documented in this file.

## 26Q4.0
### Fixed
Service-token and tenant-cache resilience, ported from abaco, where a token refresh that
failed during a network event wedged the service until a human restarted it.
- Service tokens refresh 1h before expiry (was 5s) under a lock that is non-blocking while
  the current token is still valid; on refresh failure the service re-acquires a new token
  pair with its password; a failed acquisition can no longer leave an empty token entry
  behind (the new set is built locally and published in one assignment, merged with the
  other tenants' tokens); an empty entry re-acquires on the next request instead of
  failing every request until restart; after refresh and re-acquisition both fail, a short
  cooldown stops every outbound call from paying two timed-out requests under the lock.
- JWT validation: expired tokens fail fast; a decode failure reloads the tenant cache and
  re-reads the tenant's key (it used to fetch the fresh list and throw it away); a failed
  key refresh is a 503, not a 401 that tells clients to discard a possibly valid token;
  optional clock-skew leeway.
- TenantCache: construction retries with backoff instead of killing the process on a
  tenants API blip at import; reloads are serialized, keep serving the cached list when
  the reload fails, and are rate-limited to update_tenant_cache_timedelta, except that a
  lookup of an unknown tenant reloads at once (concurrent misses share one reload), so a
  tenant created moments ago is found.
- Every outbound call made by a service client carries a requests timeout
  (Tapis.timeout; honored by tapipy 26.4.0+, ignored by older releases).
- Python 3.12: flask services failed to load their own spec (`TAPIS_API_SPEC_PATH`):
  openapi_core 0.16's `Spec.from_file_path` (jsonschema_spec 0.1.x) fails an
  `isinstance(SupportsRead)` Protocol check. Now `yaml.safe_load` + `Spec.from_dict`.
- Removed an unused `lib2to3` import from `auth.py` (the module is gone in Python 3.13).
- Tests: SK `revokeUserRole` -> `revokeRole`, matching the current SK spec.

### Added
- Optional config keys: `service_token_ttl_s`, `service_token_refresh_margin_s`,
  `service_token_refresh_cooldown_s`, `jwt_leeway_seconds`, `tenants_boot_timeout_s`,
  `service_client_timeout_s`.

### Changed
- Python 3.12 images: `Dockerfile-flask` (tapis/flaskbase), `Dockerfile-tests` and
  `Dockerfile-fastapi` now build on `python:3.12`. `requires-python` is `>=3.9`.
- flaskbase requirements for 3.12: psycopg2 2.9.10, Flask-RESTful 0.3.10, pycryptodome
  replaces pycrypto, `setuptools<81` (Flask 1.x finds `flask db` through pkg_resources),
  `jsonschema<4.18` (same cap as tapipy).
- flaskbase installs tapisservice from PyPI through the `TAPISSERVICE_VERSION` build arg
  instead of requirements-flask.txt. `make build-flask-local` builds
  `tapis/flaskbase:latest` from local `../tapipy` + this repo, so services can be tested
  against unreleased code.
- Packaging moved from Poetry to uv + hatchling: PEP 621 `[project]` metadata,
  `uv.lock`, `make build` / `make publish` (`UV_PUBLISH_TOKEN`). `make test-local` runs
  the tests with `../tapipy` bind-mounted over the installed tapipy.
- Nix dev shell provides uv (`UV_PYTHON`, no uv-managed Python downloads).
- Version is 26.4.0 (was 1.9.0), matching tapipy's quarterly versioning; flaskbase
  installs tapisservice 26.4.0.

### Removed
- `poetry.lock`, the Poetry build backend, and `requirements-test.txt` (unused).

## 1.9.0 - 2025-07-07
Release. Updated tapipy and tapisservice versions, no new features.
Better README

## 1.8.4 - 2025-06-05
Added `spec_dir` and `debug_prints` to `get_service_tapis_client` so that services can configure those more easily.

## 1.8.2 & 1.8.3 - 2025-04-09
New config option `tapisservice_spec_expected_server`, allows services that import spec via `tapisservice.tapisflask.utils.spec` to drop or modify the `servers` stanza to match expected values during `openapi_request_validator.validate`. Fixes issues in tokens which only lists local development endpoints in `servers`. Default is no validation. Services should not need to make changes.

## 1.8.1 - 2025-04-03
OIDC option for developer to set aud=ANY
Tapipy is now using `tapipy==1.8.2`

## 1.8.0 - 2025-03-10
Added OIDC auth audience configuration for developers
Tapipy is now using `tapipy==1.8.0`

## 1.7.0 - 2024-10-22
Tapipy is now using `tapipy==1.7.0`

## 1.6.0 - 2024-02-05
Tapipy is now using `tapipy==1.6.0`

## 1.5.0 - 2023-12-05
Fixed `ERROR: request_thread_local missing token_claims! attrs: ['__class__', .....]` logs. Was not an error.
Pruned some logs.

## 1.4.1 - 2023-10-04
Updating tapipy to 1.4.1 from 1.4.0

## 1.4.0 - 2023-06-12
TapisService now using `tapipy==1.4.0`. This version overhauls the spec backend previously used for quick imports.
Spec is now read as a dictionary so small changes were implemented to change from attr notation to dict notation.
Newest openapi-spec library enforces validated object output as frozen, we override that in `utils.py` to keep
service code working as is.
We pin `sqlalchemy==1.4.48` as otherwise sqlalchemy attempts to download to 2+ which breaks tapisflask.

## 1.3.0 - 2023-03-01
`request_thread_local.request_username` is now set. Previously, `request_thread_local.username` was set equal to the token
claims `username` field, and `request_thread_local.x_tapis_user` was set equal to the `_x_tapis_user` incoming headers
that service accounts are allowed to set in order to run as other users. This meant that it was up to the services to
negotiate which username variable to use. `x_tapis_user` in that case gets ignored as only service accounts use it. From
now on services should make use of `request_username` to get either the regular token username, or if provided, the
username a service account is making a request on behalf of.
To note, this is secure. The possible issue would be if we had primary site, A, and associate site, B. There could be a
scenario where a service from B could try and run as another user on A. This behaviour is forbidden by 
`tapisservice.auth.service_token_checks()`. This restricts associate sites from cross site service requests. Only the
primary site is allowed that permission.

## 1.2.6 - 2022-10-28
Fix, one tenants section was attempting to call Tapis with resource_set=local.
Adding dev_request_url conf to divert request with said url to dev tenant.

## 1.2.5 - 2022-06-08
Fix, had lost decode algorithms code and FastAPI g initialization in init.

## 1.2.4 - 2022-06-08
tapisservice now sets tenants as a dictionary of tenant_id: tenant_obj key-pairs to match Tapipy's implementation.

## 1.2.3 - 2022-06-07
Tests now rely on a seperate requirements file instead of using fastapi's.
Flask and Fastapi now rely on PyPi version of tapisservice.
Tests rely on local tapisservice.

## 1.2.2 - 2022-05-31
Fixed issue with core_validate_request_token() that was preventing validate_request_token from working for flask services.

## 1.2.1 - 2022-05-20
Simplified dependencies, now works with Python 3.10.
Simplified Dockerfile-tests.

## 1.2.0 - 2022-05-19
Added fastapi functionality.
Added templates for fastapi base image.
Added testing from tapipy repo.
Added testing Dockerfile.

## 1.1.3 - 2022-05-19
Packaged tapisservice and released on PyPi.

## 1.1.0 - 2022-03-01
This is the initial release of the tapisservice python plugin package for the `tapisservice` library. 