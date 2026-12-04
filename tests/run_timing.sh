#!/usr/bin/env bash
# Run the lockstep constant-time-compare proof in a pinned Python image (stdlib
# hmac). The side channel is modelled deterministically by counting comparisons,
# so the proof is not flaky.
set -uo pipefail

cd "$(dirname "$0")/.." || exit 1
docker run --rm -v "$PWD":/w -w /w python:3.12-slim python3 -I tests/test_lockstep.py
