#!/usr/bin/env bash
# Monta o site do jogo inteiro, igual no GitHub e no computador:  web/montar.sh <godot> <pasta> <versão>
# O projeto já tem que estar importado (godot --headless --import).
set -euo pipefail
godot="$1"; pasta="$2"; v="$3"
cd "$(dirname "$0")/.."
mkdir -p "$pasta"
# modelos já juntados: sem isso a loja é montada do zero a cada abertura
"$godot" --headless res://tests/assar_modelos.tscn 2>&1 | tee /tmp/assar.log | grep "ASSAR" || true
grep -q "ASSAR pronto" /tmp/assar.log
"$godot" --headless --export-release "Web" "$pasta/index.html"
cp web/tela_cheia.js web/teclado.js web/gl_leve.js web/carga.js "$pasta/"
cp assets/ui/carga/lanchonete.jpg "$pasta/capa.jpg"
sed "s/__VERSAO__/$v/" web/versao.js > "$pasta/versao-$v.js"
printf '%s' "$v" > "$pasta/versao.txt"
bash web/publicar.sh "$v" "$pasta"
python3 web/pedacos.py "$pasta" "jogo-$v.pck" "jogo-$v.wasm"
ls -la "$pasta"
