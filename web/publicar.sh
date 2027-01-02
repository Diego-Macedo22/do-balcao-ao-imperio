#!/usr/bin/env bash
set -euo pipefail
v="$1"
cd "$2"
for f in index.js index.wasm index.pck index.audio*.js; do
  [ -e "$f" ] && mv "$f" "jogo-$v${f#index}"
done
sed -i -E "s/index\.(js|wasm|pck|audio)/jogo-$v.\1/g; s/\"executable\":\"index\"/\"executable\":\"jogo-$v\"/; s/tela_cheia\.js/tela_cheia.js?v=$v/; s#<head>#<head><script src=\"versao-$v.js\"></script><script src=\"teclado.js?v=$v\"></script><script src=\"gl_leve.js?v=$v\"></script><script src=\"carga.js?v=$v\"></script>#" index.html
# A aba usa o mesmo ícone de 180 px já exportado para o celular.
if [ -s index.apple-touch-icon.png ]; then
  sed -i 's/href="index.icon.png"/href="index.apple-touch-icon.png"/' index.html
fi
grep -q "\"executable\":\"jogo-$v\"" index.html
grep -q "src=\"jogo-$v.js\"" index.html
grep -q "versao-$v.js" index.html
grep -q "teclado.js?v=$v" index.html
grep -q "carga.js?v=$v" index.html
test -s teclado.js
test -s carga.js
test -s gl_leve.js
test -s "jogo-$v.pck"
test -s "jogo-$v.wasm"
