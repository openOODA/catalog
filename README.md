# `catalog` · [CLI]

Cryptographically signed package index and `@group` profile registry for the openOODA ecosystem.

## Scope & Boundary
- **OWNS**: Signed package `index`, `index.sig`, `groups.oot`, `promotion.oot`, `SHA256SUMS`, and `verify`/`sync` CLI.
- **DELEGATES**: `ooda-standard` (file I/O, SHA-256 verification, and CLI feedback).
- **BOUNDARY**: `standalone-binary` (requires `FsRead` and `FsWrite` to audit and synchronize catalog descriptors).

## Quickstart
```sh
ooda-package install catalog        # ADR-005 minisign verified (catalog/registry.pub)
catalog verify
catalog sync
catalog --help
```

## Verify, Targets & Security
```sh
make verify && make build && make test && make det
```
- **Targets**: `openooda,linux` (`linux` static `0 NEEDED`/`0 INTERP`; `openooda`)
- **Capabilities (`CapReg64`)**: `FsRead,FsWrite` · **Purity**: `pure .oo` (`x86_64-openooda`)
- **Manifest**: [`ooda.pkg`](ooda.pkg) · **Docs**: [`AGENTS.md`](AGENTS.md)
- **Links**: [openooda.org](https://openooda.org) · [Issues](https://github.com/openOODA/openOODA/issues) · [LICENSE](LICENSE)
