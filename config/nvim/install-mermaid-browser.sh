#!/usr/bin/env sh
# Only the browser download remains outside Pets' native package/environment
# resources. Use the installer shipped with the declared Mermaid package.
set -eu
mermaid="$(npm root -g)/@mermaid-js/mermaid-cli"
if [ -f "$mermaid/node_modules/puppeteer/install.mjs" ]; then
  node "$mermaid/node_modules/puppeteer/install.mjs"
fi
