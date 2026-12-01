# CBTRN02C POSTTRAN golden files

Captured for §8.1 of the [migration spec](../../../../docs/specs/CBTRN02C-migration-spec.md)
by running the unmodified `app/cbl/CBTRN02C.cbl` and its copybooks with
GnuCOBOL 3.1.2 (Berkeley DB indexed files as the local stand-in for VSAM KSDS).
This runs the posting step of `POSTTRAN.jcl`, not the JCL on z/OS.

From the repo root, with GnuCOBOL 3.1 (`gnucobol3` on Ubuntu) and Python 3.9+:

```sh
./golden-harness/run-golden.sh /path/to/reproduction
```

Omit the output directory to regenerate the checked-in files. The harness
starts with fresh indexes and loads `dailytran.txt`, `cardxref.txt`,
`acctdata.txt`, and `tcatbal.txt` from `app/data/ASCII/`. It removes only
record delimiters (LF or CRLF) and right-pads the 36-byte CARDXREF lines
with 14 spaces to the 50-byte copybook width. Both COBOL programs are
compiled with `-fsign=EBCDIC` to interpret the ASCII overpunch correctly.

| File | Record width (bytes) | Records | Order |
| --- | ---: | ---: | --- |
| `TRANSACT.dat` | 350 | 262 | Transaction ID |
| `ACCTDATA.dat` | 300 | 50 | Account ID |
| `TCATBALF.dat` | 50 | 100 | Account ID, transaction type, category |
| `DALYREJS.dat` | 430 | 38 | Daily transaction input order |

The `.dat` files are consecutive fixed-width ASCII records with no separators;
read them as bytes, preserving spaces and overpunch characters. The three
indexed files are exported by primary-key traversal. `SYSOUT.txt` is the
program's stdout; `returncode.txt` contains its exit code (4). All 38 rejects
are `0102 OVERLIMIT TRANSACTION`. SYSOUT records 300 processed and 50 new
category balances.

**Spec discrepancy:** `TCATBALF` bytes 29–50 are 22 ASCII `0` characters
in all 100 records, including the 50 new rows. The seed records already
have zero-filled tails, and the create path's COBOL `INITIALIZE` does not
reset `FILLER`. The golden file preserves the actual bytes; regenerating
these tails as spaces per §§4.9 and 5.3 would fail byte-for-byte parity.

Normally `proc_ts` (TRANSACT bytes 305–330, 1-based) depends on the run time.
The harness defaults the GnuCOBOL runtime clock to
`2026/01/02 03:04:05.06` UTC, so the checked-in COBOL output contains
`2026-01-02-03.04.05.060000` without rewriting any bytes. To use the real clock,
run with `POSTTRAN_CURRENT_DATE=` and a separate output directory. For Java
parity, use the same fixed clock or handle those bytes as described in §8.3.

This fixture set lives at the spec's `test/resources/golden/posttran/` path;
the future Java module can add the repo's `test/resources` as a test resource
root to resolve `golden/posttran/` on its test classpath.
