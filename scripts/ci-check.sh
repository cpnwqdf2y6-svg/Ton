#!/usr/bin/env bash
set -euo pipefail

# Ensure repository has a non-empty README with a top-level heading.
test -s README.md
rg -n '^#\s+.+$' README.md >/dev/null

# Compile the test script together with its sources and run the binary.
# (Plain `swift test.swift src.swift` is ambiguous about whether the extra
# files are compiled or passed as program arguments, so a silently skipped
# test still exits 0.)
run_swift_test() {
  local test_file="$1"
  shift
  local tmp
  tmp=$(mktemp -d)
  cp "$test_file" "$tmp/main.swift"
  swiftc -o "$tmp/run" "$@" "$tmp/main.swift"
  "$tmp/run"
  rm -rf "$tmp"
}

# Parser regression checks for Thai OCR weight slips.
run_swift_test scripts/test-pdf-weight-slip-parser.swift ThanyawitCustomer/PDFWeightSlipParser.swift

# WDATA import validator regression checks (pair conflict, normalization).
run_swift_test scripts/test-wdata-validator.swift ThanyawitCustomer/WDATARecord.swift ThanyawitCustomer/WDATAImportValidator.swift

echo "Repository structure checks passed."
