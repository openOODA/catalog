OODA_COMPILER ?= $(HOME)/.openooda/bin/ooda-compiler
OODA_SIGN ?= $(HOME)/.openooda/bin/ooda-sign
export OODA_COMPILER OODA_SIGN
CBOM_OUT ?= dist/catalog-cbom.oot
OODA_READDIR ?= $(HOME)/.openooda:$(CURDIR):/usr:/lib:/lib64
OODA_WRITEDIR ?= $(CURDIR)
TMPDIR := $(CURDIR)/.ooda-cache/tmp
export TMPDIR
OO_LIST_AMBIENT_QUOTA ?= 8589934592
BIN := bin/catalog
TESTBIN := bin/test_functional
TESTBIN2 := bin/test_refusal
REPO_NAME := catalog
VER := $(strip $(file < VERSION))
SRC := $(shell find . -name '*.oo' -not -path './.git/*' -not -path './bin/*' -not -path './dist/*' -not -path './.ooda-cache/*' | sort)

OODA_RUNTIME_ROOT ?= $(HOME)/.openooda/bin
export OODA_RUNTIME_ROOT
OODA_STANDARD_ROOT ?= $(HOME)/.openooda/ooda-standard
export OODA_STANDARD_ROOT
ENV := TMPDIR=$(TMPDIR) OODA_LOCAL_ONLY=1 OO_LIST_AMBIENT_QUOTA=$(OO_LIST_AMBIENT_QUOTA) OO_LINT_ROOTS=$(CURDIR) OODA_COMPILER=$(OODA_COMPILER) OODA_FS_READDIR=$(OODA_READDIR) OODA_FS_WRITEDIR=$(OODA_WRITEDIR) OODA_RUNTIME_ROOT=$(OODA_RUNTIME_ROOT) OODA_STANDARD_ROOT=$(OODA_STANDARD_ROOT)

.PHONY: all build verify test det check sync cbom verify-cbom line-cap file-law academy density vocab shape link-law lint-oo-size clean

all: build verify test det

build: $(BIN)

$(BIN): $(SRC)
	@mkdir -p bin .ooda-cache/tmp
	$(ENV) $(OODA_COMPILER) build --forbid-recursion --target x86_64-linux cli/main.oo -o $(BIN)
	@chmod +x $(BIN)
	@echo "built $(BIN)"


line-cap:
	@violations=0; \
	for f in $$(find . -name "*.oo" -o -name "*.oot" | grep -v "/.git/" | grep -v "/bin/" | grep -v "/dist/" | grep -v "/.ooda-cache/"); do \
		n=$$(wc -l < "$$f"); \
		if [ $$n -gt 256 ]; then \
			echo "VIOLATION: $$f = $$n lines (exceeds 256)"; violations=$$((violations+1)); \
		fi; \
		code=$$(grep -vE '^[[:space:]]*(//.*)?$$' "$$f" | grep -cvE '^[[:space:]]*import[[:space:]]+"'); \
		if [ "$$code" = "0" ]; then continue; fi; \
		if [ $$n -lt 16 ]; then \
			echo "VIOLATION: $$f = $$n lines (under 16-line floor, not a shim)"; violations=$$((violations+1)); \
		fi; \
	done; \
	if [ $$violations -gt 0 ]; then echo "FAIL: $$violations files violate the Page Rule"; exit 1; fi; \
	echo "PASS: Page Rule sizing (16-256 lines, shims exempt from floor) holds"

file-law:
	@forbidden="py js ts rb pl json yaml toml"; \
	violations=0; \
	for ext in $$forbidden; do \
		found=$$(find . -name "*.$$ext" -not -path "./.git/*" -not -path "./bin/*" -not -path "./dist/*" -not -path "./.ooda-cache/*" 2>/dev/null | head -3); \
		if [ -n "$$found" ]; then \
			echo "VIOLATION: .$$ext forbidden:"; echo "$$found"; violations=$$((violations+1)); \
		fi; \
	done; \
	if [ $$violations -gt 0 ]; then echo "FAIL: file-law violations"; exit 1; fi; \
	echo "PASS: file law holds"

academy:
	@failures=0; \
	for f in $$(find . -name "*.oo" -not -path "./.git/*" -not -path "./bin/*" -not -path "./dist/*" -not -path "./.ooda-cache/*"); do \
		header=$$(head -7 "$$f"); \
		missing=""; \
		echo "$$header" | grep -q "^// # "        || missing="$$missing title"; \
		echo "$$header" | grep -q "^// Logline:"  || missing="$$missing logline"; \
		echo "$$header" | grep -q "^// Setup:"    || missing="$$missing setup"; \
		echo "$$header" | grep -q "^// Beats:"    || missing="$$missing beats"; \
		if [ -n "$$missing" ]; then \
			echo "FAIL: $$f missing Academy element(s):$$missing"; failures=$$((failures+1)); \
		fi; \
	done; \
	if [ $$failures -gt 0 ]; then echo "FAIL: $$failures academy header violations"; exit 1; fi; \
	echo "PASS: academy headers hold"

density:
	@violations=0; \
	for d in $$(find . -type d -not -path "./.git*" -not -path "./bin*" -not -path "./dist*" -not -path "./.ooda-cache*"); do \
		n=$$(ls "$$d"/*.oo "$$d"/*.oot 2>/dev/null | grep -v '\*' | wc -l); \
		if [ $$n -gt 8 ]; then \
			echo "VIOLATION: $$d holds $$n pages (exceeds 8)"; violations=$$((violations+1)); \
		fi; \
	done; \
	if [ $$violations -gt 0 ]; then echo "FAIL: $$violations directories exceed density bound"; exit 1; fi; \
	echo "PASS: directory density (<= 8 pages per directory) holds"

vocab:
	@if grep -riE "sovereign|Pillar [0-9]|moonshot|dogfight|bootstrap|Stage [0-9]" --include="*.oo" --include="*.oot" . ; then \
		echo "FAIL: banned vocabulary found"; exit 1; \
	fi; \
	echo "PASS: vocabulary check holds"

shape:
	@mkdir -p .ooda-cache/tmp; : > .ooda-cache/shape.now; \
	for f in $$(find . -name "*.oo" -not -path "./.git/*" -not -path "./dist/*" -not -path "./.ooda-cache/*" -not -path "./bin/*"); do \
		awk '/^[[:space:]]*(pub[[:space:]]+)?fn[[:space:]]/ { if (started) { len = NR - start; if (len > 64) print "FNLEN|$$f|" fn "|" len } started = 1; start = NR; if ($$1 == "pub") fn = $$3; else fn = $$2; gsub(/\(.*/, "", fn) } END { if (started) { len = NR - start + 1; if (len > 64) print "FNLEN|$$f|" fn "|" len } }' "$$f" >> .ooda-cache/shape.now; \
		n=$$(grep -E "^[[:space:]]*(pub[[:space:]]+)?fn " "$$f" | wc -l); \
		if [ "$$n" -gt 8 ]; then echo "SHAPE|$$f|-|$$n" >> .ooda-cache/shape.now; fi; \
	done; \
	violations=0; \
	while IFS='|' read -r kind path name value; do \
		[ -z "$$kind" ] && continue; \
		echo "VIOLATION: shape law $$kind|$$path|$$name|$$value"; violations=$$((violations+1)); \
	done < .ooda-cache/shape.now; \
	rm -f .ooda-cache/shape.now; \
	if [ $$violations -gt 0 ]; then echo "FAIL: $$violations shape violations"; exit 1; fi; \
	echo "PASS: shape law holds (<=8 fns/page, <=64 lines/fn)"

link-law:
	@violations=0; \
	for f in $$(find . -type l -not -path "./.git/*" 2>/dev/null); do \
		echo "VIOLATION: symbolic link $$f"; violations=$$((violations+1)); \
	done; \
	for f in $$(find . -type f -links +1 -not -path "./.git/*" 2>/dev/null); do \
		echo "VIOLATION: hard link $$f"; violations=$$((violations+1)); \
	done; \
	if grep -qE '(^|[^a-zA-Z_-])ln[ ]-s' Makefile; then \
		echo "VIOLATION: the Makefile creates a symbolic link"; violations=$$((violations+1)); \
	fi; \
	for f in $$(find bin -maxdepth 1 -type f 2>/dev/null); do \
		if [ ! -L "$$f" ] && [ "$$(stat -c '%h' "$$f")" != "1" ]; then \
			echo "VIOLATION: $$f is not a standalone binary"; violations=$$((violations+1)); \
		fi; \
	done; \
	if [ $$violations -gt 0 ]; then echo "FAIL: $$violations link law violations"; exit 1; fi; \
	echo "PASS: link law holds (no symbolic link, no hard link, standalone binaries)"

lint-oo-size:
	@violations=0; \
	pages() { find . \( -name '*.oo' -o -name '*.oot' \) -not -path './.git/*' -not -path './bin/*' -not -path './dist/*' -not -path './.ooda-cache/*'; }; \
	v=0; for f in $$(pages); do \
		n=$$(wc -l < "$$f"); \
		if [ $$n -gt 256 ]; then echo "VIOLATION: line law $$f = $$n lines"; v=$$((v+1)); fi; \
		code=$$(grep -vE '^[[:space:]]*(//.*)?$$' "$$f" | grep -cvE '^[[:space:]]*import[[:space:]]+"'); \
		if [ "$$code" != "0" ] && [ $$n -lt 16 ]; then echo "VIOLATION: line law $$f under 16-line floor"; v=$$((v+1)); fi; \
	done; \
	if [ $$v -gt 0 ]; then violations=$$((violations+v)); else echo "PASS: page lines (16..256, shims exempt)"; fi; \
	v=0; for f in $$(pages); do \
		nf=$$(grep -E '^[[:space:]]*(pub[[:space:]]+)?fn ' "$$f" | wc -l); \
		if [ "$$nf" -gt 8 ]; then echo "VIOLATION: fn count $$f = $$nf (exceeds 8)"; v=$$((v+1)); fi; \
		awk '/^[[:space:]]*(pub[[:space:]]+)?fn[[:space:]]/ { if (started && NR - start > 64) { printf "VIOLATION: fn length %s %d lines\n", FILENAME, NR - start; bad = 1 } started = 1; start = NR } END { if (started && NR - start + 1 > 64) { printf "VIOLATION: fn length %s %d lines\n", FILENAME, NR - start + 1; bad = 1 } exit bad ? 1 : 0 }' "$$f" || v=$$((v+1)); \
	done; \
	if [ $$v -gt 0 ]; then violations=$$((violations+v)); else echo "PASS: function law (<= 8 fns/page, <= 64 lines/fn)"; fi; \
	v=0; for d in $$(pages | xargs -n1 dirname | sort -u); do \
		n=$$(ls "$$d"/*.oo "$$d"/*.oot 2>/dev/null | grep -v '\*' | wc -l); \
		if [ $$n -gt 8 ]; then echo "VIOLATION: density $$d = $$n pages"; v=$$((v+1)); fi; \
	done; \
	if [ $$v -gt 0 ]; then violations=$$((violations+v)); else echo "PASS: directory density (<= 8 pages per directory)"; fi; \
	if [ $$violations -gt 0 ]; then echo "FAIL: $$violations lint-oo-size violations"; exit 1; fi; \
	echo "PASS: lint-oo-size holds the Page Rule over the tree"

check:
	@for f in $$(find . -name "*.oo" -not -path "./.git/*" -not -path "./bin/*" -not -path "./dist/*" -not -path "./.ooda-cache/*"); do \
		$(ENV) $(OODA_COMPILER) check "$$f" > /dev/null || exit 1; \
	done; \
	echo "PASS: ooda-compiler check holds on all .oo files"

verify: line-cap file-law academy density vocab shape link-law lint-oo-size check $(BIN)
	@PATH=/nonexistent $(ENV) ./$(BIN) verify . | tee .ooda-cache/verify.out | grep -q "PASS: catalog verify" && echo "PASS: catalog verify ."

sync: $(BIN)
	@test -n "$(MINISIGN_KEY)" || { echo "FAIL: set MINISIGN_KEY=/path/to/openooda-registry.key"; exit 1; }
	@$(ENV) ./$(BIN) sync . --key "$(MINISIGN_KEY)" && echo "PASS: catalog sync ."

cbom:
	@mkdir -p dist .ooda-cache/tmp
	@test -n "$(CBOM_SK)" && test -n "$(CBOM_SK2)" || { echo "FAIL: set CBOM_SK and CBOM_SK2 (Cat-5 ML-DSA-87 + SLH-DSA-256f)"; exit 1; }
	@$(ENV) $(OODA_SIGN) cbom generate . --sums SHA256SUMS -o $(CBOM_OUT) --sk "$(CBOM_SK)" --sk2 "$(CBOM_SK2)"
	@echo "PASS: generated signed SPDX-2.3 + CBOM $(CBOM_OUT) + $(CBOM_OUT).cosig"

verify-cbom:
	@test -n "$(CBOM_PK)" && test -n "$(CBOM_PK2)" || { echo "FAIL: set CBOM_PK and CBOM_PK2"; exit 1; }
	@$(ENV) $(OODA_SIGN) cbom verify $(CBOM_OUT) --pk "$(CBOM_PK)" --pk2 "$(CBOM_PK2)" --sig-file $(CBOM_OUT).cosig
	@echo "PASS: verified signed SPDX-2.3 + CBOM $(CBOM_OUT)"

test: $(BIN)
	@mkdir -p .ooda-cache/tmp
	@$(ENV) $(OODA_COMPILER) build --forbid-recursion --no-cache --target x86_64-linux tests/test_functional.oo -o $(TESTBIN) > /dev/null
	@$(ENV) $(OODA_COMPILER) build --forbid-recursion --no-cache --target x86_64-linux tests/test_refusal.oo -o $(TESTBIN2) > /dev/null
	@OODA_LEAK_CHECK=1 PATH=/nonexistent $(ENV) ./$(TESTBIN) | grep -q "PASS: functional" && echo "PASS: functional suite under PATH=/nonexistent + OODA_LEAK_CHECK=1"
	@OODA_LEAK_CHECK=1 PATH=/nonexistent $(ENV) ./$(TESTBIN2) | grep -q "PASS: refusal" && echo "PASS: refusal suite under PATH=/nonexistent + OODA_LEAK_CHECK=1"
	@PATH=/nonexistent $(ENV) ./$(BIN) verify . | grep -q "PASS: catalog verify (68 packages)" && echo "PASS: catalog verify ."
	@rc=0; PATH=/nonexistent $(ENV) ./$(BIN) verify /nonexistent_refuse > /dev/null 2>&1 || rc=$$?; [ "$$rc" != "0" ] && echo "PASS: verify missing root refused"
	@rc=0; PATH=/nonexistent $(ENV) ./$(BIN) sync . > /dev/null 2>&1 || rc=$$?; [ "$$rc" != "0" ] && echo "PASS: sync without --key refused"
	@rc=0; PATH=/nonexistent $(ENV) ./$(BIN) bogusverb > /dev/null 2>&1 || rc=$$?; [ "$$rc" = "2" ] && echo "PASS: unknown verb refuses with exit 2"
	@PATH=/nonexistent $(ENV) ./$(BIN) --help | grep -q "$(REPO_NAME) $(VER)" && echo "PASS: --help"
	@PATH=/nonexistent $(ENV) ./$(BIN) about | grep -q "Binary       : catalog" && echo "PASS: about"
	@PATH=/nonexistent $(ENV) ./$(BIN) about | grep -q "Organization : openOODA" && echo "PASS: about org"
	@PATH=/nonexistent $(ENV) ./$(BIN) about --json | grep -q '"name":"catalog"' && echo "PASS: about --json"
	@PATH=/nonexistent $(ENV) ./$(BIN) about --card=OOCARD1 | grep -q "^OOCARD1$$" && echo "PASS: about --card=OOCARD1"
	@PATH=/nonexistent $(ENV) ./$(BIN) about --card OOCARD1 | grep -q "^OOCARD1$$" && echo "PASS: about --card OOCARD1"
	@PATH=/nonexistent $(ENV) ./$(BIN) about --card --json | grep -q '"schema":"OOCARD1"' && echo "PASS: about --card --json"
	@rc=0; PATH=/nonexistent $(ENV) ./$(BIN) about --card BOGUS > /dev/null 2>&1 || rc=$$?; [ "$$rc" = "2" ] && echo "PASS: about --card BOGUS refuses with exit 2"
	@rc=0; PATH=/nonexistent $(ENV) ./$(BIN) about --card= > /dev/null 2>&1 || rc=$$?; [ "$$rc" = "2" ] && echo "PASS: about --card= refuses with exit 2"
	@rc=0; PATH=/nonexistent $(ENV) ./$(BIN) about --unknown-flag > /dev/null 2>&1 || rc=$$?; [ "$$rc" = "2" ] && echo "PASS: about --unknown-flag refuses with exit 2"
	@PATH=/nonexistent $(ENV) ./$(BIN) theme ooda-dark | grep -q "catalog" && echo "PASS: theme ooda-dark"
	@rc=0; PATH=/nonexistent $(ENV) ./$(BIN) theme nosuchtheme > /dev/null 2>&1 || rc=$$?; [ "$$rc" = "2" ] && echo "PASS: unknown theme refuses with exit 2"
	@rm -rf .ooda-cache/cbom-test && mkdir -p .ooda-cache/cbom-test
	@$(ENV) $(OODA_SIGN) dual-keygen --seed 0102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f20 --seed2 101112131415161718191a1b1c1d1e1f202122232425262728292a2b2c2d2e2f303132333435363738393a3b3c3d3e3f404142434445464748494a4b4c4d4e4f505152535455565758595a5b5c5d5e5f606162636465666768696a6b6c6d6e6f -o .ooda-cache/cbom-test/k > /dev/null
	@$(ENV) $(OODA_SIGN) cbom generate . --sums SHA256SUMS -o .ooda-cache/cbom-test/catalog-cbom.oot --sk .ooda-cache/cbom-test/k.mldsa87.sk --sk2 .ooda-cache/cbom-test/k.slh256f.sk > /dev/null
	@$(ENV) $(OODA_SIGN) cbom verify .ooda-cache/cbom-test/catalog-cbom.oot --pk .ooda-cache/cbom-test/k.mldsa87.pk --pk2 .ooda-cache/cbom-test/k.slh256f.pk --sig-file .ooda-cache/cbom-test/catalog-cbom.oot.cosig | grep -q "cbom verify OK" && echo "PASS: Cat-5 signed SPDX-2.3 + CBOM roundtrip"
	@sed 's/SPDX-2.3/SPDX-9.9/' .ooda-cache/cbom-test/catalog-cbom.oot > .ooda-cache/cbom-test/tampered.oot
	@rc=0; $(ENV) $(OODA_SIGN) cbom verify .ooda-cache/cbom-test/tampered.oot --pk .ooda-cache/cbom-test/k.mldsa87.pk --pk2 .ooda-cache/cbom-test/k.slh256f.pk --sig-file .ooda-cache/cbom-test/catalog-cbom.oot.cosig > /dev/null 2>&1 || rc=$$?; [ "$$rc" != "0" ] && echo "PASS: tampered SPDX-2.3 + CBOM refused"
	@rm -rf .ooda-cache/cbom-test
	@echo "ALL TESTS PASSED"


det: $(BIN)
	@$(ENV) $(OODA_COMPILER) build --forbid-recursion --deterministic --target x86_64-linux cli/main.oo -o .ooda-cache/det_a > /dev/null
	@$(ENV) $(OODA_COMPILER) build --forbid-recursion --deterministic --target x86_64-linux cli/main.oo -o .ooda-cache/det_b > /dev/null
	@cmp -s .ooda-cache/det_a .ooda-cache/det_b && sha256sum .ooda-cache/det_a && echo "PASS: deterministic build --deterministic (byte-identical)" || (echo "FAIL: nondeterministic build"; exit 1)

clean:
	@rm -rf bin .ooda-cache
