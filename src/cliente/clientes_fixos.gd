class_name ClientesFixos
extends RefCounted
## Clientes fixos da Marin (data/clientes_fixos.json): nome, modelo, corações, ritmo da paciência,
## pedido favorito, modificação e falas próprias. Aparecem às vezes a partir do nível que libera,
## no máximo uma vez por dia cada um; quem foi bem atendido volta com mais vontade e lembra ("voltou").
## Como o favorito vira pedido de verdade do jogo fica em data/clientes.json → fixos (pedido).


static func lista() -> Array:
	return Dados.clientes_fixos.get("fixos", [])


static func por_id(id: String) -> Dictionary:
	for f in lista():
		if str(f.get("id", "")) == id:
			return f
	return Bairro.ficha(id)  # freguês que ganhou apelido no jogo


static func _cfg(chave: String, padrao):
	return Dados.clientes.get("fixos", {}).get(chave, padrao)


## Sorteia um fixo pra chegar agora ({} = cliente comum). presentes = ids que já estão na loja.
static func sortear(rng: RandomNumberGenerator, nivel: int, dia: int, historico: Dictionary, presentes: Array) -> Dictionary:
	var chance := float(_cfg("chance_demo", 0.35)) if Jogo.demo else float(_cfg("chance", 0.15))
	var daqui := Bairro.fregueses(false)  # quem ganhou apelido: aparece em qualquer nível
	var elenco: Array = (lista() if nivel >= int(_cfg("nivel_minimo", 2)) else []) + daqui
	if nivel < int(_cfg("nivel_minimo", 2)):
		chance = 0.0
	chance = (chance + float(Bairro.regra("chance_fregues", 0.12)) * minf(daqui.size() / 3.0, 1.0)) * Bairro.mult_vizinhos()
	if elenco.is_empty() or rng.randf() >= chance:
		return {}
	var candidatos: Array = []
	var pesos: Array = []
	var total := 0.0
	for f in elenco:
		var id := str(f.get("id", ""))
		if Bairro.sumido(id):
			continue  # com vergonha do fiado: passa do outro lado da rua
		var h: Dictionary = historico.get(id, {})
		if presentes.has(id) or int(h.get("dia", -1)) == dia:
			continue  # já está aqui ou já veio hoje
		if not ResourceLoader.exists(Visuais.caminho("personagem", str(f.get("modelo", "")))):
			continue
		# bem atendido da última vez: volta com mais vontade
		var peso := float(_cfg("peso_voltou_feliz", 2.5)) if float(h.get("ultima_nota", 0.0)) >= 4.0 else 1.0
		peso *= (0.6 if f.get("fregues", false) else 1.0) + 0.15 * Bairro.degrau(id)  # os 6 da Marin têm mais história
		candidatos.append(f)
		pesos.append(peso)
		total += peso
	if candidatos.is_empty():
		return {}
	var s := rng.randf() * total
	for i in candidatos.size():
		s -= float(pesos[i])
		if s <= 0.0:
			return candidatos[i]
	return candidatos[-1]


## Pedido do fixo: o favorito dele, no que a loja consegue fazer hoje. O que não dá (máquina de
## milkshake que não existe, receita trancada), sai do pedido e o resto vem sorteado como sempre.
static func pedido(fixo: Dictionary, ramo_dados: Dictionary, rng: RandomNumberGenerator, com_fritas: bool,
		disponiveis: Array, bebidas: Array, voltou: bool) -> Pedido:
	var p := Pedido.gerar(ramo_dados, rng, Dados.clientes, com_fritas, disponiveis, bebidas, [])
	var quer: Dictionary = _cfg("pedido", {}).get(str(fixo.get("id", "")), {})
	var cardapio: Dictionary = ramo_dados.get("cardapio", {})
	var receita := str(quer.get("receita", ""))
	var favorito_ok := true  # a loja consegue fazer o que ele sempre pede?
	if cardapio.has(receita) and (disponiveis.is_empty() or disponiveis.has(receita)):
		p.receita = receita
	elif receita != "":
		favorito_ok = false
	p.sem = []
	for ing in quer.get("sem", []):
		if (cardapio[p.receita]["ingredientes"] as Array).has(ing) and not (ramo_dados.get("ingredientes_fixos", []) as Array).has(ing):
			p.sem.append(ing)
	p.extra = ""
	p.fritas = com_fritas and bool(quer.get("fritas", p.fritas))
	var bebida = quer.get("bebida", null)
	if bebida is String:
		p.bebida = bebida if bebidas.has(bebida) else ""
		favorito_ok = favorito_ok and p.bebida != ""
	elif bool(quer.get("qualquer_bebida", false)) and not bebidas.is_empty():
		p.bebida = str(bebidas[rng.randi() % bebidas.size()])
	var nome := str(fixo.get("nome", ""))
	if not favorito_ok:
		# o favorito ainda não existe na loja: ele pede outra coisa, com a fala comum
		p.fala = "%s: %s" % [nome, p._montar_fala(rng, Dados.clientes)]
		return p
	var falas: Dictionary = fixo.get("falas", {})
	var lista_f: Array = falas.get("voltou" if voltou and falas.has("voltou") else "chegou", [])
	var fala := str(lista_f[rng.randi() % lista_f.size()]) if not lista_f.is_empty() else ""
	# a fala é dele; entre parênteses, o que o jogador precisa fazer de verdade
	p.fala = "%s: %s (%s)" % [nome, fala, p.resumo()]
	return p


static func fala(fixo: Dictionary, chave: String) -> String:
	var l: Array = fixo.get("falas", {}).get(chave, [])
	return str(l[randi() % l.size()]) if not l.is_empty() else ""


static func retrato(fixo: Dictionary) -> Texture2D:
	var c := "res://" + str(fixo.get("retrato", ""))
	if fixo.has("retrato") and ResourceLoader.exists(c):
		return load(c)
	c = "res://assets/ui/retratos/%s.png" % str(fixo.get("modelo", ""))  # foto do boneco 3D (tests/gerar_retratos)
	return load(c) if ResourceLoader.exists(c) else null


static func voz(fixo: Dictionary) -> String:
	return "res://assets/audio/vozes/%s.wav" % str(fixo.get("id", ""))
