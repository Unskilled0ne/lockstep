> **Moved.** This guard is now `lockstep` in [appsec-gates](https://github.com/Unskilled0ne/appsec-gates), alongside the other application-security guards and an AST scanner. This repository is archived.

# lockstep

**Secrets compared in constant time — a byte-at-a-time timing attack proven blocked both ways in CI.**

Comparing a secret — an API key, a MAC tag, a reset token — with `==` or a
hand-written loop stops at the **first** mismatching byte. The time taken leaks
how long a prefix the attacker guessed correctly, and a remote attacker recovers
the secret one byte at a time by measuring it. `lockstep` makes that side channel
**deterministic** — by counting the comparisons each comparator performs — so the
attack and its defeat can be proven in CI without flaky wall-clock timing.

```
# attacker sees only the comparator's op count (a stand-in for elapsed time)
recover(naive_equal)        ─► "4f1a9c"  == the secret        → RECOVERED (the risk)
recover(ct_equal_counted)    ─► not the secret                 → NO SIGNAL (blocked)
ct_equal_counted op count     ─► identical whether byte 0 or the last byte differs
ct_equal(secret, secret)      ─► True   ct_equal(secret, wrong) ─► False   → correct, constant-time
```

## How it works

[`lockstep.py`](lockstep.py):

- **`naive_equal(a, b)`** — early-exit loop returning `(equal, positions_examined)`.
  The op count equals the matching-prefix length + 1, which is exactly the timing
  signal. The test's `recover()` uses only that count (plus the observable
  success/failure) to rebuild the secret byte by byte.
- **`ct_equal_counted(a, b)`** — XOR-accumulate over every byte, returning a
  **fixed** op count (always the length), so the same attack gets no signal and
  fails.
- **`ct_equal(a, b)`** — the real primitive to use: `hmac.compare_digest`.

## Run it

Requires Docker.

```bash
bash tests/run_timing.sh
```

Expected tail:

```
 lockstep timing compare: 7 passed, 0 failed
```

## Layout

```
lockstep.py            ct_equal (hmac.compare_digest) + naive_equal (leaky) + ct_equal_counted (fixed-count)
tests/test_lockstep.py the two-way proof (op-count attack recovers the secret, then fails against constant time)
tests/run_timing.sh    runs it in a pinned Python image
.github/workflows/     CI: the timing proof + shellcheck
```

## Limits (what this does and does not prove)

- **The op count is a model of timing, not timing itself.** Real attacks measure
  nanoseconds over many samples; modelling the leak as a comparison count makes
  the *property* (early exit leaks, constant time doesn't) provable and
  non-flaky. Use `hmac.compare_digest` (or `secrets.compare_digest`) in
  production — don't roll your own.
- **Constant-time compare needs equal-length inputs to be fully constant.**
  `compare_digest` still reveals a length difference; compare fixed-length values
  (e.g. hex digests of the same size), as here.
- **Comparison is one channel.** Branches, table lookups and early returns
  elsewhere in auth code can leak too; this control covers the secret-equality
  step specifically.
- **`naive_equal` is a teaching device** that must never guard a secret.

## License

MIT — see [LICENSE](LICENSE).
