#!/usr/bin/env bash
# e2e.sh <builds dir> <out.tsv>
# Runs the same commands with every build of the test program and writes one
# row per command: build, case, exit code, bytes on stderr, stderr (lines joined by " ;; ").
set -u
builds="$1"; out="$2"
T="$(mktemp -d)"; export T
: > "$out"

one() { # build, case name, command
  local b="$1" name="$2" cmd="$3" ec
  PROG="$builds/$b/prog" NOSIG="$builds/$b/prog-nosigpipe" CUSTOM="$builds/$b/prog-customhelp" SILENCE="$builds/$b/prog-silence" bash -c "$cmd" 2> "$T/err"; ec=$?
  printf '%s\t%s\t%s\t%s\t%s\n' "$b" "$name" "$ec" "$(wc -c < "$T/err" | tr -d ' ')" "$(tr '\n' '\001' < "$T/err" | sed 's/\x01$//; s/\x01/ ;; /g')" >> "$out"
}

for b in v1.8.1 v1.10.2 main fix alt; do
  one "$b" "control: --help > file"            '"$PROG" --help > "$T/out"; ec=$?; echo "file has $(wc -c < "$T/out") bytes" >&2; exit $ec'
  one "$b" "--help > /dev/full"                '"$PROG" --help > /dev/full'
  one "$b" "-h > /dev/full"                    '"$PROG" -h > /dev/full'
  one "$b" "sub --help > /dev/full"            '"$PROG" sub --help > /dev/full'
  one "$b" "help > /dev/full"                  '"$PROG" help > /dev/full'
  one "$b" "help sub > /dev/full"              '"$PROG" help sub > /dev/full'
  one "$b" "--help > file on a full filesystem" '"$PROG" --help > /mnt/small/out; ec=$?; echo "file has $(wc -c < /mnt/small/out) bytes" >&2; exit $ec'
  one "$b" "control: --version > file"         '"$PROG" --version > "$T/out"; ec=$?; echo "file has $(wc -c < "$T/out") bytes" >&2; exit $ec'
  one "$b" "--version > /dev/full"             '"$PROG" --version > /dev/full'
  one "$b" "control: no output > /dev/full"    '"$PROG" > /dev/full'
  one "$b" "unknown command, 2> /dev/full"     '"$PROG" nosuch 2> /dev/full'
  one "$b" "--help into a closed pipe"         '( sleep 0.5; "$PROG" --help ) | true; exit ${PIPESTATUS[0]}'
  one "$b" "--help into a closed pipe, SIGPIPE ignored" '( sleep 0.5; "$NOSIG" --help ) | true; exit ${PIPESTATUS[0]}'
  one "$b" "own help function: control: --help > file" '"$CUSTOM" --help > "$T/out"; ec=$?; echo "file has $(wc -c < "$T/out") bytes" >&2; exit $ec'
  one "$b" "own help function: --help > /dev/full" '"$CUSTOM" --help > /dev/full'
  one "$b" "prints the error itself (SilenceErrors): --help > /dev/full" '"$SILENCE" --help > /dev/full'
  one "$b" "help nosuch > /dev/full"           '"$PROG" help nosuch > /dev/full'
  one "$b" "help nosuch 2> /dev/full"          '"$PROG" help nosuch 2> /dev/full'
  one "$b" "help nosuch > /dev/null 2> /dev/full, stderr bytes not seen" '"$PROG" help nosuch > /dev/null 2> /dev/full'
  one "$b" "--help > file on a full ext4 filesystem" '"$PROG" --help > /mnt/ext4/out; ec=$?; sync; echo "file has $(wc -c < /mnt/ext4/out) bytes" >&2; exit $ec'
done
