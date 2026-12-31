class_name LixeiraPraia
extends ObjetoLoja
## O cesto de lixo da areia. De perto é só largar dentro; de longe é cesta: a mira balança e o arremesso só entra se soltar
## com o anel fechado (senão bate no aro e cai na areia de novo). Quando enche, alguém troca o saco e leva pra ColetaPraia.

const GRUPO := "lixeira_praia"
const CABE := 12
const BOCA := Vector3(0, 0.8, 0)
const ABRE := 0.27  # m: raio da boca
const DE_PERTO := 3.0  # m: até aqui entra sempre
const DE_LONGE := 6.0  # daqui em diante é cesta de três
const RITMO := 2.3  # da mira balançando

var itens := 0
var _monte: Node3D
var _saco: Node3D


func _desenho_proprio(_opcoes: Dictionary) -> Node3D:
	return ModelosPraia.peca("lixeira_praia")


func preparar() -> void:
	add_to_group(GRUPO)
	add_to_group(Arremessaveis.ALVO)
	itens = clampi(int((get_meta("dados", {}) as Dictionary).get("itens", 0)), 0, CABE)
	_desenhar()


func cheia() -> bool:
	return itens >= CABE


## Fica na entrada da peça no layout: vai pro save junto com o móvel.
func _guardar() -> void:
	if has_meta("dados"):
		(get_meta("dados") as Dictionary)["itens"] = itens


# --- De perto ---------------------------------------------------------------------------------------

static func recebe(item: Dictionary) -> bool:
	return str(item.get("tipo", "")) == "lixo_praia" or str(item.get("tipo", "")) in Lixeira.ACEITA


func acao(j: Jogador) -> String:
	if cheia():
		if j.mao_vazia():
			return Dados.t("acao_tirar_saco")
		return "!" + Dados.t("acao_lixeira_cheia") if recebe(j.segurando) else ""
	if j.mao_vazia():
		return Dados.t("acao_tirar_saco") if itens > 0 else ""
	return Dados.t("acao_jogar_lixo") if recebe(j.segurando) else ""


func interagir(j: Jogador) -> void:
	if j.mao_vazia():
		if itens > 0:
			j.segurar(tirar_saco())
		return
	if cheia() or not recebe(j.segurando):
		return
	var quais := LixoAreia.na_mao(j.segurando)
	if quais.is_empty():
		j.esvaziar_mao()
		guardar(1)
		return
	var n := mini(quais.size(), CABE - itens)
	j.esvaziar_mao()
	if n < quais.size():
		j.segurar({"tipo": "lixo_praia", "qual": quais[n], "pilha": quais.slice(n + 1)})
	Jogo.contar("lixo_na_lixeira")
	guardar(n)


## Entrou lixo (jogador, freguês educado ou equipe).
func guardar(n: int) -> void:
	var antes := cheia()
	itens = mini(itens + n, CABE)
	_guardar()
	_desenhar()
	Visuais.tocar_em("lixo", to_global(BOCA), -3.0)
	var tw := create_tween()
	tw.tween_property(visual, "scale", Vector3(1.06, 0.93, 1.06), 0.07)
	tw.tween_property(visual, "scale", Vector3.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if cheia() and not antes:
		Eventos.avisar(Dados.t("aviso_lixeira_praia_cheia"))


func tirar_saco() -> Dictionary:
	itens = 0
	_guardar()
	_desenhar()
	Visuais.tocar_em("lixo", global_position, -4.0)
	return {"tipo": "saco_lixo"}


## O lixo subindo dentro do cesto; cheio, o saco aparece amarrado por cima.
func _desenhar() -> void:
	if _monte != null:
		_monte.queue_free()
		_monte = null
	if _saco != null:
		_saco.queue_free()
		_saco = null
	if itens <= 0:
		return
	_monte = Node3D.new()
	add_child(_monte)
	for k in mini(itens, 5):
		var v := ModelosPraia.peca(LixoAreia.TIPOS[(k * 3 + itens) % LixoAreia.TIPOS.size()])
		v.position = Vector3(cos(k * 2.4) * 0.1, 0.2 + 0.46 * itens / CABE + 0.02 * k, sin(k * 2.4) * 0.1)
		v.rotation = Vector3(0.6 * k, 1.1 * k, 0.4)
		v.scale = Vector3.ONE * 1.3
		_monte.add_child(v)
	if cheia():
		_saco = ModelosPraia.peca("saco_praia")
		_saco.position = Vector3(0, 0.62, 0)
		add_child(_saco)
		_saco.scale = Vector3.ONE * 0.4
		_saco.create_tween().tween_property(_saco, "scale", Vector3.ONE * 1.1, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# --- De longe: cesta ----------------------------------------------------------------------------------

func aceita_arremesso(item: Dictionary) -> bool:
	return not cheia() and (str(item.get("tipo", "")) == "lixo_praia" or str(item.get("ponto", "")) == "queimado")


func ponto_de_encaixe(_item: Dictionary) -> Vector3:
	return to_global(BOCA)


## Quanto a mira está aberta agora: 0 = no meio do cesto, 1 = longe dele. `t`: há quanto tempo o jogador está mirando.
func abertura(de: Vector3, t: float) -> float:
	var longe := (de - global_position).length() - DE_PERTO
	return 0.0 if longe <= 0.0 else absf(cos(t * RITMO)) * clampf(0.45 + longe * 0.12, 0.45, 1.0)


## O quanto o arremesso sai torto (passa do cesto ou fica curto). ZERO = entra.
func desvio(de: Vector3, t: float) -> Vector3:
	var a := abertura(de, t)
	if a < 0.3:
		return Vector3.ZERO
	var d := ((global_position - de) * Vector3(1, 0, 1)).normalized()
	return d * (a * 1.1) * signf(cos(t * RITMO))


## Passou pela boca de cima pra baixo?
func passou_na_boca(de: Vector3, ate: Vector3) -> bool:
	var b := to_global(BOCA)
	if de.y < b.y or ate.y > b.y or is_equal_approx(de.y, ate.y):
		return false
	var p := de.lerp(ate, (de.y - b.y) / (de.y - ate.y))
	return Vector2(p.x - b.x, p.z - b.z).length() < ABRE


func receber_arremesso(_item: Dictionary, quem: Node) -> bool:
	if cheia():
		return false
	guardar(1)
	if quem is Jogador:
		(loja as LojaQuiosque).areia.cesta(self, quem as Jogador)
	return true
