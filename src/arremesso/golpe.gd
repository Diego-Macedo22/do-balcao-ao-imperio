class_name Golpe
extends RefCounted
## A vassourada e a tacada: o que está na frente voa. Cada coisa entra numa categoria de data/arremesso.json "lancaveis" (leve,
## caixa, moto, caminhao). Pra uma coisa nova voar: grupo LANCAVEL + `ser_lancado(dir: Vector3, cfg: Dictionary, forca: float, quem: Node)`,
## com meta "lancavel" dizendo a categoria.

const LANCAVEL := "lancavel"


## Bate com a ferramenta que está na mão. O efeito vem no meio do golpe, junto com a animação.
static func dar(j: Jogador) -> void:
	var tipo := str(j.segurando.get("tipo", ""))
	var c: Dictionary = (Arremessaveis.cfg()["ferramentas"] as Dictionary).get(tipo, {})
	if c.is_empty() or (j.ferramenta_mao != null and j.ferramenta_mao.ocupada):
		return
	j.usar_ferramenta()
	Visuais.tocar("whoosh", -3.0, 0.9)
	var alvo := weakref(j) as WeakRef
	j.get_tree().create_timer(float(c["golpe"])).timeout.connect(func():
		var atual := alvo.get_ref() as Jogador
		if atual != null and atual.is_inside_tree() and atual.segura(tipo):
			acertar(atual, tipo, c))


static func frente(j: Jogador) -> Vector3:
	var f := -(j.global_transform.basis.z if j.de_cima() else j.camera.global_transform.basis.z) * Vector3(1, 0, 1)
	return f.normalized() if f.length() > 0.05 else -j.global_transform.basis.z


## O que está dentro do golpe agora, do mais perto pro mais longe: [[distância, nó, categoria]].
static func na_frente(j: Jogador, c: Dictionary) -> Array:
	var loja := j.loja
	var f := frente(j)
	var r: Array = []
	var ver := func(no: Node3D, cat: String, folga: float):
		var d := no.global_position - j.global_position
		if absf(d.y) > 1.7:
			return
		var plano := d * Vector3(1, 0, 1)
		var dist := maxf(plano.length() - folga, 0.0)
		if dist <= float(c["alcance"]) and (plano.length() < 0.5 or rad_to_deg(plano.angle_to(f)) <= float(c["abre"]) + rad_to_deg(atan2(folga, maxf(plano.length(), 0.3)))):
			r.append([dist, no, cat])
	for g in Pancada.todos(loja):
		ver.call(g, "gente", 0.3)
	for s in j.get_tree().get_nodes_in_group(ItemSolto.GRUPO):
		ver.call(s, "leve", 0.15)
	for cx in loja.entregas.caixas:
		if is_instance_valid(cx):
			ver.call(cx, "caixa", 0.35)
	for n in j.get_tree().get_nodes_in_group(LANCAVEL):
		if is_instance_valid(n) and n.is_inside_tree() and n.is_visible_in_tree():
			ver.call(n, str(n.get_meta("lancavel", "leve")), float(n.get_meta("folga", 0.3)))
	if str(j.segurando.get("tipo", "")) == "vassoura":  # veículo, só a vassoura (ninguém sabe explicar)
		if loja.moto.piloto == null and not loja.moto.has_meta("voando"):
			ver.call(loja.moto, "moto", 0.8)
		if loja.delivery != null:
			for m: Motoboy in loja.delivery.motoboys:
				if m.moto.visible and m._parada.visible and not m._chegando and not m._parada.has_meta("voando"):
					ver.call(m.moto, "moto", 0.8)
		var van: Variant = loja.get("van")
		if van is VanCorreio and is_instance_valid(van) and van.parada():
			ver.call(van, "van", 1.6)
		for cam in loja.entregas.caminhoes:
			ver.call(cam["no"], "caminhao", 2.2)
	r.sort_custom(func(a, b): return a[0] < b[0])
	return r


static func acertar(j: Jogador, tipo: String, c: Dictionary) -> int:
	var loja := j.loja
	var f := frente(j)
	var n := 0
	var gente := false
	for par in na_frente(j, c):
		var no: Node3D = par[1]
		if not is_instance_valid(no):
			continue
		match str(par[2]):
			"gente":
				if gente:
					continue  # uma pessoa por golpe
				gente = true
				Pancada.em(loja, no, {"tipo": tipo}, f * 6.0, float(c["empurra"]), j)
			"leve" when no is ItemSolto:
				_lancar_item(loja, no, f, float(c["lanca"]), j, tipo)
			"caixa" when no is CaixaEntrega:
				var cx := no as CaixaEntrega
				var v := velocidade("caixa", f, float(c["lanca"]))
				cx.sleeping = false
				cx.linear_velocity = v
				cx.angular_velocity = Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 8.0
				Acontecimentos.registrar("coisa_voou", {"o_que": "caixa", "com": tipo})
			"moto", "caminhao", "van":
				_lancar_veiculo(loja, no, str(par[2]), f, j, tipo)
			_:
				if no.has_method("ser_lancado"):
					no.ser_lancado(f, Arremessaveis.cfg()["lancaveis"].get(str(par[2]), {}), float(c["lanca"]), j)
		n += 1
	n += _na_rua(j, f, c, tipo, gente)
	if n > 0:
		Visuais.tocar("vassoura_lancou", 0.0, 1.0 if tipo == "vassoura" else 0.8)
		if not Acesso.calma:
			loja.camera_jogo.tranco(0.35)
			_tranco_no_olho(j)
		j.loja.arremesso.contar_golpe(tipo, n)
	return n


## Em primeira pessoa a cabeça vai junto com o golpe.
static func _tranco_no_olho(j: Jogador) -> void:
	if j.de_cima() or j.moto != null:
		return
	var tw := j.create_tween()
	tw.tween_property(j.camera, "rotation:z", -0.045, 0.05).set_ease(Tween.EASE_OUT)
	tw.tween_property(j.camera, "rotation:z", 0.0, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Gente e carro da rua, carro do drive-thru, cadeira e lixeira: dão cambalhota e voltam pro lugar. Bicho, nunca.
static func _na_rua(j: Jogador, f: Vector3, c: Dictionary, tipo: String, ja_foi_gente: bool) -> int:
	var loja := j.loja
	var n := 0
	var alcance := float(c["alcance"])
	var serve := func(p: Vector3, folga: float) -> bool:
		var d := (p - j.global_position) * Vector3(1, 0, 1)
		return d.length() - folga <= alcance and absf(p.y - j.global_position.y) < 1.7 and d.length() > 0.05 \
				and rad_to_deg(d.angle_to(f)) <= float(c["abre"]) + rad_to_deg(atan2(folga, maxf(d.length(), 0.3)))
	for o: ObjetoLoja in loja.pecas:
		if n < 2 and is_instance_valid(o) and _pula(loja, o) and not o.has_meta("cambalhota") and serve.call(o.global_position, 0.2):
			Cambalhota.em(loja, "movel", o, f)
			n += 1
	var vida: VidaCidade = loja.vida
	if vida == null or not is_instance_valid(vida) or not vida.is_visible_in_tree():
		return n
	if not ja_foi_gente:
		# quem está mais perto, não o primeiro da lista: antes o vizinho voava e o da frente ficava olhando
		var p: Pessoa = null
		var menor := INF
		for g: Pessoa in vida.povo.gente + vida.praia.gente:
			if g.cambalhota == null and g.visivel() and not g.crianca and g.deitar == 0.0 and g.dist < 40.0 and serve.call(vida.no_mundo(g.pos, g.y), 0.3):
				var d := vida.no_mundo(g.pos, g.y).distance_squared_to(j.global_position)
				if d < menor:
					menor = d
					p = g
		if p != null:
			Cambalhota.em(loja, "pessoa", p, f, float(c["lanca"]))
			var onde := vida.no_mundo(p.pos, p.y)
			Tombo.letreiro(loja, onde + Vector3(0, 1.75, 0), Dados.t("arr_pof_%d" % (1 + randi() % 5)), Color("#FFD94A"))
			Visuais.tocar_em("pancada_oca", onde + Vector3.UP)
			Visuais.tocar_em("apito_voa", onde + Vector3.UP, -9.0)
			Visuais.tocar_em("resmungo_surpreso", onde + Vector3.UP * 1.4, -3.0)
			vida.dizer(Vector3(p.pos.x, p.y + 1.9, p.pos.y), Dados.t("arr_fala_bravo_%d" % (1 + randi() % 4)))
			Jogo.penalizar_reputacao(Arremessaveis.num("reputacao_por_inocente") * 0.5)
			n += 1
	if tipo != "vassoura":
		return n
	for k: Carro in vida.transito.carros:
		if k.cambalhota == null and k.dist < 30.0 and serve.call(vida.no_mundo(k.meio()), k.comp * 0.5):
			Cambalhota.em(loja, "carro", k, f)
			return n + _carro_voou(loja, vida.no_mundo(k.meio()), j, tipo)
	for e: Array in vida.estacionados:
		if not vida.petelecos.has(e[0]) and serve.call(vida.no_mundo(Vector2(e[0].x, e[0].y)), 1.6):
			Cambalhota.em(loja, "carro", null, f, 1.0, e[0])
			return n + _carro_voou(loja, vida.no_mundo(Vector2(e[0].x, e[0].y)), j, tipo)
	if loja.drive != null and is_instance_valid(loja.drive):
		for d: CarroDrive in loja.drive.carros:
			if is_instance_valid(d) and not d.has_meta("cambalhota") and serve.call(d.global_position, 1.5):
				Cambalhota.em(loja, "carro", d, f)
				return n + _carro_voou(loja, d.global_position, j, tipo)
	return n


static func _carro_voou(loja: Loja, onde: Vector3, j: Jogador, tipo: String) -> int:
	Visuais.tocar_em("pancada_oca", onde + Vector3.UP, 0.0, 0.7)
	Visuais.tocar_em("apito_voa", onde + Vector3.UP, -7.0, 0.8)
	Tombo.letreiro(loja, onde + Vector3(0, 2.2, 0), Dados.t("arr_pof_%d" % (1 + randi() % 5)), Color("#FF8A3C"))
	Acontecimentos.registrar("veiculo_voou", {"o_que": "carro", "com": tipo}, Acontecimentos.testemunhas(loja, j.global_position, 12.0))
	Jogo.contar("veiculos_voados")
	return 1


## Móvel leve, sem ninguém sentado nem nada em cima.
static func _pula(loja: Loja, o: ObjetoLoja) -> bool:
	if o.tamanho.y > 1.3 or maxf(o.tamanho.x, o.tamanho.z) > 0.85 or o.tamanho.y < 0.15:
		return false
	return not loja.clientes.any(func(k): return is_instance_valid(k) and k.sentado and k.global_position.distance_to(o.global_position) < 0.8)


## A velocidade que leva a coisa até "longe" m, subindo "alto" m.
static func velocidade(cat: String, dir: Vector3, forca: float) -> Vector3:
	var l: Dictionary = Arremessaveis.cfg()["lancaveis"][cat]
	var longe := randf_range(float(l["longe"][0]), float(l["longe"][1])) * forca
	var alto := randf_range(float(l["alto"][0]), float(l["alto"][1])) * sqrt(forca)
	var vy := sqrt(2.0 * 9.8 * alto)
	return dir * (longe / (2.0 * vy / 9.8)) + Vector3(0, vy, 0)


static func _lancar_item(loja: Node, s: ItemSolto, f: Vector3, forca: float, j: Jogador, com: String) -> void:
	var raiz := Node3D.new()
	var base := s.get_child(s.get_child_count() - 1) as Node3D
	for v in base.get_children():
		base.remove_child(v)
		raiz.add_child(v)
	var p := Projetil.lancar(loja, s.item, raiz, s.global_position + Vector3(0, 0.25, 0), velocidade("leve", f, forca), j)
	p.com = com
	s.queue_free()
	Acontecimentos.registrar("coisa_voou", {"o_que": str(s.item.get("tipo", "")), "com": com})


static func _lancar_veiculo(loja: Node, no: Node3D, cat: String, f: Vector3, j: Jogador, com: String) -> void:
	var l: Dictionary = Arremessaveis.cfg()["lancaveis"]["moto" if cat == "van" else cat]
	var o_que := cat
	if cat == "caminhao":
		loja.entregas.caminhao_voou(no)  # as caixas que faltavam caem antes: ninguém perde encomenda
		VooVeiculo.embora(loja, no, f, l)
	elif no is VanCorreio:
		no.voar(f, l)
	elif no is MotoJogador:
		no.collision_layer = 0
		VooVeiculo.e_volta(loja, no, no._inclina, f, l, func():
			if is_instance_valid(no) and no.piloto == null:
				no.collision_layer = 2)
		no.set_meta("voando", true)
	else:
		o_que = "moto_entrega"
		for m: Motoboy in loja.delivery.motoboys:
			if m.moto == no:
				VooVeiculo.e_volta(loja, m._parada, m._parada, f, l, Callable())
				if m.corpo.visible:
					Cara.zangar(m.corpo, true)
					Pancada.cambalear(m.corpo, f, 0.8)
					Visuais.tocar_em("resmungo_surpreso", m.alvo.global_position + Vector3.UP * 1.4)
					loja.get_tree().create_timer(6.0).timeout.connect(func():
						if is_instance_valid(m) and is_instance_valid(m.corpo):
							Cara.zangar(m.corpo, false))
	for c in loja.clientes:
		if is_instance_valid(c) and c.global_position.distance_to(j.global_position) < 9.0:
			c.falar(Dados.t("arr_fala_voou_%d" % (1 + randi() % 3)), 2.6, "surpreso")
	Acontecimentos.registrar("veiculo_voou", {"o_que": o_que, "com": com}, Acontecimentos.testemunhas(loja, j.global_position, 12.0))
	Jogo.contar("veiculos_voados")
