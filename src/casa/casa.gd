class_name Casa
extends RefCounted
## A casa do personagem: onde ele mora, os móveis, o depósito, a mudança e o que cada coisa faz. Só regra e estado
## (Jogo.extra("casa"), vai no save); quem desenha é o InteriorCasa e quem abre as portas é o CasasCidade.
## Nada aqui é obrigação: não tem fome, conta de aluguel nem cobrança por não aparecer.
##
## Estado: {atual, tem [moradias compradas], moveis [{id, x, z, y, g}], deposito [ids], caixas [ids comprados, na entrada],
## parede, piso, conheceu, bilhete, dia (o do `hoje`), hoje {cochilo, cafe, banho, ler}, horta (dia da última colheita), nivel_casa}.
## `g` é o giro em quartos de volta; `y` > 0 é coisa em cima de móvel.

const ARQUIVO := "res://data/casa.json"
const ALTO := 2.7  # pé-direito
const FORA_DAQUI := ["obra", "varejo"]  # grupos do catálogo da loja que não são coisa de casa

## Quem mostra a casa escuta aqui: `Casa.sino.mudou` (móvel, pintura, caixa, depósito ou endereço novo).
class Sino:
	signal mudou

static var sino := Sino.new()
static var _dados: Dictionary = {}
static var _pecas: Dictionary = {}
static var _bonus := 1.0
static var _bonus_dia := -1


static func dados() -> Dictionary:
	if _dados.is_empty():
		_dados = JSON.parse_string(FileAccess.get_file_as_string(ARQUIVO))
	return _dados


static func estado() -> Dictionary:
	var e := Jogo.extra("casa")
	if not e.has("atual"):
		var m: Dictionary = dados()["moradias"]["kitnet"]
		e.merge({"atual": "kitnet", "tem": ["kitnet"], "moveis": (dados()["mobilia_inicial"] as Array).duplicate(true), "deposito": [], "caixas": [],
			"parede": m["parede"], "piso": m["piso"], "tintas": [m["parede"], m["piso"]], "conheceu": false, "bilhete": false, "dia": 0, "hoje": {},
			"horta": 0, "nivel_casa": 0})
	return e


# --- Peças: as da casa (data/casa.json) e as do catálogo da loja, com a mesma cara -------------------------------

## {tamanho: Vector3, camada: chao|tapete|mesa|parede|teto, uso, preco, superficie (altura do tampo, 0 = não tem), elevar, aconchego, minha}.
static func peca(id: String) -> Dictionary:
	if _pecas.has(id):
		return _pecas[id]
	var minha: Dictionary = dados()["moveis"].get(id, {})
	var c := minha if not minha.is_empty() else Dados.peca(id)
	if c.is_empty():
		return {}
	var t: Array = c["tamanho"]
	var tam := Vector3(t[0], t[1], t[2])
	var elevar := float(c.get("elevar", 0.0))
	var camada := str(c.get("camada", ""))
	if camada == "":
		if c.get("na_parede", false):
			camada = "parede"
		elif c.get("em_cima", false) or (elevar > 0.0 and elevar < 1.2):  # a cafeteira da loja: aqui ela vai em cima de um móvel
			camada = "mesa"
			elevar = 0.0
		elif elevar >= 1.2:
			camada = "teto"
			elevar = ALTO - tam.y
		else:
			camada = "tapete" if tam.y < 0.1 else "chao"
	if camada == "parede":
		elevar = minf(elevar, ALTO - tam.y - 0.12)
	var sup: Variant = c.get("superficie", 0.0)
	var r := {"tamanho": tam, "camada": camada, "elevar": elevar, "preco": float(c.get("preco", 0)), "minha": not minha.is_empty(),
		"uso": str(c.get("uso", dados()["usos"].get(id, ""))), "superficie": (tam.y if sup else 0.0) if sup is bool else float(sup),
		"aconchego": float(c.get("aconchego", clampf(float(c.get("preco", 0)) / 25.0, 1.0, 20.0)))}
	_pecas[id] = r
	return r


## Uma peça do catálogo da loja pode morar na casa? (parede, porta e coisa de vitrine não)
static func aceita(id: String) -> bool:
	if dados()["moveis"].has(id):
		return true
	var c := Dados.peca(id)
	return c.get("movel", false) and not str(c.get("grupo", "obra")) in FORA_DAQUI and float(c["tamanho"][1]) + maxf(peca(id)["elevar"], 0.0) <= ALTO


static func nome_peca(id: String) -> String:
	return Dados.t("peca_" + id)


# --- Moradias ----------------------------------------------------------------------------------------------------

static func moradia(id := "") -> Dictionary:
	return dados()["moradias"][id if id != "" else atual()]


static func atual() -> String:
	return str(estado()["atual"])


static func tem(id: String) -> bool:
	return (estado()["tem"] as Array).has(id)


static func nome(id := "") -> String:
	return Dados.t("casa_nome_" + (id if id != "" else atual()))


static func area(id: String) -> float:
	var l: Array = moradia(id)["lado"]
	return float(l[0]) * float(l[1])


## Por que não dá pra comprar agora ("" = dá).
static func motivo_comprar(id: String) -> String:
	if tem(id):
		return Dados.t("casa_ja_sua")
	if Progressao.nivel_rede() < int(moradia(id)["nivel"]):
		return Dados.t("casa_nivel", {"n": int(moradia(id)["nivel"])})
	if Jogo.dinheiro < float(moradia(id)["preco"]):
		return Dados.t("sem_dinheiro")
	return ""


## Compra e já leva a mudança. As casas antigas continuam suas: dá pra voltar.
static func comprar(id: String) -> bool:
	if motivo_comprar(id) != "" or not Jogo.gastar(float(moradia(id)["preco"]), "moradia"):
		return false
	(estado()["tem"] as Array).append(id)
	Progressao.ganhar("moradia", 1, id)
	mudar(id)
	Acontecimentos.registrar("casa_nova", {"moradia": id, "nome": nome(id), "valor": float(moradia(id)["preco"])})
	Jogo.salvar()
	return true


## A mudança: os móveis vão juntos, no lugar parecido que couber; o que não couber espera no depósito (nada se perde).
static func mudar(id: String) -> bool:
	var e := estado()
	if not tem(id) or id == atual():
		return false
	var antes := Vector2(moradia()["lado"][0], moradia()["lado"][1])
	e["atual"] = id
	var de_casa: Array = [moradia(id)["parede"], moradia(id)["piso"]]
	for t in de_casa:
		if not (e["tintas"] as Array).has(t):
			e["tintas"].append(t)
	e["parede"] = de_casa[0]
	e["piso"] = de_casa[1]
	e["horta"] = Jogo.dia
	var lado := Vector2(moradia()["lado"][0], moradia()["lado"][1])
	var levar: Array = e["moveis"]
	e["moveis"] = []
	# os grandes primeiro; o que vai em cima de móvel, depois dos móveis
	levar.sort_custom(func(a, b): return _ordem_da_mudanca(a) > _ordem_da_mudanca(b))
	for m: Dictionary in levar:
		var quer := Vector2(m["x"], m["z"])
		var novo := PlantaCasa.lugar_livre(str(m["id"]), quer + (lado - antes) / 2.0 * quer.sign(), int(m["g"]))
		if novo.is_empty():
			e["deposito"].append(m["id"])
			continue
		m.merge(novo, true)
		e["moveis"].append(m)
	sino.mudou.emit()
	return true


static func _ordem_da_mudanca(m: Dictionary) -> float:
	var p := peca(str(m["id"]))
	return {"tapete": 3000.0, "chao": 2000.0, "parede": 1000.0, "teto": 900.0, "mesa": 0.0}[p["camada"]] + p["tamanho"].x * p["tamanho"].z


# --- Comprar, guardar, levar e trazer ----------------------------------------------------------------------------

static func motivo_movel(id: String) -> String:
	if not peca(id).get("minha", false) and not Jogo.movel_liberado(id):
		return Dados.t("pc_nivel_x", {"n": Jogo.nivel_movel_visto(id)})
	return "" if Jogo.dinheiro >= float(peca(id)["preco"]) else Dados.t("sem_dinheiro")


## Compra pra casa: chega numa caixa na entrada.
static func comprar_movel(id: String) -> bool:
	if peca(id).is_empty() or motivo_movel(id) != "" or not Jogo.gastar(float(peca(id)["preco"]), "moradia"):
		return false
	estado()["caixas"].append(id)
	Visuais.tocar("comprou")
	Jogo.salvar()
	sino.mudou.emit()
	return true


static func deposito() -> Array:
	return estado()["deposito"]


static func capacidade() -> int:
	return int(moradia()["deposito"])


static func deposito_cheio() -> bool:
	return deposito().size() >= capacidade()


## O móvel que está na mão, na loja, vai pro depósito da casa. Devolve o motivo ("" = foi).
static func mandar_da_loja(construcao: Construcao, j: Jogador) -> String:
	var id := construcao.id
	var motivo := construcao.motivo_nao_vender()
	if motivo != "":
		return Dados.t(motivo)
	if not aceita(id):
		return Dados.t("casa_nao_e_de_casa")
	if deposito_cheio():
		return Dados.t("casa_deposito_cheio", {"n": capacidade()})
	# sai da loja como em Construcao.vender, sem dinheiro no meio
	var loja := construcao.loja
	if construcao.objeto != null:
		if not construcao._de_onde.is_empty():
			Paredes.fechar_lugar(loja, construcao._de_onde, Paredes.tintas(construcao.objeto))
		loja.pecas.erase(construcao.objeto)
		if construcao.objeto is Expositor:
			Mercadoria.esvaziar(construcao.objeto.get_meta("dados"))
		loja.layout["pecas"].erase(construcao.objeto.get_meta("dados", {}))
		construcao.objeto.queue_free()
	else:
		loja.entregas.montada(id)
	construcao.objeto = null
	construcao._limpar()
	j.esvaziar_mao()
	loja.layout_mudou()
	deposito().append(id)
	Eventos.avisar(Dados.t("casa_foi_pra_casa", {"nome": nome_peca(id), "n": deposito().size(), "max": capacidade()}), "bom")
	Jogo.salvar()
	sino.mudou.emit()
	return ""


static func pode_ir_pra_loja(id: String) -> bool:
	return not peca(id)["minha"]


## Do depósito da casa pra loja: vem no caminhão, como qualquer encomenda.
static func levar_pra_loja(id: String, loja: Loja) -> bool:
	if not deposito().has(id) or not pode_ir_pra_loja(id):
		return false
	deposito().erase(id)
	Jogo.encomendas.append(id)
	if loja != null and loja.entregas != null:
		loja.entregas.a_caminho.append({"id": id, "t": Entregas.ESPERA})
	Eventos.avisar(Dados.t("casa_foi_pra_loja", {"nome": nome_peca(id)}), "bom")
	Jogo.salvar()
	sino.mudou.emit()
	return true


static func pintar(tipo: String, id: String) -> bool:
	var e := estado()
	var d: Dictionary = dados()["pinturas" if tipo == "parede" else "pisos"].get(id, {})
	if d.is_empty() or e[tipo] == id:
		return false
	if not (e["tintas"] as Array).has(id):
		if not Jogo.gastar(float(d["preco"]), "moradia"):
			return false
		e["tintas"].append(id)
	e[tipo] = id
	Jogo.salvar()
	sino.mudou.emit()
	return true


# --- Aconchego ---------------------------------------------------------------------------------------------------

## Móvel repetido conta cada vez menos: o que deixa a casa gostosa é ter de tudo um pouco.
static func aconchego() -> int:
	var vistos := {}
	var s := 0.0
	for m: Dictionary in estado()["moveis"]:
		var id := str(m["id"])
		vistos[id] = int(vistos.get(id, 0)) + 1
		s += float(peca(id)["aconchego"]) / float(vistos[id]) + minf(float(m.get("vico", 0)), 5.0)
	return roundi(s)


## 0 a 5 estrelas; casa maior pede mais.
static func estrelas() -> int:
	return clampi(int(aconchego() / (36.0 + area(atual()) * 0.4)), 0, 5)


## Chamada quando ele termina de decorar: cada nível novo de aconchego vira um fato de verdade.
static func conferir_decoracao() -> void:
	var e := estado()
	var n := estrelas()
	if n > int(e["nivel_casa"]):
		e["nivel_casa"] = n
		if n >= 2:
			Acontecimentos.registrar("casa_decorada", {"moradia": atual(), "nome": nome(), "estrelas": n, "moveis": (e["moveis"] as Array).size()})
			Eventos.avisar(Dados.t("casa_mais_gostosa", {"n": n}), "bom")


# --- O dia em casa: tudo opcional, uma vez por dia, com um empurrãozinho no passo ---------------------------------

static func hoje() -> Dictionary:
	var e := estado()
	if int(e["dia"]) != Jogo.dia:
		e["dia"] = Jogo.dia
		e["hoje"] = {}
	return e["hoje"]


static func ja_fez(o_que: String) -> bool:
	return hoje().has(o_que)


static func fazer(o_que: String) -> bool:
	if ja_fez(o_que):
		return false
	hoje()[o_que] = true
	_bonus_dia = -1
	return true


## Quanto mais rápido ele anda hoje (Jogador): cochilo, café e banho somam um tiquinho cada.
static func disposicao() -> float:
	if _bonus_dia != Jogo.dia:
		_bonus_dia = Jogo.dia
		var n := 0
		if Jogo.extras.has("casa"):
			for o in ["cochilo", "cafe", "banho"]:
				n += 1 if ja_fez(o) else 0
		_bonus = 1.0 + float(dados()["disposicao"]) * n
	return _bonus


## Outro save entrou: o que estava guardado na memória não vale mais.
static func esquecer() -> void:
	_bonus_dia = -1


## Tirar o dia de folga: por que não dá ("" = dá). Só com a loja ainda fechada e nada pela metade.
static func motivo_folga(loja: Loja) -> String:
	if Jogo.dia < 2 or not Jogo.tutorial_feito or loja.dia_zero != null:
		return Dados.t("casa_folga_cedo")
	if Jogo.fase != "fechada" or not loja.clientes.is_empty():
		return Dados.t("casa_folga_aberta")
	if Jogo.dinheiro < float(Jogo.calcular_balanco()["contas"]):
		return Dados.t("casa_folga_contas")
	return ""


## Dormiu até o dia seguinte: o dia vira pelo caminho de sempre (contas, filiais, eventos), sem abrir a loja.
static func folgar(loja: Loja) -> bool:
	if motivo_folga(loja) != "":
		return false
	loja.proximo_dia(Jogo.calcular_balanco())
	return true


static func dias_da_horta() -> int:
	return maxi(0, int(dados()["horta_dias"]) - (Jogo.dia - int(estado()["horta"])))


## A colheita vai de verdade pro estoque da loja (ou vira um troco, se a loja não cozinha). Devolve o que saiu.
static func colher() -> String:
	if dias_da_horta() > 0:
		return ""
	estado()["horta"] = Jogo.dia
	for ing: String in ["tomate", "alface", "cebola", "pepino", "manjericao"]:
		if not Negocio.atual().eh_varejo() and Jogo.estoque_reserva.has(ing):
			Jogo.devolver_caixa_a_reserva(ing)
			return Dados.t("casa_colheu", {"ing": Dados.nome_ingrediente(ing)})
	Jogo.receber(18.0, "moradia")
	return Dados.t("casa_colheu_vendeu", {"v": AppKit.dinheiro(18.0)})


## O que a TV conta: só o que aconteceu mesmo (Acontecimentos) e o que está valendo no jogo agora.
static func noticias() -> Array[String]:
	var r: Array[String] = []
	var l := Acontecimentos.lista()
	for i in range(l.size() - 1, -1, -1):
		var f: Dictionary = l[i]
		var chave := "casa_tv_" + str(f["tipo"])
		if r.size() >= 4 or Jogo.dia - int(f["dia"]) > 3:
			break
		if Dados.textos.has(chave):
			var args := {}
			for k in f:
				args[k] = roundi(f[k]) if f[k] is float else f[k]
			var t := Dados.t(chave, args)
			if not t.contains("{") and not r.has(t):
				r.append(t)
	var jogada := DiaEspecial.jogada_rival()
	if jogada != "" and DiaEspecial.rival_aberto():
		r.append(Dados.t("casa_tv_rival", {"placa": Dados.t("rival_placa_" + jogada)}))
	r.append(Dados.t("casa_tv_dia", {"n": Jogo.dia, "estrelas": Dados.decimal(Jogo.reputacao)}))
	return r


## Convite: do 2º dia em diante, com o tutorial feito, enquanto ele não conheceu a casa.
static func convidar() -> bool:
	var e := estado()
	return not e["conheceu"] and not e["bilhete"] and Jogo.dia >= int(dados()["convite_dia"]) and Jogo.tutorial_feito


## O pino da casa fica no mapa e na porta depois do bilhete, até ele entrar uma vez.
static func pino_na_porta() -> bool:
	return estado()["bilhete"] and not estado()["conheceu"]
