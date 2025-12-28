# DjVu → PDF converter (optional 2-page vertical split + parallel optimization)

This script converts a `.djvu` / `.djv` file into a compact PDF.

It can optionally **split “two-page scans”** (one wide page containing left+right pages) into **separate pages**, while keeping the **first page unchanged** (useful when the cover is already single-page).

Then it runs **per-page Ghostscript compression in parallel** using GNU `parallel`, and merges the optimized pages back into one PDF.

## Features

* ✅ Convert DjVu → PDF (`ddjvu`)
* ✅ Optional vertical split (left/right) for pages **2..N** (`mutool poster -x 2`)
* ✅ Keep page 1 unchanged (cover stays intact)
* ✅ Parallel per-page PDF compression (GNU `parallel`)
* ✅ Output name automatically derived from input file name
* ✅ Output placed into `./output/`
* ✅ Temporary files cleaned up automatically

---

## Requirements

### Linux (Debian/Ubuntu)

```bash
sudo apt-get update
sudo apt-get install -y djvulibre-bin mupdf-tools ghostscript parallel
```

### macOS (Homebrew)

```bash
brew install djvulibre mupdf-tools ghostscript parallel
```

### Tools used

* `ddjvu` (DjVuLibre) — convert DjVu → PDF
* `mutool` (MuPDF tools) — page extraction, splitting, merging
* `gs` (Ghostscript) — compression / grayscale / downsampling
* `parallel` (GNU parallel) — parallelize per-page optimization

---

## Installation

1. Save the script as `convert.sh`
2. Make it executable:

```bash
chmod +x convert.sh
```

---

## Usage

### Default: split wide pages (pages 2..N) and optimize

```bash
./convert.sh books/input.djvu
```

Output will be written to:

```
./output/input.pdf
```

### Disable splitting (only convert + optimize)

Use `--no-split` (or `--nosplit`) when the DjVu pages are already single-page:

```bash
./convert.sh --no-split books/input.djvu
```

### Control parallelism

By default the script uses `nproc` (CPU core count). You can override with `JOBS`:

```bash
JOBS=8 ./convert.sh books/input.djvu
```

You can combine options:

```bash
JOBS=8 ./convert.sh --no-split books/input.djvu
```

---

## What “split” means here

When splitting is enabled:

* **Page 1** is preserved unchanged.
* Pages **2..N** are split into **two pages side-by-side**:

  * left half → one page
  * right half → next page

This is meant for DjVu files where each page is a **two-page scan** (spread).

If your file does *not* contain two-page spreads, run with `--no-split`.

---

## Output naming

The output PDF name is always derived from the input file name:

Input:

```
books/Gorodnitskiy_..._gg.djvu
```

Output:

```
./output/Gorodnitskiy_..._gg.pdf
```

---

## Temporary files and cleanup

The script creates a temporary working directory via `mktemp -d` and deletes it automatically on exit (success or failure). No manual cleanup is required.

---

## Troubleshooting

### “GNU parallel not found”

Install it:

* Debian/Ubuntu: `sudo apt-get install -y parallel`
* macOS: `brew install parallel`

### “mutool not found”

Install MuPDF tools:

* Debian/Ubuntu: `sudo apt-get install -y mupdf-tools`
* macOS: `brew install mupdf-tools`

### Output looks reversed (right/left swapped)

Enable reverse mode by replacing the split command:

```bash
mutool poster -x 2 -r "$tmpdir/rest.pdf" "$tmpdir/rest_split.pdf"
```

(You can also turn this into a flag if you want.)

### File is still too large / too blurry

The Ghostscript options control downsampling and JPEG quality. In your script:

* `-dGrayImageResolution=90` controls effective resolution
* `-dJPEGQ=28` controls JPEG quality (lower = smaller, worse)

If you want a “high quality but still smaller” profile, a good starting point is:

* `-dGrayImageResolution=150`
* `-dJPEGQ=50`

---

## Exit codes

* `0` — success
* non-zero — tool failure (conversion, splitting, optimization, or merge)