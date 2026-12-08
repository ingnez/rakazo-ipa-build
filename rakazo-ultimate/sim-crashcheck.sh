#!/usr/bin/env bash
# This branch builds Pi Bot (see build.sh), not the Rakazo client, so there is no simulator app to
# launch here. The step stays a no-op instead of editing the workflow (which this account's GitHub
# App cannot write). The device .ipa and its Info.plist/JS-bundle checks are in the previous steps.
set -euo pipefail
echo "simulator launch check: skipped for the Pi Bot build (no simulator app is produced)"
