#!/usr/bin/env bats
# The app manifests: the matching logic, and the files as committed.

load test_helper

setup() { setup_sandbox; }

@test "the manifest logic passes its unit tests" {
    command -v python3 >/dev/null || skip "python3 not installed"
    run -0 python3 -I "$ROOT/tests/manifests_test.py" "$REPO/$MANIFESTS_PY" "$REPO"
}
