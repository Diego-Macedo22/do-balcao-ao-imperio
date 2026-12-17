set -e
S=/home/user/cw/scripts; O=/home/user/cw/out3
QUEBRA=50 python3 $S/construir_casas.py -- $O fofa_americana,fofa_brasileira,fofa_japonesa,fofa_europeia,fofa_latina,fofa_arabe,fofa_africana 2>&1 | grep -E "ITEM|Error|line [0-9]"
for n in americana brasileira japonesa europeia latina arabe africana; do
  python3 $S/render_casa.py $O/glb/casa_$n.glb $O/prev/${n}_tres_quartos.png tres_quartos x 800 >/dev/null 2>&1 &
  python3 $S/render_casa.py $O/glb/casa_$n.glb $O/prev/${n}_frente.png frente x 800 >/dev/null 2>&1 &
  python3 $S/render_casa.py $O/glb/casa_$n.glb $O/prev/${n}_cinza.png tres_quartos cinza 800 >/dev/null 2>&1 &
  wait
done
echo FIM
REF=/home/user/cw/ref3; mkdir -p $REF
for n in americana brasileira japonesa europeia latina arabe; do ln -sf /mnt/project-files/do-balcao-ao-imperio/casas-cidade/referencias/$n.jpg $REF/$n.jpg; done
ln -sf /mnt/project-files/do-balcao-ao-imperio/casas-cidade/referencias/africana_moderna.jpg $REF/africana.jpg
python3 $S/comparar_casas.py $REF $O/prev $O/comparacoes
python3 $S/lado_a_lado3.py /home/user/cw/out/prev $O/prev $O/refeitas_vs_antigas.jpg
echo FIM2
