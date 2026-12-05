#!/bin/bash
# Prerequisites
# 1. You need LLVM-COV tools:
# $ rustup component add llvm-tools-preview
# 2. and Rust wrappers for llvm-cov:
# $ cargo install cargo-binutils
# 3. The rust name demangler
# $ cargo install rustfilt
# 4. jq
# 5. genhtml
# $ sudo apt install lcov

set -euo pipefail

RUSTFLAGS="-C instrument-coverage"
RUSTUP_TOOLCHAIN=${RUSTUP_TOOLCHAIN:-stable}
DEST=tari_utilities
echo "Using ${RUSTUP_TOOLCHAIN} toolchain"
LLVM_PROFILE_FILE="./cov_raw/${DEST}-%m.profraw"

object_args=()
get_binaries() {
  local raw_files=()
  mapfile -t raw_files < <(
    RUSTFLAGS=$RUSTFLAGS cargo +${RUSTUP_TOOLCHAIN} test --all-features --tests --no-run --message-format=json \
      | jq -r "select(.profile.test == true) | .filenames[]" \
      | grep -v dSYM -
  )
  object_args=()
  for bin in "${raw_files[@]}"; do
    if [ -n "${bin}" ]; then
      object_args+=(-object "${bin}")
    fi
  done
}

get_binaries

echo "** Generating ..."
echo "${object_args[*]}"
# Remove old coverage files
rm -fr cov_raw coverage_report default*.profraw

RUSTFLAGS=$RUSTFLAGS LLVM_PROFILE_FILE=${LLVM_PROFILE_FILE} cargo +${RUSTUP_TOOLCHAIN} test --all-features --tests

cargo profdata -- \
  merge -sparse ./cov_raw/${DEST}-*.profraw -o ./cov_raw/${DEST}.profdata

cargo cov -- \
  export \
    --Xdemangler=rustfilt \
    --format=lcov \
    --show-branch-summary \
    --show-instantiation-summary \
    --show-region-summary \
    --ignore-filename-regex='\.cargo' \
    --ignore-filename-regex="rustc" \
    --ignore-filename-regex="\.git" \
    --instr-profile=cov_raw/${DEST}.profdata \
    "${object_args[@]}" \
    > cov_raw/${DEST}.lcov

cargo cov -- \
  show \
    --Xdemangler=rustfilt \
    --show-branch-summary \
    --show-instantiation-summary \
    --show-region-summary \
    --ignore-filename-regex='\.cargo' \
    --ignore-filename-regex="rustc" \
    --ignore-filename-regex="\.git" \
    --instr-profile=cov_raw/${DEST}.profdata \
    "${object_args[@]}" \
    > cov_raw/${DEST}.txt

if [ -z ${SKIP_HTML+x} ]; then
  genhtml -o coverage_report cov_raw/${DEST}.lcov
else
  echo "Skipping html generation"
fi
# open coverage_report/src/index.html
