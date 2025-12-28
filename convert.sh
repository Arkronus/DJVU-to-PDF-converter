#!/usr/bin/env bash
set -euo pipefail

in="${1:?Usage: $0 path/to/input.djvu}"
outdir="./output"

mkdir -p "$outdir"

# base name without extension (handles .djvu / .djv)
fname="$(basename "$in")"
base="${fname%.*}"

out="${outdir}/${base}.pdf"

tmpdir="$(mktemp -d)"
cleanup() { rm -rf "$tmpdir"; }
trap cleanup EXIT

echo "Start processing: $in"
echo "Output will be: $out"

# 1) DJVU -> PDF
ddjvu -format=pdf "$in" "$tmpdir/tmp.pdf"

# page count
N="$(mutool show "$tmpdir/tmp.pdf" trailer/Root/Pages/Count | tr -dc '0-9')"

# Safety: if N is empty or 1, just optimize the converted PDF
if [[ -z "${N:-}" || "${N:-0}" -le 1 ]]; then
  echo "Single-page (or unknown) input; skipping split."
  cp "$tmpdir/tmp.pdf" "$tmpdir/split.pdf"
else
  # 2) Extract page 1 unchanged
  mutool merge -o "$tmpdir/p1.pdf" "$tmpdir/tmp.pdf" 1

  # 3) Extract pages 2..N
  mutool merge -o "$tmpdir/rest.pdf" "$tmpdir/tmp.pdf" "2-$N"

  # 4) Split pages 2..N into left/right halves
  mutool poster -x 2 "$tmpdir/rest.pdf" "$tmpdir/rest_split.pdf"
  # If you need reverse order, replace above with:
  # mutool poster -x 2 -r "$tmpdir/rest.pdf" "$tmpdir/rest_split.pdf"

  # 5) Merge back together
  mutool merge -o "$tmpdir/split.pdf" "$tmpdir/p1.pdf" "$tmpdir/rest_split.pdf"
fi

echo "Split completed"

echo "Start PDF optimization"

gs -sDEVICE=pdfwrite -dCompatibilityLevel=1.4 \
  -dNOPAUSE -dBATCH \
  -dDetectDuplicateImages=true -dCompressFonts=true \
  -dPassThroughJPEGImages=false \
  -sProcessColorModel=DeviceGray -sColorConversionStrategy=Gray -dOverrideICC=true \
  -dDownsampleGrayImages=true -dGrayImageDownsampleType=/Subsample -dGrayImageResolution=90 \
  -dAutoFilterGrayImages=false -dGrayImageFilter=/DCTEncode \
  -dEncodeGrayImages=true -dJPEGQ=28 \
  -sOutputFile="$out" "$tmpdir/split.pdf"

echo "Processing complete: $out"
