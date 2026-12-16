set -e
S=/home/user/cw/scripts; O=/home/user/cw/out2
QUEBRA=50 python3 $S/construir_casas.py -- $O casa_holandesa,casa_escandinava,casa_alpina,casa_chinesa,casa_indiana,casa_inglesa,casa_russa,casa_tailandesa 2>&1 | grep -E "ITEM|Error"
for n in holandesa escandinava alpina chinesa indiana inglesa russa tailandesa; do
  python3 $S/render_casa.py $O/glb/casa_$n.glb $O/prev/${n}_tres_quartos.png tres_quartos x 800 >/dev/null 2>&1 &
  python3 $S/render_casa.py $O/glb/casa_$n.glb $O/prev/${n}_frente.png frente x 800 >/dev/null 2>&1 &
  python3 $S/render_casa.py $O/glb/casa_$n.glb $O/prev/${n}_cinza.png tres_quartos cinza 800 >/dev/null 2>&1 &
  wait
done
python3 $S/comparar_casas.py /mnt/project-files/do-balcao-ao-imperio/casas-cidade/referencias $O/prev $O/comparacoes
echo FIM
