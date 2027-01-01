class_name Servicos
extends RefCounted
## O trabalho de bancada das lojas de prateleira: encomendas do dia, aparelhos que o freguês traz e usados pra comprar.
## Cada ramo tem os seus em data/servicos/<ramo>.json: {id: {quem, precisa, paga, item, passos: [[passo, cfg], ...], sorteia}}.
## quem: "encomenda" (lista da bancada), "cliente" (alguém traz), "ambos", "vitrine" (o palco da loja, VitrineTema), "casa" (trabalho da própria loja: Higiene) ou "usado" (alguém quer vender). precisa: quantos serviços o
## jogador já fez nesse ramo pra este aparecer. estacao: o móvel que faz esse serviço (sem a chave, a bancada comum): sem ele montado
## na loja o serviço nem é oferecido. A prática em cada um (0 a 4 estrelas) paga mais e deixa o minijogo mais esperto.

const PRATICA := [2, 5, 10, 18]
const POR_DIA := 3
const NOTA_PAGA := {"perfeito": 1.3, "bom": 1.0, "torto": 0.6}

static var _dados: Dictionary = {}


static func do_ramo(ramo := "") -> Dictionary:
	if ramo == "":
		ramo = Jogo.ramo
	if not _dados.has(ramo):
		var cam := "res://data/servicos/%s.json" % ramo
		var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(cam)) if FileAccess.file_exists(cam) else {}
		_dados[ramo] = j if j is Dictionary else {}
	return _dados[ramo]


static func servico(id: String, ramo := "") -> Dictionary:
	return do_ramo(ramo).get(id, {})


static func nome(id: String) -> String:
	return Dados.t("sv_" + id)


## Desenho do serviço. Quem ainda não tem o próprio usa o do parente mais próximo.
const PARENTES := {"dobrar_uniformes": "dobrar_basicas", "dobrar_intimas": "dobrar_basicas", "separar_camisas": "dobrar_basicas", "separar_tamanhos": "dobrar_basicas",
	"casacos_inverno": "dobrar_basicas", "vestido_festa": "passar_camisa", "costurar_cosplay": "barra_calca", "travas_chuteira": "encher_bolas", "kit_time": "embrulho_luxo",
	"skate_usado": "montar_skate", "celular_bateria": "tela_celular", "celular_usado": "tela_celular", "notebook_quente": "limpar_pc", "solda_placa": "console_nao_liga",
	"jogo_usado": "testar_jogos", "console_usado": "console_nao_liga", "conferir_tabuleiro": "separar_cartas", "colecao_cartas": "separar_cartas", "restaurar_figura": "montar_figura",
	"figura_usada": "montar_figura", "presente_fa": "embrulho_luxo", "bolsa_usada": "embrulho_luxo"}

static func icone(id: String) -> String:
	var dele := "sv_" + str(PARENTES.get(id, id))
	return dele if dele != "sv_" and Visuais.icone(dele) != null else str(Negocio.atual().dados.get("icone", "acao_mexer"))


static func estado() -> Dictionary:
	var e := Jogo.extra("oficina")
	e.merge({"feitos": {}, "encomendas": {}, "usados": {}, "vitrines": {}, "agenda": {}})
	return e


## As estações que o nível já deixa comprar e esta loja ainda não tem.
static func estacoes_pra_comprar() -> Array:
	var tem := estacoes()
	return (Dados.construcao["pecas"] as Dictionary).keys().filter(func(p):
		var d := Dados.peca(p)
		return str(d.get("script", "")) == "bancada_servico" and d.get("estacao", false) and d.has("ramos") and (d["ramos"] as Array).has(Jogo.ramo) and not tem.has(p) and Jogo.movel_liberado(p))


## Quantas vezes já fez este serviço.
static func feitos(id: String) -> int:
	return int(estado()["feitos"].get(id, 0))


static func feitos_no_ramo() -> int:
	var n := 0
	for id: String in do_ramo():
		n += feitos(id)
	return n


static func estrelas(id: String) -> int:
	return PRATICA.filter(func(m): return feitos(id) >= m).size()


static func liberado(id: String) -> bool:
	if servico(id).get("espera", false):  # pronto, mas fora de cartaz
		return false
	return Jogo.demo or feitos_no_ramo() >= int(servico(id).get("precisa", 0))


## O móvel onde este serviço se faz.
static func estacao_de(id: String) -> String:
	return str(servico(id).get("estacao", "bancada_servico"))


## As estações montadas nesta loja.
static func estacoes() -> Array:
	var r: Array = []
	for p: Dictionary in Jogo.layout.get("pecas", []):
		var id := str(p.get("id", ""))
		if not r.has(id) and str(Dados.peca(id).get("script", "")) == "bancada_servico":
			r.append(id)
	return r


## Os serviços que um móvel destrava (pra Obra contar o que a pessoa ganha comprando).
static func da_estacao(peca: String, ramo := "") -> Array:
	return do_ramo(ramo).keys().filter(func(id): return str(do_ramo(ramo)[id].get("estacao", "bancada_servico")) == peca and not do_ramo(ramo)[id].get("espera", false))


static func lista(quem: String) -> Array:
	var tem := estacoes()
	return do_ramo().keys().filter(func(id): return liberado(id) and tem.has(estacao_de(id)) and (servico(id)["quem"] == quem or (servico(id)["quem"] == "ambos" and quem in ["encomenda", "cliente"])))


static func _unidade() -> String:
	return str(Imperio.atual())


## As encomendas de hoje desta loja: [{id, feito}]. Troca todo dia; no Demo & Testes ficam todas à mão.
static func encomendas() -> Array:
	if Jogo.demo:
		return do_ramo().keys().filter(liberado).map(func(id): return {"id": id, "feito": false})
	var e: Dictionary = estado()["encomendas"]
	var meu: Dictionary = e.get(_unidade(), {})
	if int(meu.get("dia", -1)) != Jogo.dia or str(meu.get("ramo", "")) != Jogo.ramo:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("%d|%s|%s" % [Jogo.dia, _unidade(), Jogo.ramo])
		var ids := lista("encomenda")
		var r: Array = []
		var quantas := POR_DIA + maxi(estacoes().size() - 1, 0)  # cada estação a mais traz trabalho
		while r.size() < quantas and not ids.is_empty():
			var id: String = ids[rng.randi() % ids.size()]
			ids.erase(id)
			r.append({"id": id, "feito": false})
		meu = {"dia": Jogo.dia, "ramo": Jogo.ramo, "lista": r}
		e[_unidade()] = meu
	return meu["lista"]


static var pedido := {}  # o PedidoCabelo (ou PedidoUnhas) do serviço que está terminando agora, pra quem ouve Eventos.servico_feito


# --- Um trabalho ----------------------------------------------------------------------------------

## Sorteia os detalhes ("$defeito", "$cor"...) e devolve o trabalho pronto pra jogar.
static func criar(id: String, dificuldade := -1.0) -> Dictionary:  # os passos já saem prontos: nada é sorteado no meio do serviço
	var s := servico(id)
	var sorte := sortear(id)
	var dif := estrelas(id) / 4.0 if dificuldade < 0.0 else dificuldade
	var passos: Array = []
	for p: Array in s.get("passos", []):
		var cfg: Dictionary = _trocar((p[1] if p.size() > 1 else {}), sorte)
		cfg["dif"] = dif
		passos.append([str(p[0]), cfg])
	return {"id": id, "passos": passos, "sorte": sorte, "notas": [], "i": 0, "dif": dif, "fala": 1 + randi() % 2}


static func sortear(id: String) -> Dictionary:
	var sorte := {}
	var o: Dictionary = servico(id).get("sorteia", {})
	for k: String in o:
		sorte[k] = (o[k] as Array).pick_random()
	return sorte


static func _trocar(v: Variant, sorte: Dictionary) -> Variant:
	if v is String and v.begins_with("$"):
		return sorte.get(v.trim_prefix("$"), v)
	if v is Array:
		return v.map(func(x): return _trocar(x, sorte))
	if v is Dictionary:
		var r := {}
		for k in v:
			r[k] = _trocar(v[k], sorte)
		return r
	return v


static func mini(passo: String) -> MiniOficina:
	match passo:
		"joia": return MiniJoia.new()
		"encher": return MiniEncher.new()
		"parafusos": return MiniParafusos.new()
		"pecas": return MiniPecas.new()
		"defeito": return MiniDefeito.new()
		"esfregar": return MiniEsfregar.new()
		"dobra": return MiniDobra.new()
		"ordenar": return MiniOrdenar.new()
		"separar": return MiniSeparar.new()
		"traco": return MiniTraco.new()
		"lupa": return MiniLupa.new()
		"teste": return MiniTesteJogo.new()
		"conferir": return MiniConferir.new()
		"pintar": return MiniPintar.new()
		"escolher": return MiniEscolher.new()
		"ponto": return MiniPonto.new()
		"ritmo": return MiniRitmo.new()
		"cabos": return MiniCabos.new()
		"memoria": return MiniMemoria.new()
		"equilibrio": return MiniEquilibrio.new()
		"sequencia": return MiniSequencia.new()
		"posicionar": return MiniPosicionar.new()
		"vitrine": return MiniPalco.new()
		"corte": return MiniCorte.new()
		"maquina": return MiniMaquina.new()
		"botao": return MiniBotao.new()
		"ziper": return MiniZiper.new()
		"rasgo": return MiniRemendo.new()
		"ajuste": return MiniAjuste.new()
		"avaliar": return MiniAvaliarJoia.new()
		"hig_lavar": return MiniHigLavar.new()
		"hig_envelope": return MiniHigEnvelope.new()
		"hig_autoclave": return MiniHigAutoclave.new()
		"hig_tira": return MiniHigTira.new()
	push_error("Servicos: passo desconhecido " + passo)
	return null


static func nota(t: Dictionary) -> String:
	return MiniJogo.media(t["notas"]) if not t["notas"].is_empty() else "torto"


static func valor(id: String, n := "bom") -> float:
	return snappedf(float(servico(id).get("paga", 20)) * (1.0 + 0.12 * estrelas(id)) * float(NOTA_PAGA[n]) * EventosRamo.paga(id), 0.5)


## Terminou o serviço: prática, experiência e aviso pra quem quiser contar (missões). Devolve quanto vale.
static func terminar(t: Dictionary) -> float:
	var id := str(t["id"])
	var n := nota(t)
	var antes := estrelas(id)
	var paga := valor(id, n)
	estado()["feitos"][id] = feitos(id) + 1
	Jogo.contar("servicos")
	Progressao.ganhar("servico", 1, "", float(servico(id).get("xp", 18)) * {"perfeito": 1.5, "bom": 1.1, "torto": 0.6}[n])
	if t.has("estilo"):
		paga = snappedf(paga * PedidoEstilo.fator(t["estilo"]), 0.5)
		PedidoEstilo.terminar(t["estilo"])
	pedido = t.get("cabelo", t.get("unhas", t.get("estilo", {})))
	Eventos.servico_feito.emit(id, n)
	pedido = {}
	if estrelas(id) > antes:
		Eventos.avisar(Dados.t("of_pratica", {"nome": nome(id), "n": estrelas(id)}), "bom")
	return paga


# --- Usados ---------------------------------------------------------------------------------------

static func usados() -> Array:
	var u: Dictionary = estado()["usados"]
	if not u.has(_unidade()):
		u[_unidade()] = []
	return u[_unidade()]


static func guardar_usado(nome_item: String, vale: float) -> void:
	usados().append({"nome": nome_item, "vale": vale, "novo": false})


## Um freguês que está pagando pode levar um usado junto. Devolve o que ele pagou por ele (0 = não levou).
static func vender_usado(rng: RandomNumberGenerator) -> float:
	if usados().is_empty() or rng.randf() > 0.35:
		return 0.0
	var u: Dictionary = usados().pop_at(rng.randi() % usados().size())
	Eventos.avisar(Dados.t("of_usado_vendido", {"nome": Dados.t(str(u["nome"])), "v": Dados.reais(float(u["vale"]))}), "bom")
	return float(u["vale"])


## Restaurar vale um quarto a mais: usa os mesmos minijogos de limpeza.
static func restaurar(u: Dictionary, n: String) -> void:
	u["novo"] = true
	u["vale"] = snappedf(float(u["vale"]) * {"perfeito": 1.35, "bom": 1.22, "torto": 1.08}[n], 1.0)
