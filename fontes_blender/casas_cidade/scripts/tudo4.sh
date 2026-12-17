S=/home/user/cw/scripts; O=/home/user/cw/out4
mkdir -p $O/glb $O/blend $O/prev
MODS=$1; NOMES=$2
QUEBRA=50 python3 $S/construir_casas.py -- $O $MODS 2>&1 | grep -E "ITEM|Error|line [0-9]"
for id in $(echo $NOMES | tr ',' ' '); do
  n=${id#casa_}
  python3 $S/render_casa.py $O/glb/$id.glb $O/prev/${n}_tres_quartos.png tres_quartos x 800 >/dev/null 2>&1 &
  python3 $S/render_casa.py $O/glb/$id.glb $O/prev/${n}_frente.png frente x 800 >/dev/null 2>&1 &
  python3 $S/render_casa.py $O/glb/$id.glb $O/prev/${n}_cinza.png tres_quartos cinza 800 >/dev/null 2>&1 &
  wait
done
echo FIM
