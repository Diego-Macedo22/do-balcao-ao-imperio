set -e
S=/home/user/cw/scripts; O=/home/user/cw/out
rm -f $O/blend/*.blend $O/relatorio_*.json
python3 $S/construir_casas.py -- $O casa_americana,casa_brasileira,casa_japonesa,casa_europeia,casa_latina,casa_arabe,casa_africana 2>&1 | grep -E "ITEM|Error"
for n in americana brasileira japonesa europeia latina arabe africana; do
  python3 $S/render_casa.py $O/glb/casa_$n.glb $O/prev/${n}_tres_quartos.png tres_quartos x 800 >/dev/null 2>&1 &
  python3 $S/render_casa.py $O/glb/casa_$n.glb $O/prev/${n}_frente.png frente x 800 >/dev/null 2>&1 &
  python3 $S/render_casa.py $O/glb/casa_$n.glb $O/prev/${n}_cinza.png tres_quartos cinza 800 >/dev/null 2>&1 &
  wait
done
python3 $S/comparar_casas.py /mnt/project-files/do-balcao-ao-imperio/casas-cidade/referencias $O/prev $O/comparacoes
echo FIM
