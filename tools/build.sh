#!/bin/sh
# Build the place and put the library models (school, gun shop, trophy, ...) in it.
# Close the place in Studio first: Studio saves its copy over the file on close.
set -e
cd "$(dirname "$0")/.."
rojo build default.project.json -o bears-bootcamp.rbxlx
python3 -I tools/inject_props.py bears-bootcamp.rbxlx
