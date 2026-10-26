#!/usr/bin/env bash
# usage: tools/log.sh "what just happened"   (appends a timestamped row to docs/overnight-log.md; avoid pipes in the text)
cd "$(dirname "$0")/.." && printf '| %s | %s |\n' "$(date +%H:%M)" "${1//|//}" >> docs/overnight-log.md
