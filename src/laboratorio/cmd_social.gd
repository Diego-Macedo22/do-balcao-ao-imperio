class_name CmdSocial
extends RefCounted
## Mod Menu: o Varal (a rede do bairro) sem esperar os dias passarem. Tudo passa pelas regras de verdade (Varal).

const PERSONA := "mao_leve"


static func comandos(loja: Loja) -> Array:
	var r := [{"id": "varal_fato", "cat": "eventos", "icone": "app_vendas", "nome": "soc_lab_fato", "se": RedeVaral.ligado(), "opcoes": func():
		return RedeVaral.dados()["fatos"].keys().filter(func(t): return t != "boato").map(func(t): return [_amostra(t), "estrela", func(): fato(t)])}]
	var cozinha := not Negocio.atual().eh_varejo()
	for c: Array in [["promo", "moeda", func(): promo(loja), cozinha], ["curioso", "conquista_freguesia", func(): curioso(loja), cozinha], ["selfie", "estrela", func(): selfie(loja), cozinha],
			["rival", "alerta", func(): fato("bigode_boato"), true], ["boato", "alerta", func(): boato(), true],
			["seguidores", "conquista_freguesia", func(): RedeVaral.estado()["seguidores"] = RedeVaral.seguidores() + 500, true], ["abrir", "app_vendas", func(): abrir(loja), true]]:
		r.append({"id": "varal_" + c[0], "cat": "eventos", "icone": c[1], "nome": "soc_lab_" + c[0], "acao": c[2], "fecha": true, "se": RedeVaral.ligado() and c[3]})
	return r


static func _dados(tipo: String) -> Dictionary:
	var receita := "x_burger" if Dados.ramo("lanchonete")["cardapio"].has("x_burger") else str(Dados.ramo("lanchonete")["cardapio"].keys()[0])
	return {"persona": PERSONA, "nome": Dados.t("seg_ladrao_" + PERSONA) if "ladrao" in tipo or "roubo" in tipo or "furto" in tipo else "Bia", "coisa": Dados.t("seg_saque_lanche"),
		"receita": receita, "o_que": "moto", "m": 12, "quem": "bia" if tipo.begins_with("fiado") or tipo in ["apelido", "amizade"] else "", "n": 1}


static func _amostra(tipo: String) -> String:
	return RedeVaral.frase("p_" + tipo, 1, _dados(tipo)).left(60)


## O post nasce do registro, como na partida. Aqui o teto do dia não segura.
static func fato(tipo: String) -> void:
	RedeVaral.hoje().merge({"n": 0, "tipos": {}}, true)
	RedeVaral.ensaio["tudo"] = true
	Acontecimentos.registrar(tipo, _dados(tipo), ["Bia"])
	RedeVaral.ensaio.erase("tudo")


static func _entra(loja: Loja) -> void:
	if Jogo.fase == "fechada":
		loja.abrir_loja()
	RedeVaral.ensaio["visita"] = true
	for k in 12:  # quem veio pela rede é um freguês comum: se calhar de ser um fixo, entra o próximo
		if not RedeVaral.ensaio.has("visita"):
			return
		loja._novo_cliente()
	RedeVaral.ensaio.erase("visita")


static func promo(loja: Loja) -> void:
	var l := loja.receitas_pra_pedir().filter(Cardapio.ativo)
	if l.is_empty():
		return
	RedeVaral.hoje()["meus"] = []
	RedeVaral.publicar("promo", {"receita": l[0], "desc": 20})
	RedeVaral.estado()["visitas"] = []
	_entra(loja)


static func curioso(loja: Loja) -> void:
	RedeVaral.estado()["visitas"] = []
	RedeVaral.visita("curioso", Jogo.dia, 1)
	_entra(loja)


## Quem estiver comendo ou esperando tira a foto; sem ninguém, o próximo que você servir bem.
static func selfie(loja: Loja) -> void:
	for c in loja.clientes:
		if is_instance_valid(c) and c.estado in ["comendo", "esperando", "balcao"]:
			RedeVaral.hoje().merge({"n": 0, "tipos": {}}, true)
			Selfie._comecar(c.get_instance_id(), {"t": "num", "id": str(c.numero)})
			return
	RedeVaral.ensaio["selfie"] = true


static func boato() -> void:
	RedeVaral.hoje().merge({"n": 0, "tipos": {}}, true)
	Bairro.espalhar("cobrou", {"nome": Bairro.nome("bruno")})


static func abrir(loja: Loja) -> void:
	var pc := TelaComputador.new()
	pc.loja = loja
	pc.aba_inicial = "varal"
	loja.abrir_tela(pc)
