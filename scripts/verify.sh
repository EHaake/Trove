#!/bin/zsh
# The constitution's verification command (CLAUDE.md, "Verification").
#
# Builds the app and runs the tests on the simulator, then prints a short
# summary instead of the raw log: compile errors, test failures, the
# count lines, and the last 40 non-CloudKit lines. Every verification —
# implementer, reviewer, orchestrator — goes through this and nothing
# more verbose.
#
#   scripts/verify.sh            # build + the unit suite (TroveTests)
#   scripts/verify.sh ui         # build + the UI suite (TroveUITests)
#   scripts/verify.sh all        # build + both
#   scripts/verify.sh MoneyEntryTests SaleCopyTests   # only these unit suites,
#                                 # each a suite's or a test file's name
#   scripts/verify.sh TroveUITests/TroveUITests/testAppLaunches   # one UI test
#   scripts/verify.sh -only-testing:TroveTests/SuiteStructName   # the long form
#
# Suite-level selectors only: a per-function `-only-testing:` selector
# matches zero tests and still reports success.

set -o pipefail

# Simulator device id. Re-list with:
#   xcrun simctl list devices available
# and pick the newest iOS runtime's iPhone Pro (ids change when a runtime
# is replaced). The person asked for iOS 27 (2026-09-15); the iPhone 17 Pro
# on iOS 26.5 (327655AC-B108-4140-AEF8-F5A0248BBA3E) also passes both suites.
#
# TROVE_DESTINATION, when set, replaces it for that one run, in xcodebuild's
# own form: TROVE_DESTINATION='platform=iOS Simulator,id=<id>' scripts/verify.sh ui
DEFAULT_DESTINATION='platform=iOS Simulator,id=C5329D37-9D5E-4306-8D42-011498B1D97E'  # iPhone 18 Pro, iOS 27.0
DESTINATION="${TROVE_DESTINATION:-$DEFAULT_DESTINATION}"
case "${1:-unit}" in
  unit) SELECTOR=(-only-testing:TroveTests) ;;
  ui)   SELECTOR=(-only-testing:TroveUITests) ;;
  all)  SELECTOR=() ;;
  *)    # what a task touched, one or more
    SELECTOR=()
    for name in "$@"; do
      case "$name" in
        -only-testing:*) SELECTOR+=("$name") ;;
        */*)      SELECTOR+=("-only-testing:$name") ;;
        [A-Z]*)
          # A test file's name means every suite in it. A name that matches
          # nothing stops here: it would run nothing and look green beside
          # one that matches.
          if [[ -f "TroveTests/$name.swift" ]]; then
            # Not every suite says @Suite: one can be a plain type with tests.
            suites=($(awk '
              /^(@[A-Za-z]+(\([^)]*\))? )*(final )?(struct|class|enum|actor) [A-Za-z0-9_]+/ {
                match($0, /(struct|class|enum|actor) [A-Za-z0-9_]+/); split(substr($0, RSTART, RLENGTH), w, " "); type = w[2] }
              /^extension / { type = $2 }
              type && /^ *@Test/ && !seen[type]++ { print type }' "TroveTests/$name.swift"))
          else
            suites=($(grep -rhoE "^(final )?(struct|class|enum|actor) $name\\b" TroveTests | awk '{print $NF}'))
          fi
          (( ${#suites} )) || { echo "no suite or test file named $name in TroveTests" >&2; exit 2; }
          for suite in $suites; do SELECTOR+=("-only-testing:TroveTests/$suite"); done ;;
        *) echo "usage: scripts/verify.sh [unit | ui | all | <suite>… | <target>/<suite>…]" >&2; exit 2 ;;
      esac
    done ;;
esac

(( ${#SELECTOR} )) && echo "## running ${SELECTOR[@]#-only-testing:}"
LOG="$(mktemp -t trove-verify)"
xcodebuild test -scheme Trove -destination "$DESTINATION" "${SELECTOR[@]}" > "$LOG" 2>&1
STATUS=$?

echo "## errors"
grep -E '\.swift:[0-9]+:[0-9]+: error:|^error:|xcodebuild: error:|\*\* BUILD FAILED \*\*' "$LOG" | sort -u | head -n 20
echo "## failures"
grep '✘' "$LOG" | sed 's/^[[:space:]\xe2\x80\x8b]*//' | sort -u | head -n 20
echo "## counts"
grep -E 'Test run with [0-9]+ tests?|Executed [1-9][0-9]* tests?|\*\* (TEST|BUILD) (SUCCEEDED|FAILED) \*\*' "$LOG" | sort -u
echo "## tail"
grep -vE '◇ |✔ Test |CloudKit|NSURLError|LocalDataTask|^\), _NSURL|IDETestOperationsObserverDebug|Recovery encountered|^[[:space:]]*$' "$LOG" | tail -n 40
# Swift Testing writes "1 test" and "2 tests", so the plural is optional —
# a one-test suite selector used to trip this guard and report a false red.
# The zero case is unchanged: "0 tests" still matches neither alternative.
if ! grep -qE 'Test run with [1-9][0-9]* tests?|Executed [1-9][0-9]* tests?' "$LOG"; then
  echo "## NO TEST COUNT — zero tests ran (bad selector?); treating as failure"
  STATUS=1
fi
echo "## exit=$STATUS (log: $LOG)"
exit $STATUS
