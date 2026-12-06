#!/bin/sh
# Builds the web app and publishes it to Vercel.
# Signed in (after `npx vercel login`): a lasting deployment.
# Not signed in: a temporary one that expires unless claimed.
set -e
cd "$(dirname "$0")/.."
flutter build web --no-web-resources-cdn --pwa-strategy=none
mkdir -p build/dressa-preview
# Test photos and the lab page stay on this computer.
rsync -a --delete --exclude photos --exclude lab.html --exclude .vercel build/web/ build/dressa-preview/
printf '{"headers":[{"source":"/(.*)","headers":[{"key":"Cache-Control","value":"no-cache"}]}]}\n' > build/dressa-preview/vercel.json
cd build/dressa-preview
if npx --yes vercel@latest whoami >/dev/null 2>&1; then
  npx --yes vercel@latest deploy --prod --yes
else
  npx --yes vercel@latest deploy --temporary --yes
fi
