class_name Negociacao
extends RefCounted
## Negociação de venda de um móvel, estilo a negociação de contrato do FIFA:
## o comprador tem um teto escondido e uma paciência. Você pede um valor; se couber no teto ele fecha,
## senão faz uma contraproposta (subindo em direção ao teto) e perde paciência. Pedir demais ofende
## (gasta paciência em dobro). Sem paciência, ele vai embora e só sobra a venda rápida.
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


static func dados() -> Dictionary:
	return Dados.negociacao


static func valor_rapido(p_preco: float) -> float:
	return roundf(p_preco * float(dados().get("venda_rapida", 0.5)))


func _init(p_preco: float, rng: RandomNumberGenerator) -> void:
	preco = p_preco
	var perfis: Dictionary = dados()["perfis"]
	perfil = str(perfis.keys()[rng.randi() % perfis.size()])
	var p: Dictionary = perfis[perfil]
	var nomes: Array = dados()["nomes"]
	comprador = str(nomes[rng.randi() % nomes.size()])
	_teto = _arredondar(preco * rng.randf_range(p["teto"][0], p["teto"][1]))
	oferta = maxf(_arredondar(_teto * rng.randf_range(p["abre"][0], p["abre"][1])), valor_rapido(preco) * 0.8)
	oferta = minf(oferta, _teto)
	paciencia = int(p["paciencia"])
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
	return {"resultado": "contraproposta", "valor": oferta, "fala": "neg_ofendido" if ofendeu else "neg_contra"}


## Aceita a proposta atual do comprador.
func aceitar_oferta() -> Dictionary:
	if estado != "aberta":
		return {"resultado": estado, "valor": valor_fechado, "fala": ""}
	return _fechar(oferta, "neg_aceitou")


func _fechar(valor: float, fala: String) -> Dictionary:
	estado = "fechada"
	valor_fechado = valor
	return {"resultado": "aceitou", "valor": valor, "fala": fala}


static func _arredondar(v: float) -> float:
	return roundf(v / 5.0) * 5.0  # de 5 em 5 reais, como gente negocia
