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

