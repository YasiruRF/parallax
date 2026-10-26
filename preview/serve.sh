#!/usr/bin/env bash
# Serve the repo root so preview/ can load fonts and logos by relative path.
# Open http://127.0.0.1:8000/preview/ in a browser.
cd "$(dirname "$0")/.." && exec python3 -m http.server "${1:-8000}" --bind 127.0.0.1
