class_name Negociacao
extends RefCounted
## Negociação de venda de um móvel, estilo a negociação de contrato do FIFA:
## o comprador tem um teto escondido e uma paciência. Você pede um valor; se couber no teto ele fecha,
## senão faz uma contraproposta (subindo em direção ao teto) e perde paciência. Pedir demais ofende
## (gasta paciência em dobro). Sem paciência, ele vai embora e só sobra a venda rápida.
## Dá pra argumentar, uma vez cada argumento: o certo pra pessoa sobe o teto dela, o errado irrita. Quem já fechou negócio com você
## tem mais paciência, e sua lábia cresce a cada negócio fechado (Jogo.extra("negocio")).
## Números em data/negociacao.json.

var preco := 0.0  # preço de compra do móvel
var comprador := ""
var perfil := ""
var oferta := 0.0  # a proposta atual do comprador
var paciencia := 0
var estado := "aberta"  # aberta, fechada, desistiu
var valor_fechado := 0.0
var _teto := 0.0
var _ofende := 0.3
var usados: Array = []  # argumentos já gastos
var amigo := false  # já fechou negócio com você antes
var abriu := 0.0  # a primeira oferta
var _teto_de_antes := 0.0
var _rng: RandomNumberGenerator

const ARGUMENTOS := ["estado", "carinho", "pressa"]


static func dados() -> Dictionary:
	return Dados.negociacao


static func valor_rapido(p_preco: float) -> float:
	return roundf(p_preco * float(dados().get("venda_rapida", 0.5)))


## 0 a 1: o quanto você já aprendeu a negociar.
static func labia() -> float:
	return clampf(float(Jogo.extra("negocio").get("fechados", 0)) / float(dados()["persuasao"]["negocios_mestre"]), 0.0, 1.0)


## `novo`: o que se vende é produto novo de loja (o pedido grande), não móvel usado: o teto fica perto do preço cheio.
func _init(p_preco: float, rng: RandomNumberGenerator, novo := false) -> void:
	preco = p_preco
	_rng = rng
	var perfis: Dictionary = dados()["perfis"]
	perfil = str(perfis.keys()[rng.randi() % perfis.size()])
	var p: Dictionary = perfis[perfil]
	var nomes: Array = dados()["nomes"]
	comprador = str(nomes[rng.randi() % nomes.size()])
	var parte := rng.randf_range(p["teto"][0], p["teto"][1])
	if novo:
		parte = minf(parte + float(dados()["pedido"]["sobe"]), float(dados()["pedido"]["limite"]))
	_teto = _arredondar(preco * parte)
	_teto_de_antes = _teto
	oferta = maxf(_arredondar(_teto * rng.randf_range(p["abre"][0], p["abre"][1])), valor_rapido(preco) * 0.8)
	oferta = minf(oferta, _teto)
	abriu = oferta
	amigo = int((Jogo.extra("negocio").get("amigos", {}) as Dictionary).get(comprador, 0)) >= int(dados()["persuasao"]["amigo"])
	paciencia = int(p["paciencia"]) + int(amigo)
	_ofende = float(p["ofende"])


## Você pede `valor`. Devolve {resultado: aceitou|contraproposta|desistiu, valor, fala}.
func propor(valor: float) -> Dictionary:
	if estado != "aberta":
		return {"resultado": estado, "valor": valor_fechado, "fala": ""}
	valor = _arredondar(valor)
	if valor <= _teto:
		return _fechar(valor, "neg_aceitou")
	var ofendeu := valor > _teto * (1.0 + _ofende)
	paciencia -= 2 if ofendeu else 1
	if paciencia <= 0:
		estado = "desistiu"
		return {"resultado": "desistiu", "valor": 0.0, "fala": "neg_desistiu"}
	# sobe em direção ao teto (mais devagar se você pediu um absurdo)
	oferta = minf(_teto, _arredondar(oferta + (_teto - oferta) * (0.35 if ofendeu else 0.6)))
	return {"resultado": "contraproposta", "valor": oferta, "fala": _reacao(valor, ofendeu)}


## O que ele responde depende de onde o seu pedido caiu perto do limite dele, e de quanta conversa ainda aguenta.
func _reacao(valor: float, ofendeu: bool) -> String:
	if paciencia == 1:
		return "neg_ultima"
	if ofendeu:
		return "neg_ofendido"
	if valor <= _teto * 1.07 + 5.0:
		return "neg_perto"
	return "neg_alto" if valor > _teto * 1.16 else "neg_contra"


## Tenta convencer. Devolve {resultado: convenceu|nem_ligou|irritou|desistiu, valor, fala}.
func argumentar(qual: String) -> Dictionary:
	if estado != "aberta" or usados.has(qual):
		return {"resultado": estado, "valor": oferta, "fala": ""}
	usados.append(qual)
	var c: Dictionary = dados()["persuasao"]
	var p: Dictionary = dados()["perfis"][perfil]
	var detesta := str(p["detesta"]) == qual
	var chance := float(c["base"]) + float(c["labia"]) * labia() + float(c["reputacao"]) * (Jogo.reputacao - 3.0) \
		+ (float(c["gosta"]) if str(p["gosta"]) == qual else 0.0) - (float(c["detesta"]) if detesta else 0.0)
	if _rng.randf() < clampf(chance, 0.04, 0.95):
		_teto = minf(_arredondar(_teto * (1.0 + _rng.randf_range(c["ganho"][0], c["ganho"][1]))), _teto_de_antes * float(c["maximo"]))
		oferta = minf(_teto, _arredondar(oferta + (_teto - oferta) * 0.45))
		return {"resultado": "convenceu", "valor": oferta, "fala": "neg_%s_sim" % qual}
	if not detesta:
		return {"resultado": "nem_ligou", "valor": oferta, "fala": "neg_%s_nao" % qual}
	paciencia -= 1
	if paciencia <= 0:
		estado = "desistiu"
		return {"resultado": "desistiu", "valor": 0.0, "fala": "neg_desistiu"}
	return {"resultado": "irritou", "valor": oferta, "fala": "neg_%s_irrita" % qual}


## Aceita a proposta atual do comprador.
func aceitar_oferta() -> Dictionary:
	if estado != "aberta":
		return {"resultado": estado, "valor": valor_fechado, "fala": ""}
	return _fechar(oferta, "neg_aceitou")


func _fechar(valor: float, fala: String) -> Dictionary:
	estado = "fechada"
	var x := Jogo.extra("negocio")
	x["fechados"] = int(x.get("fechados", 0)) + 1
	if not x.has("amigos"):
		x["amigos"] = {}
	x["amigos"][comprador] = int(x["amigos"].get(comprador, 0)) + 1
	if valor > abriu:
		Progressao.ganhar("pechincha")
	valor_fechado = valor
	return {"resultado": "aceitou", "valor": valor, "fala": fala}


static func _arredondar(v: float) -> float:
	return roundf(v / 5.0) * 5.0  # de 5 em 5 reais, como gente negocia
