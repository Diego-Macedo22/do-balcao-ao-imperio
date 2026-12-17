class_name Estufa
extends ObjetoLoja
## Estufa de manter quente (Cook, Serve, Delicious!): a carne (ou frango, linguiça, peixe) pronta espera aqui
## sem queimar e sem esfriar, até `tempo_quente` segundos; depois disso passa a "fria" e o cliente reclama um pouco.
## Destrava quando o ritmo aperta: frita várias de uma vez e vai montando.

var itens: Array = []  # [{ingrediente, ponto, t}]
var _visuais: Node3D


func lugares() -> int:
	return int(Dados.cfg("estufa_lugares", 4))


func tempo_quente() -> float:
	return float(Dados.cfg("estufa_tempo_quente", 90.0))


const ALTURA_BALCAO := 0.88  # a estufa do Duet é de balcão: fica em cima de um gabinete de inox

var _slots: Array = []  # Empties slot_1..slot_4 do modelo (prateleira de baixo)


func preparar() -> void:
	_visuais = Node3D.new()
	_visuais.position = Vector3(0, tamanho.y * 0.55, 0.05)
	if visual != null and visual.name != "Placeholder":
		visual.position.y += ALTURA_BALCAO
		var base := Visuais.modelo("cozinha", "bancada_inox", "", Vector3(1.3, 0.88, 0.77))
		base.scale = Vector3(tamanho.x / 1.3, ALTURA_BALCAO / 0.88, tamanho.z / 0.77)
		add_child(base)
		for i in 4:
			var s := visual.get_node_or_null("slot_%d" % (i + 1))
			if s is Node3D:
				_slots.append(s)
		_visuais.position = Vector3.ZERO
		visual.add_child(_visuais)
	else:
		add_child(_visuais)
	var luz := OmniLight3D.new()
	luz.light_color = Color("#FFB070")
	luz.light_energy = 0.6
	luz.omni_range = 0.8
	luz.position = Vector3(0, tamanho.y * 0.75, 0.1)
	add_child(luz)


func acao(j: Jogador) -> String:
	if j.segura("carne"):
		var ponto := str(j.segurando.get("ponto", ""))
		if ponto != "ponto":
			return Dados.t("acao_estufa_so_pronta")
		if itens.size() >= lugares():
			return Dados.t("acao_estufa_cheia")
		return Dados.t("acao_por_na_estufa")
	if j.mao_vazia() and not itens.is_empty():
		return Dados.t("acao_tirar_da_estufa", {"n": itens.size()})
	return ""


func interagir(j: Jogador) -> void:
	if j.segura("carne") and str(j.segurando.get("ponto", "")) == "ponto" and itens.size() < lugares():
		var item := j.esvaziar_mao()
		itens.append({"ingrediente": str(item.get("ingrediente", "carne")), "ponto": "ponto", "t": 0.0})
		Visuais.tocar("pop_ui", -8.0)
		_desenhar()
	elif j.mao_vazia() and not itens.is_empty():
		j.segurar(tirar())


## Tira a que está há mais tempo. Passou do tempo quente: sai "morna" (conta como cru na nota? não: perde um ponto).
func tirar() -> Dictionary:
	var e: Dictionary = itens.pop_front()
	_desenhar()
	var ponto := "ponto" if float(e["t"]) <= tempo_quente() else "morna"
	return {"tipo": "carne", "ingrediente": e["ingrediente"], "ponto": ponto}


func _process(delta: float) -> void:
	for e in itens:
		e["t"] = float(e["t"]) + delta


func _desenhar() -> void:
	for f in _visuais.get_children():
		f.queue_free()
	for i in itens.size():
		var ing := str(itens[i]["ingrediente"])
		var v := Visuais.carne("ponto", Chapa.TAMANHO_CARNE, Chapa.COR_CRUA, Chapa.COR_PRONTA, Chapa.COR_QUEIMADA) if ing == "carne" \
			else Proteina.visual(ing, "ponto")
		if i < _slots.size():
			v.position = (_slots[i] as Node3D).position
			v.scale *= 0.62
		else:
			v.position = Vector3(-0.3 + i * 0.2, 0, 0)
		_visuais.add_child(v)
