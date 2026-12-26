#!/usr/bin/env bash
# unit-summary.sh <dir with base.log tests-only.log fix.log and *.exit>
# Prints one line per tree and checks the result by test name.
set -u
d="$1"
bad=0
count() { grep -c "$1" "$2" || true; }
for t in base tests-only fix; do
  echo "$t: exit $(cat "$d/$t.exit"), top-level tests passed $(count '^--- PASS' "$d/$t.log"), failed $(count '^--- FAIL' "$d/$t.log"), skipped $(count '^--- SKIP' "$d/$t.log")"
  grep -E '^(ok|FAIL|\?)[[:space:]]' "$d/$t.log" | sed 's/^/    /'
  grep -E '^[[:space:]]*--- FAIL' "$d/$t.log" | sed 's/^/    /'
done
grep -E '^--- FAIL' "$d/tests-only.log" | sed -E 's/^--- FAIL: ([^ ]+).*/\1/' | sort > "$d/tests-only.failed"
printf '%s\n' TestHelpReturnsWriteError TestHelpWriteError TestUsageWriteError TestUsageWriteErrorReturnedByExecute | sort > "$d/expected.failed"
[ "$(cat "$d/base.exit")" = 0 ] || { echo "UNEXPECTED: base does not pass"; bad=1; }
[ "$(cat "$d/fix.exit")" = 0 ] || { echo "UNEXPECTED: fix does not pass"; bad=1; }
[ "$(cat "$d/tests-only.exit")" != 0 ] || { echo "UNEXPECTED: new tests pass without the fix"; bad=1; }
diff "$d/expected.failed" "$d/tests-only.failed" || { echo "UNEXPECTED: other tests fail without the fix"; bad=1; }
for n in TestHelpFuncWriteErrorNotReturned TestVersionFlagWriteError; do
  grep -q "^--- PASS: $n " "$d/tests-only.log" || { echo "UNEXPECTED: $n does not pass without the fix"; bad=1; }
  grep -q "^--- PASS: $n " "$d/fix.log" || { echo "UNEXPECTED: $n does not pass with the fix"; bad=1; }
done
b=$(count '^--- PASS' "$d/base.log"); f=$(count '^--- PASS' "$d/fix.log")
[ $((b + 6)) = "$f" ] || { echo "UNEXPECTED: base passes $b top-level tests, fix $f (expected $b + 6)"; bad=1; }
exit $bad
