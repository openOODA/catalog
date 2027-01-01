# catalog (openOODA) — Signed Package Index & Group Profiles

Canonical signed registry of the openOODA 69-package set in the openOODA-private
org (`@core` 16, `@system` 29, `@apps` 18, `@games` 6), queried by
[`ooda-package`](https://github.com/openOODA-private/ooda-package) resolve/install
and mirrored onto the `openOODA/install@hub` release. `catalog` is an
index/profile/manifest repository — it signs *package descriptors*, never
package implementations. Real package source lives in the per-org sibling
repos (`$OODA_POLYROOT/openOODA-private/<pkg>`); this tree holds only the registry
surface that binds them.

## Exact Boundary

`catalog` owns exactly these 17 root entries, and nothing else:

- `AGENTS.md`, `README.md`, `LICENSE`, `Makefile`, `VERSION`, `ooda.pkg`, `anchor.oo` — repo surface.
- `index` — one `name|version|caps|deps|sha256[|targets]` row per active package (69 rows).
- `index.sig` — minisign Ed25519 signature over `index` (verified against `registry.pub`).
- `SHA256SUMS.sig` — minisign Ed25519 signature over `SHA256SUMS` (verified against `registry.pub`).
- `registry.pub` — registry verification public key (minisign).
- `groups.oot` — `@group` selection profiles (`@core @system @apps @games @desktop @workstation @all`).
- `SHA256SUMS` — master checksums mirrored from the published `install@hub` release assets.
- `promotion.oot` — stable channel promotion ledger for hub releases.
- `layers/` — exactly 4 layer dirs (`core/`, `system/`, `apps/`, `games/`), `<pkg>/{manifest,<pkg>.oo}` per package.
- `cli/main.oo`, `cli/about.oo`, `cli/sync.oo` — the `catalog` binary (`verify`, `sync`, `theme`, `about`).
- `core/cat_manifest.oo`, `core/cat_index.oo`, `core/cat_groups.oo`, `core/cat_sums.oo`, `core/cat_targets.oo`, `core/sign/{blake2b,minisign,minisign_sign}.oo` — manifest/index/groups/sums conformance checkers and Ed25519 minisign verification/signing.
- `tests/` — the lean 2-file suite (`test_functional.oo`, `test_refusal.oo`).

Out of scope: package implementations, upstream `dist/` binaries, release
staging (`$OODA_POLYROOT/openOODA/install/publish-hub.sh` owns that), telemetry,
secrets, and any network/process authority.

## Invariants (Zero Trust — fail closed, byte-exact)

1. **Index <-> dirs bijection**: every `index` row resolves to one
Git: Commit & push to the configured `origin` remote (SSH :2222); weekly Tue 06:00 HST sync mirrors to GitHub.
