class_name Escola
extends RefCounted
## O que o jogador já aprendeu, e quem ensina o quê: a família (data/familia.json) são os primeiros clientes, e cada visita
## traz UMA coisa nova. Enquanto a lição de uma coisa não foi dada, ninguém pede essa coisa: primeiro se apresenta, depois
## se cobra. Só vale pra carreira que começou aprendendo ("ativa"); quem disse que já sabe jogar, save antigo e as lojas de
## prateleira não passam por aqui.
##
## O estado mora em Jogo.extra("escola"): {ativa, feitas: {visita: dia}, boas_vindas, primeira_nota, erros: {tipo: vezes}}.

const DO_COMECO := ["burger", "x_burger", "x_salada"]  # quem diz que já sabe jogar já sabe estas
const PASSOS_MAX_NOVIDADE := 1  # receita nova por vez, no máximo


static func estado() -> Dictionary:
	return Jogo.extra("escola")


static func ativa() -> bool:
	return bool(Jogo.extras.get("escola", {}).get("ativa", false))


## A carreira começa aprendendo (Loja chama quando o tutorial da cozinha entra).
static func matricular() -> void:
	if ativa():
		return
	estado()["ativa"] = true
	if not estado().has("feitas"):
		estado()["feitas"] = {}
	Ritmo.novo_dia()


## "Já sei jogar": nada de lição, tudo aberto desde já.
static func dispensar() -> void:
	estado()["ativa"] = false
	Ritmo.novo_dia()


# --- Visitas --------------------------------------------------------------------------------------

static func visitas() -> Array:
	return Dados.familia.get("visitas_praia" if na_praia() else "visitas", [])


static func na_praia() -> bool:
	return Jogo.ramo == "quiosque" and Jogo.ramo_inicial == "quiosque"


static func visita(id: String) -> Dictionary:
	for v in Dados.familia.get("visitas", []) + Dados.familia.get("visitas_praia", []):
		if str(v["id"]) == id:
			return v
	return {}


static func feita(id: String) -> bool:
	return (estado().get("feitas", {}) as Dictionary).has(id)


static func concluir(id: String) -> void:
	if not estado().has("feitas"):
		estado()["feitas"] = {}
	if not feita(id):  # refazer uma aula não conta como novidade de hoje
		estado()["feitas"][id] = Jogo.dia


## A lição foi dada? Quem não está na escola já sabe tudo.
static func sabe(licao: String) -> bool:
	if not ativa():
		return true
	for v in visitas():
		if str(v["licao"]) == licao:
			return feita(str(v["id"]))
	return true


## As visitas do primeiro dia que ainda faltam, na ordem.
static func do_primeiro_dia() -> Array:
	return visitas().filter(func(v): return int(v["dia"]) <= 1 and not feita(str(v["id"]))).map(func(v): return str(v["id"]))


## Quem da família vem agora ("" = ninguém): a próxima lição, se o jogador já teve chance de praticar a anterior.
## Não é só o calendário: conta quantos clientes ele serviu e se o último dia foi bem (Ritmo.sufoco).
static func proxima(loja: Node = null) -> String:
	if not ativa() or not Jogo.tutorial_feito:
		return ""
	for v in visitas():
		var id := str(v["id"])
		if feita(id):
			continue
		if not pode_vir(v, loja):
			if v.has("precisa") and loja != null and not _tem(loja, str(v["precisa"])):
				continue  # a loja não tem a máquina: a visita espera, sem trancar as outras
			return ""
		return id
	return ""


static func pode_vir(v: Dictionary, loja: Node = null) -> bool:
	if v.has("depois_de") and not feita(str(v["depois_de"])):
		return false
	if Jogo.dia < int(v["dia"]) or atendidos() < int(v.get("atendidos", 0)):
		return false
	if v.has("precisa") and loja != null and not _tem(loja, str(v["precisa"])):
		return false
	# uma novidade por dia: a lição de ontem é praticada antes da próxima
	return not (estado().get("feitas", {}) as Dictionary).values().any(func(d): return int(d) == Jogo.dia) or int(v["dia"]) <= 1


static func _tem(loja: Node, peca: String) -> bool:
	var o = loja.get(peca)
	return o != null and is_instance_valid(o)


## Esta loja consegue fazer o pedido da visita agora? O relógio espera durante a aula: sem ingrediente ou sem chapa ela não acabaria.
static func da_pra_servir(id: String, loja: Node) -> bool:
	var receita: Dictionary = Dados.ramo(Jogo.ramo).get("cardapio", {}).get(str(visita(id).get("receita", "")), {})
	var pede: Array = (receita.get("ingredientes", []) as Array).duplicate()
	if bool(visita(id).get("fritas", false)):
		pede.append("batata")
	return not receita.is_empty() and _tem(loja, "bancada") and _tem(loja, "chapa") and pede.all(func(i): return int(Jogo.estoque_estacao.get(i, 0)) >= 2)


## Quantos clientes o jogador já serviu na carreira.
static func atendidos() -> int:
	return int(Jogo.contadores.get("atendidos", 0))


## As visitas que dá pra refazer agora (TelaAjuda): as que já vieram; quem começou sabendo pode chamar qualquer uma.
static func pra_rever(loja: Node) -> Array:
	return visitas().filter(func(v): return (feita(str(v["id"])) or not ativa()) and (not v.has("precisa") or _tem(loja, str(v["precisa"])))).map(func(v): return str(v["id"]))


# --- A pessoa ---------------------------------------------------------------------------------------

## A visita no formato de um cliente fixo (Cliente.fixo): modelo, retrato, falas. Nunca perde a paciência.
static func pessoa(id: String) -> Dictionary:
	var v := visita(id)
	if v.is_empty():
		return {}
	var falas := {}
	for momento in ["chegou", "esperando", "recebeu", "demorou", "voltou"]:
		var chave := "fam_%s_%s" % [id, momento]
		if Dados.textos.has(chave):
			falas[momento] = [Dados.t(chave)]
	return {"id": "fam_" + id, "familia": id, "nome": nome(id), "modelo": v["modelo"], "retrato": "assets/ui/clientes_fixos/%s.png" % v["retrato"],
		"coracoes": 5, "ritmo_paciencia": 0.0, "falas": falas}


static func nome(id: String) -> String:
	return Dados.t("fam_%s_nome" % id)


static func retrato(id: String) -> Texture2D:
	return ClientesFixos.retrato({"retrato": "assets/ui/clientes_fixos/%s.png" % visita(id).get("retrato", "")})


static func pedido(id: String) -> Pedido:
	var v := visita(id)
	var p := Pedido.new()
	p.receita = str(v["receita"])
	p.sem = (v.get("sem", []) as Array).duplicate()
	p.mais.clear()
	p.fritas = bool(v.get("fritas", false))
	p.fala = "%s: %s" % [nome(id), Dados.t("fam_%s_chegou" % id)]
	return p


## Depois das lições, a família volta de vez em quando como freguesa (e lembra do primeiro dia). "" = hoje não.
static func quem_volta(rng: RandomNumberGenerator, presentes: Array, loja: Node = null) -> String:
	var cfg: Dictionary = Dados.familia.get("volta", {})
	if not ativa() or Jogo.dia < int(cfg.get("a_partir_do_dia", 4)) or rng.randf() >= float(cfg.get("chance", 0.1)):
		return ""
	var vieram: Dictionary = estado().get("voltou", {})
	var livres := visitas().map(func(v): return str(v["id"])).filter(func(id): return feita(id) and int(vieram.get(id, 0)) != Jogo.dia and not presentes.has("fam_" + id) \
		and (loja == null or (da_pra_servir(id, loja) and (not visita(id).has("precisa") or _tem(loja, str(visita(id)["precisa"]))))))  # nunca pede o que a loja não tem
	if livres.is_empty():
		return ""
	var id: String = livres[rng.randi() % livres.size()]
	vieram[id] = Jogo.dia
	estado()["voltou"] = vieram
	return id


# --- O que os clientes podem pedir -------------------------------------------------------------------

## Tira da lista as receitas cuja lição ainda não foi dada. Nunca devolve vazio.
static func filtrar_receitas(lista: Array) -> Array:
	if not ativa():
		return lista
	var trancadas: Array = []
	for v in visitas():
		if not feita(str(v["id"])) and str(v["licao"]) == str(v["receita"]):
			trancadas.append(str(v["receita"]))
	var livres := lista.filter(func(r): return not trancadas.has(r))
	return livres if not livres.is_empty() else lista


## Acerta um pedido sorteado pro que o jogador já viu: sem lição de "sem X", ninguém pede sem X; e no máximo uma
## coisa que ele nunca fez por pedido.
static func ajustar(p: Pedido) -> void:
	if not ativa():
		return
	p.mais.clear()  # na escola, o lanche é o da receita
	if not sabe("sem"):
		p.sem.clear()
	if not sabe("fritas"):
		p.fritas = false
	var novidades := 0 if ja_fez(p.receita) else 1
	if p.bebida != "" and (not sabe("limpeza") or (not ja_viu("bebida") and novidades >= PASSOS_MAX_NOVIDADE)):
		p.bebida = ""
	elif p.bebida != "" and not ja_viu("bebida"):
		novidades += 1
	if p.extra != "" and (not sabe("sem") or (not ja_viu("extra") and novidades >= PASSOS_MAX_NOVIDADE)):
		p.extra = ""


static func ja_viu(mecanica: String) -> bool:
	return bool(estado().get("viu", {}).get(mecanica, false))


## O pedido saiu com isso: a mecânica deixou de ser novidade.
static func praticou(p: Pedido) -> void:
	if not ativa():
		return
	var viu: Dictionary = estado().get("viu", {})
	if p.bebida != "":
		viu["bebida"] = true
	if p.extra != "":
		viu["extra"] = true
	if p.fritas:
		viu["fritas"] = true
	estado()["viu"] = viu


## Já serviu essa receita bem feita?
static func ja_fez(receita: String) -> bool:
	return int(Jogo.maestria.get(receita, 0)) > 0


## O professor acompanha dentro da bancada: lição em andamento, ou a primeira vez de uma receita (em qualquer carreira,
## se as dicas estão ligadas). Quem já domina não vê de novo.
static func acompanha(p: Pedido) -> bool:
	if p == null or not bool(Dados.cfg("tutorial", true)) or not Jogo.dicas_ligadas or ja_fez(p.receita):
		return false
	return ativa() or not p.receita in DO_COMECO


## Os sistemas que pesam (rival, fiscal, eventos, crítico) esperam o jogador ter as lições e um pouco de prática.
static func ainda_aprendendo() -> bool:
	if not ativa():
		return false
	if Jogo.dia < 8 and proxima() != "":  # hoje tem visita: uma novidade de cada vez
		return true
	return atendidos() < int(Dados.cfg("ritmo", {}).get("atendidos_pra_desafios", 16)) or not sabe("sem")


## Um erro cometido: conta por tipo (Diagnostico), pra ajuda voltar no que o jogador erra mais.
static func errou(tipo: String) -> void:
	for onde: Dictionary in [estado(), Jogo.registro]:
		var e: Dictionary = onde.get("erros", {})
		e[tipo] = int(e.get(tipo, 0)) + 1
		onde["erros"] = e


# --- Ajudas durante a lição -------------------------------------------------------------------------

## Enquanto a visita ensina, a comida espera no fogo: ninguém queima a primeira carne da vida lendo o cartão.
static func segura_fogo(loja: Node) -> bool:
	return loja is Loja and (loja as Loja).professor() != null


## O bilhete da família no fim do dia: {id, texto, dica}. A dica fala do erro que mais apareceu hoje. {} = hoje não tem.
static func bilhete() -> Dictionary:
	var quem := ["", "mae", "vo", "tio", "primo", "prima", "sobrinho"]
	if not ativa() or na_praia() or Jogo.dia >= quem.size():
		return {}
	var id: String = quem[Jogo.dia]
	var r := {"id": id, "texto": Dados.t("bilhete_%d" % Jogo.dia, {"nome": Jogo.nome_jogador if Jogo.nome_jogador != "" else Dados.t("bilhete_querido")}), "dica": ""}
	var pior := ""
	var hoje: Dictionary = Jogo.registro.get("erros", {})
	for tipo in hoje:
		if int(hoje[tipo]) >= 2 and int(hoje[tipo]) > int(hoje.get(pior, 0)):
			pior = tipo
	if pior != "" and Dados.textos.has("bilhete_dica_" + pior):
		r["dica"] = Dados.t("bilhete_dica_" + pior)
	return r


# --- A cara deles -----------------------------------------------------------------------------------

static var _tintas := {}  # visita -> material


## Repinta quadrados da paleta do boneco (data/familia.json, "tinta") pra ele bater com o retrato.
static func tingir(corpo: Node3D, id: String) -> void:
	var tinta: Dictionary = visita(id).get("tinta", {})
	if tinta.is_empty() or corpo == null:
		return
	for mi: MeshInstance3D in corpo.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		for s in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(s) as StandardMaterial3D
			if m == null or m.albedo_texture == null or m.albedo_texture.get_width() != 512:
				continue
			if not _tintas.has(id):
				var img := m.albedo_texture.get_image().duplicate() as Image
				if img.is_compressed():
					img.decompress()
				img.clear_mipmaps()
				img.convert(Image.FORMAT_RGB8)
				var lado := Vector2i(img.get_width() / 8, img.get_height() / 4)
				for q: String in tinta:
					Aparencia._repintar(img, Rect2i(Vector2i(int(q.get_slice(",", 0)), int(q.get_slice(",", 1))) * lado, lado), Color(str(tinta[q])))
				var novo := m.duplicate() as StandardMaterial3D
				novo.albedo_texture = ImageTexture.create_from_image(img)
				_tintas[id] = novo
			mi.set_surface_override_material(s, _tintas[id])
	Roupa.vestir(corpo)
