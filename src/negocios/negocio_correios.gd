class_name NegocioCorreios
extends NegocioVarejo
## Empresa de correios: vive do frete (Correio) e vende caixa, fita e cartão-postal na frente (o motor de varejo). A unidade sem o
## jogador recebe, embala, separa e despacha com a equipe que tem, e o que não deu tempo fica lá, pacote por pacote.

const MONTAR_LEVA := ["mesa_embalar", "gaiola_postal", "estante_retirada", "balanca_postal"]  # sem isto não se despacha nada


func criar_loja() -> Loja:
	return LojaCorreios.new()


func cargos_do_salao() -> Array:
	return ["atendente"]


func cobre(cargo: String, funcao: String) -> bool:
	return cargo == funcao


func limite_cargo(cargo: String, layout: Dictionary) -> int:
	var n := {"caixa": 0, "embalar": 0, "gaiola": 0}
	for e in layout.get("pecas", []):
		var p := Dados.peca(str(e.get("id", "")))
		var papel := str(p.get("papel", ""))
		if n.has(papel) and str(p.get("script", "")) != "caixa_expresso":
			n[papel] += 1
	match cargo:
		"atendente": return maxi(int(n["caixa"]), 1)
		"separador": return clampi(int(n["embalar"]) * 2, 1, 6)
		"carteiro": return clampi(1 + int(n["gaiola"]) / 5, 1, 3)
		"zelador": return super(cargo, layout)
	return 1


func equipe_minima(por_cargo: int) -> Dictionary:
	return {"atendente": por_cargo, "separador": por_cargo, "carteiro": 1, "zelador": 1}


func comecar_carreira(preparo: String) -> void:
	super(preparo)
	if preparo != "montar":
		return
	for e in Dados.layout_inicial(ramo).get("pecas", []):
		if str(e["id"]) in MONTAR_LEVA:
			Jogo.layout["pecas"].append(e)


func montar_demo() -> void:
	super()
	var e := Correio.estado()
	e["equip"] = ["digital"]
	e["enviados"] = 30


## A primeira vez da unidade: papelaria na prateleira e o básico de embalar no estoque.
func preparar_unidade() -> void:
	var nova := float(Mercadoria.estado().get("verba_inicial", 0.0)) > 0.0
	super()
	if nova or not Mercadoria.estado().has("correio"):
		for par in [["caixa_p", 8], ["caixa_m", 8], ["caixa_g", 5], ["fita", 2], ["bolha", 3]]:
			Mercadoria.por(Mercadoria.chave(par[0], 0, "U"), par[1])
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		Correio.estado()
		for i in 3:  # já tem encomenda esperando dono
			Correio.por(Correio.chegar(rng), "chao", "", Correio.lugar_na_calcada(i))


# --- O dia sem o jogador ----------------------------------------------------------------------------

func _vaga_gaiola() -> int:
	var n := 0
	for e in Jogo.layout.get("pecas", []):
		n += int(Dados.peca(str(e["id"])).get("cabe", 0)) if str(Dados.peca(str(e["id"])).get("papel", "")) == "gaiola" else 0
	return n


func abrir_dia(ctx: Dictionary) -> void:
	var r: Dictionary = ctx["r"]
	var g: Dictionary = ctx["gerente"]
	preparar_unidade()
	Correio.recolher(Vector3(0, 0, 0))
	Fornecedores.chegar()
	for cx: Dictionary in (Mercadoria.estado()["caixas"] as Array).duplicate():
		if not g.is_empty() or not _de(["separador"]).is_empty():
			Fornecedores.guardar(str(cx["id"]))
	var efic := Imperio.eficiencia_do_dia(ctx)
	if not g.is_empty() or not _de(["separador"]).is_empty():
		Mercadoria.organizar(true)
		Mercadoria.repor_tudo()
	if _de(["atendente"]).is_empty() and g.is_empty():
		Imperio._fato(r, "rel_cor_sem_atendente", "ruim")
	if _de(["carteiro"]).is_empty() and g.is_empty():
		Imperio._fato(r, "rel_cor_sem_carteiro", "ruim")
	(ctx["plano"] as Dictionary).merge({"efic": efic, "demanda": Imperio.demanda_do_dia(ctx) * Correio.num("demanda"), "fila": 0, "foi": 0, "sobra": [0.0, 0.0, 0.0]}, true)


func servir(ctx: Dictionary, de: float, ate: float) -> void:
	var r: Dictionary = ctx["r"]
	var plano: Dictionary = ctx["plano"]
	var rng: RandomNumberGenerator = ctx["rng"]
	var gerente := 0.0 if (ctx["gerente"] as Dictionary).is_empty() else 1.0
	var tempo := ate - de
	var efic := float(plano["efic"])
	var sobra: Array = plano["sobra"]
	var renda := 0.5 + 0.5 * float((ctx["lugar"] as Dictionary).get("renda", 1.0))
	var atende := (_rende(_de(["atendente"]), Correio.num("atende_base"), Correio.num("atende_por_nota"), de, ate) + 9.0 * gerente * tempo) * efic + float(sobra[0])
	atende = minf(atende, float(Imperio.porte(str(ctx["u"]["porte"])).get("lugares", 40)) * tempo + float(sobra[0]))
	var separa := (_rende(_de(["separador"]), Correio.num("separa_base"), Correio.num("separa_por_nota"), de, ate) + 6.0 * gerente * tempo) * efic + float(sobra[1])
	var leva := (_rende(_de(["carteiro"]), Correio.num("leva_base"), Correio.num("leva_por_nota"), de, ate) + 5.0 * gerente * tempo) * efic + float(sobra[2])
	var oficio := 0.0
	var gente := _de(["atendente", "separador"])
	for f in gente:
		oficio += Carreira.nota(f) / 100.0 / gente.size()
	# --- primeiro o que já estava parado (inclusive o que o jogador deixou pela metade)
	for p: Dictionary in Correio.pacotes().values():
		if p["etapa"] == "chegada" and p["onde"] == "chao" and separa >= 0.3:
			separa -= 0.3
			Correio.por(p, "estante")
		elif p["etapa"] == "recebido" and separa >= 1.0:
			separa -= 1.0
			_embala(p, oficio, rng)
	var clientes := 0
	var perdidos := 0
	var vendas := 0.0
	var notas := 0.0
	for n in _quantos(ctx, float(plano["demanda"]), de, ate):
		var x := rng.randf()
		if atende < 1.0:
			plano["fila"] = int(plano["fila"]) + 1
			perdidos += 1
			continue
		atende -= 1.0
		if x < Correio.num("enviar"):
			var p := Correio.receber(Correio.sortear(rng))
			p["preco"] = snappedf(float(p["preco"]) * renda, 0.5)
			p["nota"] = 3.6 + 1.2 * oficio
			vendas += float(p["preco"])
			if separa >= 1.0:
				separa -= 1.0
				_embala(p, oficio, rng)
			else:
				Correio.por(p, "chao", "", Vector3(-2.6 + 0.5 * (n % 5), 0, -1.6 + 0.45 * ((n / 5) % 3)))
		elif x < Correio.num("enviar") + Correio.num("retirar") and not Correio.em("estante").is_empty():
			Correio.tirar(Correio.em("estante")[0])
			Correio.hoje("retirados", 1)
		else:
			var v := _compra(rng)
			if v <= 0.0:
				perdidos += 1
				continue
			vendas += v * renda
		clientes += 1
		var nota := clampf(3.3 + oficio * 1.4 + float(ctx["u"].get("condicao", 100.0)) / 100.0 * 0.5 + rng.randf_range(-0.8, 0.5), 0.5, 5.0)
		notas += nota
		Jogo.reputacao = clampf(Jogo.reputacao * 0.985 + nota * 0.015, 0.0, 5.0)
	# --- a van: o que está na gaiola vai, até onde o carteiro dá conta
	var no_dia := 0
	for p: Dictionary in Correio.em("gaiola") + Correio.em("van"):
		if leva < 1.0:
			break
		leva -= 1.0
		no_dia += 1
		Correio.por(p, "van", str(p["lugar"]))
	if no_dia > 0:
		Correio.despachar()
	plano["foi"] = int(plano["foi"]) + no_dia
	plano["sobra"] = [atende, separa, leva].map(func(s): return clampf(s, 0.0, 1.0))
	Jogo.reputacao = clampf(Jogo.reputacao - perdidos * 0.01, 0.3, 5.0)
	vendas = snappedf(vendas, 0.01)
	r["clientes"] = int(r["clientes"]) + clientes
	r["perdidos"] = int(r["perdidos"]) + perdidos
	r["vendas"] = float(r["vendas"]) + vendas
	r["soma_notas"] = float(r["soma_notas"]) + notas
	Mercadoria.hoje()["clientes"] = int(Mercadoria.hoje()["clientes"]) + clientes
	Jogo.dinheiro += vendas


func _embala(p: Dictionary, oficio: float, rng: RandomNumberGenerator) -> void:
	var certo := rng.randf() < 0.93 + 0.07 * oficio
	Correio.embalar(p, str(p["tam"]), p["fragil"] and certo, "bom", str(p["destino"]))
	if p.has("duvida"):
		Correio.conferida(p, rng.randf() < 0.6 + 0.4 * oficio)
	Correio.por(p, "gaiola" if not Correio.gigante(p) else "van", str(p["destino"]))


## Quem entrou só pela papelaria: escolhe da prateleira e paga.
func _compra(rng: RandomNumberGenerator) -> float:
	var f := Fregues.sortear(rng)
	var v := 0.0
	for i in int(f["itens"]):
		var op := Fregues.escolher(f, Mercadoria.opcoes(), rng)
		if op.is_empty():
			break
		var id := str(op["p"])
		if rng.randf() < Fregues.chance(f, id, 0.3) and Mercadoria.pegar(op, Fregues.tamanho(f, id)):
			Mercadoria.registrar_venda(id, Mercadoria.preco(id))
			v += Mercadoria.preco(id)
			Fregues.levou(f, id)
	return v


func resumir(ctx: Dictionary) -> void:
	var plano: Dictionary = ctx["plano"]
	if int(plano.get("fila", 0)) > 2:
		Imperio._fato(ctx["r"], "rel_cor_fila", "ruim", {"n": int(plano["fila"])})
	if int(plano.get("foi", 0)) > 0:
		Imperio._fato(ctx["r"], "rel_cor_despachou", "bom", {"n": int(plano["foi"])})
	plano["fila"] = 0
	plano["foi"] = 0


func encerrar_dia(ctx: Dictionary) -> void:
	var parados := Correio.pacotes().values().filter(func(p): return p["etapa"] in ["recebido", "pronto"]).size()
	if parados > 6:
		Imperio._fato(ctx["r"], "rel_cor_parados", "ruim", {"n": parados})
	var multas := Correio.virar_dia(ctx["rng"], false)
	Mercadoria.hoje()["cmv"] = float(Mercadoria.hoje()["cmv"]) + multas
	super(ctx)
