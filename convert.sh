#!/usr/bin/env bash
set -euo pipefail

usage() {
  echo "Usage: $0 [--no-split] input.djvu"
  echo "Env:   JOBS=8 $0 input.djvu"
}

# ---- args ----
DO_SPLIT=1
in=""

for arg in "$@"; do
  case "$arg" in
    --no-split|--nosplit) DO_SPLIT=0 ;;
    -h|--help) usage; exit 0 ;;
    *)
      if [[ -z "${in}" ]]; then
        in="$arg"
      else
        echo "ERROR: Unknown extra argument: $arg"
        usage
        exit 1
      fi
      ;;
  esac
done

[[ -n "${in}" ]] || { usage; exit 1; }

outdir="./output"
mkdir -p "$outdir"

fname="$(basename "$in")"
base="${fname%.*}"
out="${outdir}/${base}.pdf"

JOBS="${JOBS:-$(nproc 2>/dev/null || echo 4)}"

command -v parallel >/dev/null 2>&1 || {
  echo "ERROR: GNU parallel not found. Install it: sudo apt-get install -y parallel"
  exit 1
}

tmpdir="$(mktemp -d)"
cleanup() { rm -rf "$tmpdir"; }
trap cleanup EXIT

echo "Input:  $in"
echo "Output: $out"
echo "Split:  $([[ "$DO_SPLIT" -eq 1 ]] && echo yes || echo no)"
echo "Jobs:   $JOBS"

# 1) DJVU -> PDF
ddjvu -format=pdf "$in" "$tmpdir/tmp.pdf"

if [[ "$DO_SPLIT" -eq 1 ]]; then
  # page count
  N="$(mutool show "$tmpdir/tmp.pdf" trailer/Root/Pages/Count | tr -dc '0-9' || true)"
  N="${N:-0}"

  # Build split.pdf (page1 unchanged, pages2..N split left/right)
  if [[ "$N" -le 1 ]]; then
    echo "Single-page (or unknown) input; skipping split."
    cp "$tmpdir/tmp.pdf" "$tmpdir/split.pdf"
  else
    mutool merge -o "$tmpdir/p1.pdf" "$tmpdir/tmp.pdf" 1
    mutool merge -o "$tmpdir/rest.pdf" "$tmpdir/tmp.pdf" "2-$N"

    # split into left/right halves (use -r if you need reverse order)
    mutool poster -x 2 "$tmpdir/rest.pdf" "$tmpdir/rest_split.pdf"
    # mutool poster -x 2 -r "$tmpdir/rest.pdf" "$tmpdir/rest_split.pdf"

    mutool merge -o "$tmpdir/split.pdf" "$tmpdir/p1.pdf" "$tmpdir/rest_split.pdf"
  fi
else
  # no splitting requested
  cp "$tmpdir/tmp.pdf" "$tmpdir/split.pdf"
fi

echo "Start PDF optimization (GNU parallel, per-page)"

# Recompute page count after split/no-split
N2="$(mutool show "$tmpdir/split.pdf" trailer/Root/Pages/Count | tr -dc '0-9' || true)"
N2="${N2:-0}"

mkdir -p "$tmpdir/opt_pages"

# Optimize each page in parallel
seq 1 "$N2" | parallel -j "$JOBS" --halt soon,fail=1 --line-buffer '
  i={}
  indir="'"$tmpdir"'/split.pdf"
  outdir="'"$tmpdir"'/opt_pages"
  outf=$(printf "%s/p_%06d.pdf" "$outdir" "$i")

  gs -sDEVICE=pdfwrite -dCompatibilityLevel=1.4 \
    -dNOPAUSE -dBATCH -dQUIET \
    -dDetectDuplicateImages=true -dCompressFonts=true \
    -dPassThroughJPEGImages=false \
    -sProcessColorModel=DeviceGray -sColorConversionStrategy=Gray -dOverrideICC=true \
    -dDownsampleGrayImages=true -dGrayImageDownsampleType=/Subsample -dGrayImageResolution=90 \
    -dAutoFilterGrayImages=false -dGrayImageFilter=/DCTEncode \
    -dEncodeGrayImages=true -dJPEGQ=28 \
    -dFirstPage="$i" -dLastPage="$i" \
    -sOutputFile="$outf" "$indir"
'

# Merge back
mutool merge -o "$out" "$tmpdir"/opt_pages/p_*.pdf

echo "Processing complete: $out"
