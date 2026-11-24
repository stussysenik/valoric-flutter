#!/usr/bin/env bash
# Build the web surface for deployment:
#
#   /          ← the landing page (web/landing.*)
#   /app/      ← the builder (flutter build web, base-href=/app/)
#
# Output: ./publish — the directory Vercel serves.
set -euo pipefail

cd "$(dirname "$0")/.."

echo "▸ flutter build web --release --base-href=/app/"
flutter build web --release --base-href=/app/

echo "▸ assembling publish/"
rm -rf publish
mkdir -p publish/app

# The builder under /app/
cp -R build/web/. publish/app/

# The landing at the root
cp web/landing.html publish/index.html
cp web/landing.css web/landing.js web/favicon.png publish/
cp web/success.html publish/success.html

echo "▸ publish/ ready:"
find publish -maxdepth 2 -type d
