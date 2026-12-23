#!/usr/bin/env bash
# Print the latest stable OpenWrt version.
set -euo pipefail
curl -fsSL --retry 3 https://downloads.openwrt.org/.versions.json |
	python3 -c 'import json, sys; print(json.load(sys.stdin)["stable_version"])'
