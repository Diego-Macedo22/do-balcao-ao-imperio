#!/bin/bash
# Suite inteira em fatias paralelas: os testes quase so esperam timers, entao um processo so levava 3m30.
# Uso: tests/rodar.sh [fatias]; com 8, uns 5 min (os 52 pratos do mundo sao jogados um por um)   (sai com 1 se algo falhou ou se uma fatia nao terminou)
cd "$(dirname "$0")/.." || exit 1
# teste que nao compila deixaria as fatias paradas ate o limite: avisa ja
timeout 60 godot --headless --check-only --script res://tests/testes.gd 2>&1 | grep "Parse Error" && exit 1
N=${1:-8}; D=$(mktemp -d); pids=()
for ((i = 0; i < N; i++)); do
	timeout 600 godot --headless res://tests/testes.tscn -- "$i/$N" >"$D/$i.log" 2>&1 & pids+=($!)
done
# o Dia 0 jogado inteiro, uma vez em cada câmera
for v in primeira inclinada cima; do
	timeout 200 godot --headless res://tests/dia_zero.tscn -- "$v" >"$D/dia0_$v.log" 2>&1 & pids+=($!)
done
ruim=0
for i in "${!pids[@]}"; do wait "${pids[$i]}" || { ruim=1; echo "processo $i saiu com erro"; }; done
# erro de script aborta o teste no meio sem contar falha: é falha também
grep -qE "SCRIPT ERROR" "$D"/*.log && ruim=1
grep -hE "FALHOU|SCRIPT ERROR|Parse Error" -A2 "$D"/*.log
grep -hoE "^[0-9]+/[0-9]+ testes" "$D"/*.log | awk -F'[/ ]' '{a+=$1;b+=$2;n++}END{printf "%d/%d testes passaram (%d fatias)\n",a,b,n}'
grep -h "checagens do Dia 0" "$D"/*.log
echo "logs em $D"
exit $ruim
