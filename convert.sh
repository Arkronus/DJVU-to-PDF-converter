#!/usr/bin/env bash
set -euo pipefail

in="${1:-input.djvu}"
out="${2:-split.pdf}"

tmpdir="$(mktemp -d)"
cleanup() { rm -rf "$tmpdir"; }
trap cleanup EXIT

echo "Start processing"

# 1) DJVU -> PDF
ddjvu -format=pdf "$in" "$tmpdir/tmp.pdf"

# page count
N="$(mutool show "$tmpdir/tmp.pdf" trailer/Root/Pages/Count | tr -dc '0-9')"

# 2) Extract page 1 unchanged
mutool merge -o "$tmpdir/p1.pdf" "$tmpdir/tmp.pdf" 1

# 3) Extract pages 2..N
mutool merge -o "$tmpdir/rest.pdf" "$tmpdir/tmp.pdf" "2-$N"

# 4) Split pages 2..N into left/right halves
# Use -r if you need to reverse the order (right then left)
mutool poster -x 2 "$tmpdir/rest.pdf" "$tmpdir/rest_split.pdf"
# mutool poster -x 2 -r "$tmpdir/rest.pdf" "$tmpdir/rest_split.pdf"

# 5) Merge back together
mutool merge -o "$out" "$tmpdir/p1.pdf" "$tmpdir/rest_split.pdf"

echo "Wrote: $out"

echo "Split completed"

echo "Start processing"

gs -sDEVICE=pdfwrite -dCompatibilityLevel=1.4 \
  -dNOPAUSE -dBATCH \
  -dDetectDuplicateImages=true -dCompressFonts=true \
  -dPassThroughJPEGImages=false \
  -sProcessColorModel=DeviceGray -sColorConversionStrategy=Gray -dOverrideICC=true \
  -dDownsampleGrayImages=true -dGrayImageDownsampleType=/Subsample -dGrayImageResolution=90 \
  -dAutoFilterGrayImages=false -dGrayImageFilter=/DCTEncode \
  -dEncodeGrayImages=true -dJPEGQ=28 \
  -sOutputFile=final.pdf split.pdf

echo "Processing complete"

# ./split_djvu.sh input.djvu split.pdf