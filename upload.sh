BIN="$(openssl rand -hex 8)"        # e.g. 16-char hex bin name
curl -X POST --data-binary "@final.pdf" \
  -H "Content-Type: application/octet-stream" \
  "https://filebin.net/${BIN}/final.pdf"

echo "Bin page:  https://filebin.net/${BIN}"
echo "File URL:  https://filebin.net/${BIN}/final.pdf"
