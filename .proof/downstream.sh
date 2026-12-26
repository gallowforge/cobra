#!/usr/bin/env bash
# downstream.sh <cobra main tree> <cobra fix tree> <work dir> <out dir>
# For every project in downstream.list: clone the release tag, then twice
# (cobra replaced by main, cobra replaced by the fix): build the tool, run
# "--help" to a file and to /dev/full, and run the listed test packages.
set -u
base="$1"; fix="$2"; work="$3"; out="$4"
here="$(cd "$(dirname "$0")" && pwd)"
mkdir -p "$work/bin" "$out"
export GOFLAGS=-mod=mod
T="$(mktemp -d)"
printf 'tool\tsource\tcobra\tSetHelpFunc files\tcontrol exit\tcontrol bytes\t/dev/full exit\t/dev/full stderr bytes\t/dev/full stderr (lines joined by ;;, first 300 characters)\n' > "$out/tools.tsv"
printf 'project\tcobra\tgo test exit\ttests passed\ttests failed\tpackages ok\tpackages failed\n' > "$out/tests.tsv"

while IFS=$'\t' read -r name repo ref main pkgs; do
  [ -n "$name" ] || continue
  src="$work/$name"
  if ! git clone -q --depth 1 --branch "$ref" "https://github.com/$repo" "$src" 2> "$out/$name.clone.err"; then
    printf '%s\t%s@%s\tclone failed\n' "$name" "$repo" "$ref" >> "$out/tools.tsv"
    continue
  fi
  sha="$(git -C "$src" rev-parse --short=12 HEAD)"
  custom="$(grep -rl --include='*.go' --exclude='*_test.go' --exclude-dir=vendor 'SetHelpFunc(' "$src" | wc -l | tr -d ' ')"
  for t in main fix; do
    tree="$base"; [ "$t" = fix ] && tree="$fix"
    ( cd "$src" && go mod edit -replace "github.com/spf13/cobra=$tree" )
    bin="$work/bin/$name-$t"
    if ( cd "$src" && go build -o "$bin" "$main" ) > "$out/$name-$t.build.log" 2>&1; then
      "$bin" --help > "$T/out" 2> "$T/cerr"; cec=$?
      "$bin" --help > /dev/full 2> "$T/err"; ec=$?
      printf '%s\t%s@%s (%s)\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$name" "$repo" "$ref" "$sha" "$t" "$custom" "$cec" "$(wc -c < "$T/out" | tr -d ' ')" "$ec" "$(wc -c < "$T/err" | tr -d ' ')" "$(tr '\n' '\001' < "$T/err" | sed 's/\x01$//; s/\x01/ ;; /g' | cut -c1-300)" >> "$out/tools.tsv"
    else
      printf '%s\t%s@%s (%s)\t%s\t%s\tbuild failed\n' "$name" "$repo" "$ref" "$sha" "$t" "$custom" >> "$out/tools.tsv"
    fi
    if [ "$pkgs" != "-" ]; then
      # shellcheck disable=SC2086
      ( cd "$src" && go test -count=1 -json $pkgs ) > "$out/$name-$t.test.json" 2> "$out/$name-$t.test.err"; tec=$?
      jq -R -r 'fromjson? | select(.Test != null and .Action == "pass") | .Package + " " + .Test' "$out/$name-$t.test.json" | sort -u > "$out/$name-$t.passed"
      jq -R -r 'fromjson? | select(.Test != null and .Action == "fail") | .Package + " " + .Test' "$out/$name-$t.test.json" | sort -u > "$out/$name-$t.failed"
      jq -R -r 'fromjson? | select(.Test == null and (.Action == "pass" or .Action == "fail")) | .Action + " " + .Package' "$out/$name-$t.test.json" | sort -u > "$out/$name-$t.packages"
      printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$name" "$t" "$tec" "$(wc -l < "$out/$name-$t.passed" | tr -d ' ')" "$(wc -l < "$out/$name-$t.failed" | tr -d ' ')" "$(grep -c '^pass ' "$out/$name-$t.packages" || true)" "$(grep -c '^fail ' "$out/$name-$t.packages" || true)" >> "$out/tests.tsv"
      gzip -f "$out/$name-$t.test.json"
    fi
  done
  if [ "$pkgs" != "-" ]; then
    if diff "$out/$name-main.failed" "$out/$name-fix.failed" > "$out/$name.failed.diff" && diff "$out/$name-main.passed" "$out/$name-fix.passed" > "$out/$name.passed.diff"; then
      echo "$name: same tests pass and fail with main and with the fix" >> "$out/tests-compare.txt"
    else
      echo "$name: DIFFERENT test results with main and with the fix" >> "$out/tests-compare.txt"
    fi
  fi
done < "$here/downstream.list"
