EMACS ?= emacs
BATCH  = $(EMACS) -Q --batch -l test/test-init.el
SRCS   = lean4-snippets.el
MODES  = fork community nael
LEAN  ?= lean

.PHONY: all deps compile checkdoc lint test $(MODES:%=test-%) expected lean clean

all: compile checkdoc test

deps: .deps/.stamp
.deps/.stamp: test/install-deps.el
	$(BATCH) -l test/install-deps.el
	@touch $@

## Byte-compile with warnings treated as errors.
compile: deps
	$(BATCH) --eval '(setq byte-compile-error-on-warn t)' -f batch-byte-compile $(SRCS)

checkdoc:
	$(BATCH) -l test/checkdoc-batch.el $(SRCS)

lint: deps
	$(BATCH) --eval '(require (quote package-lint))' \
	  -f package-lint-batch-and-exit $(SRCS)

## The tests, with each Lean major mode.
test: $(MODES:%=test-%)
$(MODES:%=test-%): test-%: deps
	LEAN4_SNIPPETS_TEST_MODE=$* $(BATCH) -l test/lean4-snippets-test.el -f ert-run-tests-batch-and-exit

## Record what the snippets expand to, after changing one.
expected: deps
	$(BATCH) -l test/lean4-snippets-test.el -f lean4-snippets-test-record

## Check that Lean accepts what they expand to.  Files that need Mathlib are
## left out, unless LEAN runs where Mathlib is, as in
##   make lean MATHLIB=~/mathlib4
lean:
	test/lean.sh "$(LEAN)" "$(MATHLIB)"

clean:
	rm -f *.elc
