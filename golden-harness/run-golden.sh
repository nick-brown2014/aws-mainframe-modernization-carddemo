#!/usr/bin/env bash
set -euo pipefail

if (( $# > 1 )); then
    echo "Usage: $0 [output-directory]" >&2
    exit 2
fi

here=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
root=$(dirname -- "$here")
out=${1:-"$root/test/resources/golden/posttran"}
out=$(realpath -m -- "$out")
export LC_ALL=C TZ=UTC

if ! cobc --info | grep -E 'indexed file handler[[:blank:]]*:[[:blank:]]*BDB' >/dev/null; then
    echo 'This harness requires GnuCOBOL with the Berkeley DB indexed file handler.' >&2
    exit 1
fi

work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
cd -- "$work"

cobc -x -fsign=EBCDIC -I "$root/app/cpy" -o posttran "$root/app/cbl/CBTRN02C.cbl"
cobc -x -free -fsign=EBCDIC -o idx-transfer "$here/idx-transfer.cbl"

python3 - "$root/app/data/ASCII" <<'PY'
from pathlib import Path
import sys

fixtures = Path(sys.argv[1])
for name, source_width, record_width in (
    ("dailytran", 350, 350),
    ("cardxref", 36, 50),
    ("acctdata", 300, 300),
    ("tcatbal", 50, 50),
):
    with (fixtures / f"{name}.txt").open("rb") as source, Path(f"{name}.in").open("wb") as target:
        for number, line in enumerate(source, 1):
            record = line.removesuffix(b"\n").removesuffix(b"\r")
            if len(record) != source_width:
                sys.exit(f"{source.name}:{number}: expected {source_width} bytes, got {len(record)}")
            target.write(record.ljust(record_width, b" "))
PY

export DD_DALYTRAN="$work/dailytran.in" DD_XREFFILE="$work/cardxref.idx"
export DD_ACCTFILE="$work/acctdata.idx" DD_TCATBALF="$work/tcatbal.idx"
export DD_TRANFILE="$work/transact.idx" DD_DALYREJS="$work/DALYREJS.dat"
export DD_ACCTSEQ="$work/acctdata.in" DD_TCATSEQ="$work/tcatbal.in"
./idx-transfer load

rc=0
COB_CURRENT_DATE="${POSTTRAN_CURRENT_DATE-2026/01/02 03:04:05.06}" ./posttran > SYSOUT.txt || rc=$?
if (( rc != 0 && rc != 4 )); then
    cat SYSOUT.txt >&2
    echo "Unexpected CBTRN02C return code: $rc" >&2
    exit 1
fi
printf '%s\n' "$rc" > returncode.txt

export DD_ACCTSEQ="$work/ACCTDATA.dat" DD_TCATSEQ="$work/TCATBALF.dat"
./idx-transfer export

mkdir -p -- "$out"
cp -- TRANSACT.dat ACCTDATA.dat TCATBALF.dat DALYREJS.dat SYSOUT.txt returncode.txt "$out/"
printf 'CBTRN02C RC=%s\n' "$rc"
grep '^TRANSACTIONS ' SYSOUT.txt
