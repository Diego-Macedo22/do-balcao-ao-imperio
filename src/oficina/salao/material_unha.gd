class_name MaterialUnha
extends RefCounted
## A química da manicure: de que é feita a unha alongada, quanto tempo de luz cada produto pede e o que cada broca da lixadeira faz.
## Luz de menos deixa o gel mole e marcado; luz demais esquenta e amarela. O relógio da cabine é comprimido (ver SEGUNDO).

const TEMPOS := [30, 60, 99]  # os três botões da cabine
const SEGUNDO := {30: 2.0, 60: 2.9, 99: 3.9}  # quanto dura de verdade cada um
## luz: o tempo certo. puxa: quão depressa estica no molde. relevo: o que fica ondulado e precisa de lixa depois.
const MATERIAIS := {
	"construtor": {"luz": 99, "puxa": 1.5, "relevo": 0.0, "cor": "#F9C9D2"},  # escorre e se nivela sozinho, mas é lento e pede luz longa
	"polygel": {"luz": 60, "puxa": 3.0, "relevo": 0.62, "cor": "#F3B6C6"},  # modela rápido e fica leve; sai ondulado
	"fibra": {"luz": 99, "puxa": 2.0, "relevo": 0.38, "cor": "#F4EFE6"},  # a mais forte: os fios aparecem até a lixa passar
}
const ORDEM := ["construtor", "polygel", "fibra"]
const TECNICAS := ["molde", "tip"]  # molde: puxa aos poucos, sem emenda. tip: comprimento na hora, mas a emenda precisa sumir
const EMENDA := 0.95
const BROCAS := ["cone", "bola", "lixa", "feltro"]
const LUZ_DO_GEL := 30  # o gel comum, por cima do esmalte
const PRONTO := 0.94
const QUEIMA := 1.7  # daqui pra cima é luz demais


static func luz_de(u: UnhaViva) -> int:
	return int(MATERIAIS[u.material]["luz"]) if MATERIAIS.has(u.material) else LUZ_DO_GEL


static func tem_gel(u: UnhaViva) -> bool:
	return u.media(1) > 0.35


## A luz ficou ligada `seg` (no relógio da cabine) em cima desta unha.
static func iluminar(u: UnhaViva, seg: float) -> void:
	u.cura += seg / luz_de(u)
	u.curado = u.cura >= PRONTO
	u.passou = clampf((u.cura - QUEIMA) / 1.6, 0.0, 1.0)


## O botão certo pro que ainda falta secar nestas unhas.
static func botao_certo(unhas: Array) -> int:
	var falta := 0.0
	for u: UnhaViva in unhas:
		if tem_gel(u) and not u.curado:
			falta = maxf(falta, (PRONTO - u.cura) * luz_de(u))
	for k in TEMPOS.size():
		if TEMPOS[k] >= falta - 0.01:
			return k
	return TEMPOS.size() - 1


## A lixadeira e o coletor são móveis do salão: comprou, está na mesa.
static func tem_no_salao(loja: Node, id: String) -> bool:
	if loja == null or not "pecas" in loja:
		return false
	return loja.pecas.any(func(o): return is_instance_valid(o) and not o.is_queued_for_deletion() and str(o.get("id_peca")) == id)
