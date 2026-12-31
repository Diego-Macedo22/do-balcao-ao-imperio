class_name Covo
extends Node3D
## Armadilha de caranguejo: em cada ponto de pesca dá pra deixar um covo com isca no fundo e voltar mais tarde pra puxar
## (MiniCovo). O que presta vai pra cozinha fresco, igual ao peixe. Números em data/pesca.json → covo; estado em
## Pesca.estado()["covos"][local] = {"t": quando armou (dia + fração), "isca"}.

const ORDEM_ISCAS := ["sardinha_corte", "camaraozinho", "minhoca", "massinha"]

var local := ""
var loja: Loja
var alvo: Node3D  # o `movel` do minijogo: de frente pro mar
var _no: Node3D
var _boia: Node3D
var _antes := ""
var _t := 0.0


static func cfg() -> Dictionary:
	return Pesca.cfg("covo")


static func agora() -> float:
	return Jogo.dia + clampf(Jogo.fracao_dia, 0.0, 1.0)


static func armado(p_local: String) -> Dictionary:
	return (Pesca.estado().get("covos", {}) as Dictionary).get(p_local, {})


## "vazio", "agua" (ainda não entrou nada) ou "pronto".
static func situacao(p_local: String) -> String:
	var a := armado(p_local)
	if a.is_empty():
		return "vazio"
	return "pronto" if agora() - float(a["t"]) >= float(cfg()["espera"]) else "agua"


## A melhor isca que você tem em quantidade ("" = nenhuma serve).
static func isca() -> String:
	for id: String in ORDEM_ISCAS:
		if Pesca.iscas(id) >= int(cfg()["gasta"]):
			return id
	return ""


static func motivo(p_local: String) -> String:
	if Progressao.nivel_rede() < int(cfg()["niveis"][p_local]):
		return Dados.t("pesca_nivel", {"n": int(cfg()["niveis"][p_local])})
	return Dados.t("covo_sem_isca", {"n": int(cfg()["gasta"])}) if isca() == "" else ""


static func armar(p_local: String) -> bool:
	if situacao(p_local) != "vazio" or motivo(p_local) != "":
		return false
	var id := isca()
	Pesca.estado()["iscas"][id] = Pesca.iscas(id) - int(cfg()["gasta"])
	if not Pesca.estado().has("covos"):
		Pesca.estado()["covos"] = {}
	Pesca.estado()["covos"][p_local] = {"t": agora(), "isca": id}
	return true


## O que veio dentro: true = no tamanho, false = filhote (volta pro mar).
static func conteudo(p_local: String, rng: RandomNumberGenerator) -> Array:
	var a := armado(p_local)
	var de: Array = cfg()["iscas"].get(str(a.get("isca", "")), [1, 2])
	var n := rng.randi_range(int(de[0]), int(de[1])) + int(cfg()["bonus"].get(p_local, 0))
	if agora() - float(a.get("t", 0.0)) > float(cfg()["dura"]):
		n = 1  # ficou tempo demais: acharam a saída
	var r: Array = []
	for i in n:
		r.append(true)
	for i in rng.randi_range(1, 2):
		r.append(false)
	r.shuffle()
	return r


## Puxou e escolheu: os grandes viram estoque da cozinha, frescos.
static func recolher(p_local: String, n: int) -> void:
	(Pesca.estado()["covos"] as Dictionary).erase(p_local)
	if n <= 0:
		return
	Jogo.estoque_estacao["caranguejo"] = int(Jogo.estoque_estacao.get("caranguejo", 0)) + n
	Pesca.estado()["fresco"]["caranguejo"] = int((Pesca.estado()["fresco"] as Dictionary).get("caranguejo", 0)) + n
	if not Jogo.liberados.has("caranguejo"):
		Jogo.liberados.append("caranguejo")
	Progressao.ganhar("covo")
	Eventos.estoque_mudou.emit()


# --- No lugar ----------------------------------------------------------------------------------------

func montar(p_loja: Loja, p_local: String, p_alvo: Node3D) -> Covo:
	name = "Covo"
	loja = p_loja
	local = p_local
	alvo = p_alvo
	_no = ModelosPraia.peca("covo")
	_no.position.y = 0.05  # a areia é inclinada: o fundo não some nela
	add_child(_no)
	_boia = ModelosPraia.peca("covo_boia")
	_boia.position = Vector3(-0.3, float(alvo.get_meta("agua", 0.0)) + 0.02, 2.6)
	add_child(_boia)
	PontoToque.criar(self, Vector3(0.75, 0.8, 0.75), Vector3(0, 0.4, 0), texto, func(_j: Jogador): tocar())
	_atualizar()
	return self


func texto() -> String:
	match situacao(local):
		"pronto": return Dados.t("covo_puxar")
		"agua": return "!" + Dados.t("covo_na_agua")
	var m := motivo(local)
	return "!" + m if m != "" else Dados.t("covo_armar", {"i": Dados.t("isca_" + isca()).to_lower()})


func tocar() -> void:
	match situacao(local):
		"vazio":
			if armar(local):
				Visuais.tocar("whoosh", -6.0)
				Efeitos.rajada(self, to_global(_boia.position), Color("#EAF7FB", 0.9), 12, 0.04, 0.6, 1.4, 0.6)
				Eventos.avisar(Dados.t("covo_armado"), "bom")
				_atualizar()
		"pronto":
			var mini := MiniCovo.new()
			mini.local = local
			var t := TelaMini.new()
			t.loja = loja
			t.movel = alvo
			t.mini = mini
			t.ao_acabar = func(_n: String): _atualizar()
			_boia.visible = false
			loja.abrir_tela(t)


## Na água só se vê a boia; em terra, a gaiola.
func _atualizar() -> void:
	var s := situacao(local)
	_no.visible = s == "vazio"
	_boia.visible = s != "vazio"
	if s == "pronto" and _antes == "agua" and loja is LojaQuiosque:
		Eventos.avisar(Dados.t("covo_pronto", {"l": Dados.t("local_" + local).to_lower()}), "bom")
	_antes = s


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = 1.5
	if not loja.tem_tela_aberta():
		_atualizar()
