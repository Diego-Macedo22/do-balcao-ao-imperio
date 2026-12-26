extends EventoVivo
## Uma barraca se instala na calçada com três ofertas pela metade do preço, do que esta loja usa.

var ofertas: Array = []  # [{nome, icone, imagem, n, cheio, preco, levou, por: Callable}]
var _lugar := Vector3.ZERO


func comecar() -> void:
	_lugar = ponto_da_calcada(2.2, 1.5)
	var no := Node3D.new()
	add_child(no)
	no.position = _lugar
	no.add_child(Visuais._instanciar("res://assets/modelos/mundo/barraca.glb"))
	var feirante := CoisaMissao.gente("rafa")
	feirante.position = Vector3(0, 0, -0.62)
	no.add_child(feirante)
	Visuais.animar(feirante, "parado")
	var solido := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(1.95, 1.1, 1.0)
	cs.shape = b
	cs.position.y = 0.55
	solido.add_child(cs)
	no.add_child(solido)
	PontoToque.criar(no, Vector3(2.2, 1.8, 1.8), Vector3(0, 0.9, 0.2), func(): return Dados.t("mv_ev_feira_acao"), func(_j): _abrir())
	pino("evento_feira", Vector3(0, 2.55, 0), no).pixel_size = 0.0030
	avisa_fim = false
	_montar_ofertas()


func _montar_ofertas() -> void:
	var desc := float(cfg["desconto"])
	if Negocio.atual().eh_varejo():
		var ids := Mercadoria.produtos().map(func(p): return str(p["id"]) if p is Dictionary else str(p))
		ids.shuffle()
		for id: String in ids.slice(0, 3):
			var q := maxi(Mercadoria.lote(id), 1)
			var cheio := Mercadoria.custo(id) * q
			ofertas.append({"nome": Mercadoria.nome(id), "icone": "setor_" + str(Mercadoria.produto(id)["setor"]), "n": q, "cheio": cheio, "preco": snappedf(cheio * desc, 0.5), "levou": false,
				"por": func():
					for k: String in Fornecedores.grade_de_compra(id, q):
						Mercadoria.por(k)})
	else:
		var ings := Jogo.ingredientes_em_uso().filter(func(i): return Projetos.custo_caixa(i) > 0.0)
		ings.shuffle()
		for ing: String in ings.slice(0, 3):
			var cheio := Projetos.custo_caixa(ing)
			ofertas.append({"nome": Dados.nome_ingrediente(ing), "icone": ing, "n": int(Dados.produtos.get(ing, {}).get("unidades_caixa", 10)), "cheio": cheio, "preco": snappedf(cheio * desc, 0.5), "levou": false,
				"por": func(): Jogo.devolver_caixa_a_reserva(ing)})


func comprar(i: int) -> bool:
	var o: Dictionary = ofertas[i]
	if bool(o["levou"]) or not Jogo.gastar(float(o["preco"]), "compras"):
		return false
	o["levou"] = true
	(o["por"] as Callable).call()
	Visuais.tocar("pop_ui")
	n += 1
	return true


func _abrir() -> void:
	var t := TelaFeira.new()
	t.loja = loja
	t.feira = self
	loja.abrir_tela(t)


## Fechou a barraca (acabou o tempo ou levou as três): quem aproveitou ganhou o dia.
func passo(_dt: float) -> void:
	if not ofertas.is_empty() and ofertas.all(func(o): return o["levou"]):
		mundo.terminar_evento(true)


func andar(dt: float) -> void:
	if resta - dt <= 0.0 and n > 0:
		mundo.terminar_evento(true)
	else:
		super(dt)


func alvo() -> Variant:
	return _lugar
