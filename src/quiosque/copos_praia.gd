class_name CoposPraia
extends Node3D
## Os copos de vidro do bar: ficam na prateleira, saem com cada drink, voltam sujos da mesa pra pia e só servem de novo
## lavados. Sem copo limpo (ou se é pra viagem) vai no descartável da Feira Express, que não se lava e vira lixo na areia.

const VIDRO := ["copo_alto", "copo_tropical", "tulipa"]
const BASE := 8
const POR_AMPLIACAO := 4
const POUCOS := 2
const BRILHO := 1.04  # gorjeta do drink servido em copo que saiu brilhando da pia

var loja: LojaQuiosque
var limpos := BASE: set = _mudou
var brilhando := 0
var _bares: Array = []  # {mm: MultiMeshInstance3D, bar}
var _avisou := false


func total() -> int:
	return BASE + POR_AMPLIACAO * int(loja.layout.get("ampliacao", 0))


static func usa(receita: String) -> bool:
	return str(PratosMundo.receita(receita).get("louca", "")) in VIDRO


## Dia novo: quem levou copo embora devolveu; o que dormiu na pia continua lá.
func voltar() -> void:
	limpos = maxi(total() - (loja.pia.copos if is_instance_valid(loja.pia) else 0), 0)
	brilhando = 0
	_avisou = false


## Esse drink sai da loja (viagem, entrega)? Copo de vidro não passeia.
func _vai_embora(receita: String) -> bool:
	var pedidos := loja.tickets.filter(func(p): return p is Pedido and p.receita == receita)
	return not pedidos.is_empty() and pedidos.all(func(p): return p.viagem or p.delivery != "" or p.drive != "")


func tem_descartavel() -> bool:
	return Jogo.tem_na_estacao(Bebidas.COPO)


func falta(receita: String) -> bool:
	return usa(receita) and limpos <= 0 and not tem_descartavel()


## O copo que esse drink vai usar: "vidro", "descartavel" ou "" (coco e prato não usam).
func pegar(receita: String) -> String:
	if not usa(receita):
		return ""
	if tem_descartavel() and (limpos <= 0 or _vai_embora(receita)):
		Jogo.usar_da_estacao(Bebidas.COPO)
		return "descartavel"
	limpos = maxi(limpos - 1, 0)
	if limpos <= POUCOS and not _avisou:
		_avisou = true
		Eventos.avisar(Dados.t("copos_poucos", {"n": limpos}), "info")
	return "vidro"


## A equipe não trava por copo: lava um na hora, abre a caixa de descartável ou, em último caso, pede um emprestado ao vizinho.
func garantir(receita: String) -> void:
	if not falta(receita):
		return
	if is_instance_valid(loja.pia) and loja.pia.copos > 0:
		loja.pia.lavar_ja()
	elif Jogo.tirar_caixa_da_reserva(Bebidas.COPO):
		Jogo.repor_estacao(Bebidas.COPO)
	else:
		limpos += 1


## Lanche que não chegou em ninguém (lixo, preparo descartado) ou drink tomado em pé: o copo fica, e vai pra pia.
func devolver(item: Dictionary) -> void:
	if not item.get("vidro", false):
		return
	if is_instance_valid(loja.pia):
		loja.pia.receber(1, 1)
	else:
		limpos += 1


func lavou(brilhou := false) -> void:
	limpos = mini(limpos + 1, total())
	if brilhou:
		brilhando = mini(brilhando + 1, limpos)
	if limpos > POUCOS:
		_avisou = false


## O que sobra na mesa vai pra pia ou é lixo? Copo de papel e coco não se lavam.
static func lixo_da_mesa(lanche: Dictionary) -> String:
	if lanche.get("descartavel", false):
		return "lixo_copo"
	return "lixo_coco" if str(lanche.get("receita", "")) == "agua_de_coco" else ""


# --- A prateleira do bar mostra quantos tem ----------------------------------------------------------

func enfeitar(bar: EstacaoChef) -> void:
	if _bares.any(func(b): return b["bar"] == bar):
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = ModelosPraia.malha("copo_prateleira")
	mm.instance_count = BASE + POR_AMPLIACAO * 2
	for i in mm.instance_count:
		mm.set_instance_transform(i, Transform3D(Basis(), Vector3(-0.49 + 0.98 * (i % BASE) / (BASE - 1.0), 0.921, -0.32 + 0.055 * int(i / BASE))))
	var no := MultiMeshInstance3D.new()
	no.name = "Copos"
	no.multimesh = mm
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bar.add_child(no)
	_bares.append({"bar": bar, "mm": no})
	_desenhar()


func _mudou(v: int) -> void:
	limpos = v
	brilhando = mini(brilhando, limpos)
	_desenhar()


func _desenhar() -> void:
	_bares = _bares.filter(func(b): return is_instance_valid(b["bar"]) and is_instance_valid(b["mm"]))
	for b in _bares:
		(b["mm"] as MultiMeshInstance3D).multimesh.visible_instance_count = clampi(limpos, 0, BASE + POR_AMPLIACAO * 2)
