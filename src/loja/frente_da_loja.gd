class_name FrenteDaLoja
extends RefCounted
## O que toda loja tem na frente, em qualquer ramo: a sua porta (entra e sai a qualquer hora, sem mexer na porta de aço nem no
## estado da loja) e a placa de aberto/fechado. Entram sozinhas uma vez, também nas lojas de saves antigos; depois são do
## jogador: dá pra mover, trocar de modelo ou tirar no modo Obra.

const PORTAS := {"tecnologia": "porta_moderna", "geek": "porta_moderna", "roupas": "porta_vidro", "esportes": "porta_vidro", "salao": "porta_vidro"}


## Com as peças já no lugar, antes de abrir os vãos (Paredes.abrir_casca).
static func garantir(loja: Loja) -> void:
	if loja.layout.get("frente_viva", 0) >= 1:
		return
	loja.layout["frente_viva"] = 1
	if not loja.pecas.any(func(o): return o is PortaParede and Paredes.eh_porta(o.id_peca) and Paredes.casca_da(o) != ""):
		var id := str(PORTAS.get(Jogo.ramo, "porta_madeira"))
		var onde := lugar_da_porta(loja, float(Dados.peca(id)["tamanho"][0]))
		if not onde.is_empty():
			_por(loja, id, onde["pos"], float(onde["giro"]) + PI)
	if not loja.pecas.any(func(o): return o is PlacaFuncionamento):
		var p := lugar_da_placa(loja)
		if p != Vector3.INF:
			_por(loja, "placa_funcionamento", p, PI)


static func _por(loja: Loja, id: String, p: Vector3, giro: float) -> void:
	var d := {"id": id, "pos": [snappedf(p.x, 0.01), 0.0, snappedf(p.z, 0.001)], "giro": snappedf(rad_to_deg(wrapf(giro, 0.0, TAU)), 0.1), "gratis": true}
	(loja.layout["pecas"] as Array).append(d)
	loja.colocar_peca(d)


## Um pedaço da parede da frente sem móvel nem quadro no caminho, do canto pro meio. {} = não sobrou nenhum.
static func lugar_da_porta(loja: Loja, larg: float) -> Dictionary:
	var opcoes := []
	for f: Dictionary in Paredes.faixas_casca(loja, 0.0):
		if not str(f["casca"]).begins_with("parede_frente"):
			continue
		var a := float(f["a"]) + 0.2
		while a <= float(f["b"]) - larg - 0.3:
			var enc := {"em_x": true, "linha": f["linha"], "a": a, "b": a + larg, "y": 0.0, "casca": f["casca"], "motivo": "", "giro": 0.0}
			enc["pos"] = Paredes.centro(enc)
			opcoes.append(enc)
			a += 0.1
	opcoes.sort_custom(func(m, n): return absf(m["pos"].x - loja.porta.position.x) > absf(n["pos"].x - loja.porta.position.x))
	for enc: Dictionary in opcoes:
		if Paredes.na_frente(loja, enc) == null and not _tem_quadro(loja, enc["pos"].x, larg):
			return enc
	return {}


static func _tem_quadro(loja: Loja, x: float, larg: float, de := 0.0, ate := 2.6) -> bool:
	for o in loja.pecas:
		if is_instance_valid(o) and Dados.peca(o.id_peca).get("na_parede", false) and o.position.y < 1.0 and absf(o.position.z - loja.retangulo_lote().end.y) < 0.4 \
				and absf(o.position.x - x) < (larg + o.tamanho.x) / 2.0:
			var y := float(Dados.peca(o.id_peca).get("elevar", 0.0))
			if y < ate and y + o.tamanho.y > de:
				return true
	return false


## Do lado da porta de aço, por dentro. INF = não cabe.
static func lugar_da_placa(loja: Loja) -> Vector3:
	var larg := float(Dados.peca("placa_funcionamento")["tamanho"][0])
	var z := loja.retangulo_lote().end.y - float(Dados.peca("placa_funcionamento")["tamanho"][2]) / 2.0
	for k in 12:
		for s in [1.0, -1.0]:
			var x: float = loja.porta.position.x + s * (1.0 + 0.1 + larg / 2.0 + 0.1 * k)
			var livre := not _tem_quadro(loja, x, larg, 1.3, 2.0)
			for o in loja.pecas:
				if livre and is_instance_valid(o) and o is PortaParede and Paredes.casca_da(o).begins_with("parede_frente") and absf(o.position.x - x) < (larg + o.tamanho.x) / 2.0:
					livre = false
				# móvel alto encostado na frente esconde a placa
				if livre and is_instance_valid(o) and o.bloqueia and o.position.y < 0.3 and o.tamanho.y > 1.4 and not o.id_peca in Loja.CASCA and o != loja.porta \
						and Construcao._sobrepoe(Vector3(x, 0, z), Vector2(larg / 2.0, 0.3), 0.0, o.global_position, Vector2(o.tamanho.x, o.tamanho.z) / 2.0, o.rotation.y):
					livre = false
			if livre:
				return Vector3(x, 0, z)
	return Vector3.INF
