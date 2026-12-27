#!/bin/sh
set -eu
cd "$(dirname "$0")/../.."
python3 tools/assets.py
python3 tools/stamp_release.py
python3 ios/prepare.py
