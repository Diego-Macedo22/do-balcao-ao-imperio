class_name EstragoBigode
extends StaticBody3D
## O que o Seu Bigode deixa pra trás: panfletos, placa de "fechado", bola murcha, cabo trocado... Fica num lugar à vista, com um
## bigodinho flutuando em cima (é a assinatura). Enquanto está lá, os fregueses comentam e entra um pouco menos de gente; um a três
## toques resolvem, e o que é leve também sai na vassourada. Não encosta em pedido, estoque nem caminho, e some no fim do dia.
##
## Quem é quem em data/bigode.json: estragos {onde, toques, mult, som}. onde: porta (na calçada), chao, balcao, movel (na frente de um
## expositor ou numa cadeira). Trapaça nova: uma linha lá, o desenho "no_<id>" em CoisasBigode e os textos bg_e_<id>_*.

var id := ""
var loja: Loja
var _ficha: Dictionary
var _toques := 0
var _t := 0.0
var _olha := 0.0
var _avisou := false
var _ouviram := {}
var _ruins := 0
var _visual: MeshInstance3D
var _assina: MeshInstance3D
var _rota: Array[Vector3] = []
var _fim := false


static func cfg(p_id: String) -> Dictionary:
	return Bigode.cfg()["estragos"][p_id]


static func na_calcada(p_id: String) -> bool:
	return str(cfg(p_id)["onde"]) == "porta"


## Quanto o intervalo entre fregueses estica com o que está espalhado agora (com teto).
static func mult(p_loja: Loja) -> float:
	var m := 1.0
	if p_loja.seguranca != null:
		for e in p_loja.seguranca.estragos:
			if is_instance_valid(e) and not e._fim:
				m *= float(e._ficha["mult"])
	return minf(m, float(Bigode.cfg()["estrago_regra"]["mult_max"]))


## Onde esta trapaça fica nesta loja: {pos, giro, agir (onde ele fica pra aprontar)}.
static func lugar(p_loja: Loja, p_id: String) -> Dictionary:
	var c := cfg(p_id)
	var porta: Vector3 = p_loja.porta_entrada
	match str(c["onde"]):
		"porta":
			return _na_porta(p_loja, porta)
		"balcao":
			if p_loja.pecas.any(func(o): return is_instance_valid(o) and str(Dados.peca(o.id_peca).get("papel", "")) == "balcao"):
				var f: Vector3 = p_loja.frente_balcao
				var dos_lados := [-1.2, 1.2].map(func(x): return p_loja.ponto_no_balcao(p_loja.ponto_pedido + Vector3(f.z, 0, -f.x) * x))
				if p_loja.caixa != null:  # longe da registradora
					dos_lados.sort_custom(func(a, b): return a.distance_to(p_loja.caixa.global_position) > b.distance_to(p_loja.caixa.global_position))
				var p: Vector3 = dos_lados[0] - f * 0.1
				return {"pos": p, "giro": p_loja.angulo_para_balcao(), "agir": p_loja.ponto_livre_perto(Vector3(p.x, p_loja.ponto_pedido.y, p.z) + f * 0.8)}
		"movel":
			for o: ObjetoLoja in _moveis(p_loja):
				var assento := float(Dados.peca(o.id_peca).get("assento", {}).get("altura", 0.0))
				if assento > 0.0:
					var s := o.global_position + Vector3(0, assento, 0)
					return {"pos": s, "giro": o.global_rotation.y, "agir": p_loja.ponto_livre_perto(s + o.global_basis.z * 0.9)}
				var f := p_loja.ponto_livre_perto(o.to_global(Vector3(0, 0, o.tamanho.z / 2.0 + 0.45)))
				if p_loja.retangulo_lote().grow(-0.4).has_point(Vector2(f.x, f.z)) and f.distance_to(o.global_position) < o.tamanho.length() / 2.0 + 0.9:  # manequim de vitrine olha pra rua
					return {"pos": f, "giro": o.global_rotation.y, "agir": p_loja.ponto_livre_perto(f + o.global_basis.z * 0.7)}
	var q := p_loja.ponto_livre_perto(p_loja.ponto_pedido + p_loja.frente_balcao * randf_range(2.0, 3.6) + Vector3(randf_range(-2.0, 2.0), 0, 0))
	return {"pos": q, "giro": 0.0, "agir": p_loja.ponto_livre_perto(q + Vector3(0, 0, 0.8))}


## Ao lado da porta, num pedaço de calçada sem nada em cima (cavalete, vaso, mesa do pátio).
static func _na_porta(p_loja: Loja, porta: Vector3) -> Dictionary:
	var r := {}
	var melhor := -9.0
	var ocupado: Array[Vector2] = []
	for o in p_loja.pecas:
		if is_instance_valid(o) and o.is_inside_tree():
			ocupado.append(Vector2(o.global_position.x, o.global_position.z))
	if p_loja.fachada != null and str(p_loja.fachada.ident.get("enfeite", "")) == "cavalete":  # desenhado na fachada, não é peça
		var c := p_loja.fachada.to_global(Vector3(Fachada.VAO + 0.75, 0, 1.75))
		ocupado.append(Vector2(c.x, c.z))
	for lado: float in [-1.0, 1.0]:
		for longe: float in [1.45, 2.2]:
			var p := p_loja.ponto_livre_perto(Vector3(porta.x + lado * longe, porta.y, minf(porta.z + 1.5, p_loja.nascer.z - 0.8)))
			var folga := 1.6
			for q in ocupado:
				folga = minf(folga, q.distance_to(Vector2(p.x, p.z)))
			folga += randf() * 0.4 - longe * 0.1
			if folga > melhor:
				melhor = folga
				r = {"pos": p, "giro": 0.0, "agir": p_loja.ponto_livre_perto(p + Vector3(lado * 0.8, 0, 0.5))}
	return r


## Os expositores (loja de prateleira) ou as cadeiras, no térreo, em ordem qualquer.
static func _moveis(p_loja: Loja) -> Array:
	var varejo := Negocio.atual().eh_varejo()
	var serve := p_loja.pecas.filter(func(o):
		if not is_instance_valid(o) or not o.is_inside_tree() or absf(o.global_position.y - p_loja.ponto_pedido.y) > 1.0:
			return false
		var d := Dados.peca(o.id_peca)
		return d.has("expo") and not bool(d.get("na_parede", false)) if varejo else d.has("assento"))
	serve.shuffle()
	return serve


static func por(p_loja: Loja, p_id: String, onde := {}) -> EstragoBigode:
	var e := EstragoBigode.new()
	e.name = "Estrago" + p_id.to_pascal_case()
	e.id = p_id
	e.loja = p_loja
	e._ficha = cfg(p_id)
	e._toques = int(e._ficha["toques"])
	if onde.is_empty():
		onde = lugar(p_loja, p_id)
	p_loja.add_child(e)
	e.global_position = onde["pos"]
	e.rotation.y = float(onde["giro"])
	p_loja.seguranca.estragos.append(e)
	e._nasce()
	return e


func _nasce() -> void:
	collision_layer = 2  # só a mira do jogador enxerga: ninguém tropeça
	collision_mask = 0
	_visual = CoisasBigode.fazer("no_" + id)
	add_child(_visual)
	var caixa := _visual.mesh.get_aabb().grow(0.12)
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(maxf(caixa.size.x, 0.6), maxf(caixa.size.y, 0.5), maxf(caixa.size.z, 0.6))
	cs.shape = b
	cs.position = Vector3(caixa.get_center().x, b.size.y / 2.0, caixa.get_center().z)
	add_child(cs)
	_assina = CoisasBigode.fazer("assinatura")
	_assina.position.y = caixa.end.y + 0.28
	add_child(_assina)
	if _ficha.has("anda") or str(_ficha["onde"]) == "porta":
		add_to_group(Golpe.LANCAVEL)
		set_meta("lancavel", "leve")
		set_meta("folga", 0.4)
	Efeitos.poeira(loja, global_position + Vector3(0, 0.3, 0))
	if not Acesso.calma:
		_visual.scale = Vector3.ONE * 0.2
		_visual.create_tween().tween_property(_visual, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	if _fim:
		return
	_t += delta
	if not Acesso.calma:
		_assina.position.y += sin(_t * 3.0) * 0.12 * delta
	_assina.rotation.y = sin(_t * 1.4) * 0.5
	if _ficha.has("anda"):
		_correr(delta)
	_olha -= delta
	if _olha > 0.0:
		return
	_olha = 0.7
	if _ficha.has("atrasa"):
		for e: Dictionary in loja.entregas.a_caminho:  # o caminhão segue a seta e volta: atrasa uma vez, nunca some
			if not e.has("seta"):
				e["seta"] = true
				e["t"] = float(e["t"]) + float(_ficha["atrasa"])
	_plateia()
	if not _avisou and _t > (7.0 if _ouviram.is_empty() else 1.5):
		_avisou = true
		Eventos.avisar(Dados.t("bg_e_%s_aviso" % id), "" if float(_ficha["mult"]) <= 1.0 else "ruim")


## Quem passa perto repara. Os primeiros perdem um tiquinho de paciência; o resto só acha graça.
func _plateia() -> void:
	var r: Dictionary = Bigode.cfg()["estrago_regra"]
	if _ouviram.size() >= int(r["ouvem"]) or float(_ficha["mult"]) <= 1.0:
		return
	for c in loja.clientes:
		if is_instance_valid(c) and c.is_inside_tree() and not _ouviram.has(c.numero) and c.global_position.distance_to(global_position) < float(r["raio"]):
			_ouviram[c.numero] = true
			c.paciencia = maxf(c.paciencia - c.paciencia_max * float(r["impaciencia"]), 1.0)
			c.falar(Dados.t("bg_e_%s_cli_%d" % [id, 1 + _ouviram.size() % 2]), 3.2, "surpreso")
			if id == "almofada":
				Visuais.tocar_em("puf", global_position, 4.0, 0.6)
			return


## O rato de corda dá voltas no salão.
func _correr(delta: float) -> void:
	if _rota.is_empty():
		var p := loja.ponto_livre_perto(loja.ponto_pedido + loja.frente_balcao * randf_range(1.5, 4.5) + Vector3(randf_range(-3, 3), 0, 0))
		_rota = loja.caminho(global_position, p)
		if _rota.is_empty():
			return
	var d := _rota[0] - global_position
	if d.length() < 0.08:
		_rota.pop_front()
		return
	global_position += d.normalized() * minf(float(_ficha["anda"]) * delta, d.length())
	rotation.y = lerp_angle(rotation.y, atan2(-d.x, -d.z), minf(1.0, 8.0 * delta))
	if not Acesso.calma:
		_visual.position.y = absf(sin(_t * 14.0)) * 0.03


# --- Arrumar --------------------------------------------------------------------------------------

func acao(_j: Jogador) -> String:
	if _fim:
		return ""
	return Dados.t("bg_e_%s_acao" % id) + ("" if int(_ficha["toques"]) == 1 else "  %d/%d" % [int(_ficha["toques"]) - _toques, int(_ficha["toques"])])


func interagir(j: Jogador) -> void:
	if _fim:
		return
	_toques -= 1
	Visuais.tocar_em(str(_ficha["som"]), global_position, 0.0, 1.0 + 0.1 * (int(_ficha["toques"]) - _toques))
	if _toques > 0:
		if not Acesso.calma:
			var tw := _visual.create_tween()
			tw.tween_property(_visual, "scale", Vector3(1.12, 0.8, 1.12), 0.07)
			tw.tween_property(_visual, "scale", Vector3.ONE * (0.6 + 0.4 * _toques / float(_ficha["toques"])), 0.16).set_trans(Tween.TRANS_BACK)
		return
	resolvido(j)


## Uma vassourada também resolve (Golpe): sai voando.
func ser_lancado(dir: Vector3, _cfg: Dictionary, forca: float, quem: Node) -> void:
	if _fim:
		return
	var alvo := global_position + dir * 6.0 * forca
	resolvido(quem as Jogador, false)
	var tw := create_tween()
	tw.tween_property(self, "global_position", global_position.lerp(alvo, 0.5) + Vector3(0, 2.0, 0), 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "global_position", alvo - Vector3(0, 1.0, 0), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(queue_free)
	if not Acesso.calma:
		create_tween().tween_property(_visual, "rotation", Vector3(9, 4, 7), 0.65)


func resolvido(j: Jogador, sumir := true) -> void:
	_fim = true
	collision_layer = 0
	loja.seguranca.estragos.erase(self)
	_assina.visible = false
	Efeitos.brilho(loja, global_position + Vector3(0, 0.4, 0))
	var ruim := float(_ficha["mult"]) > 1.0
	if bool(_ficha.get("carta", false)):
		AgendaBigode.achou_a_pista(loja)
	elif j != null:
		Progressao.ganhar("bigode_desfez")
		Jogo.contar("bigode_desfeitas", 1)
		Acontecimentos.registrar("bigode_desfeito", {"coisa": id}, Acontecimentos.testemunhas(loja, global_position))
		Eventos.avisar(Dados.t("bg_e_%s_fim" % id), "bom")
		if id in ["panfletos", "panfletos_areia"]:
			var m := Bigode.memoria()
			m["panfletos"] = int(m["panfletos"]) + 1
			Eventos.avisar(Dados.t("bg_aviso_guardou"), "")
		if ruim:
			loja.seguranca._aplaudir(global_position)
	if sumir:
		var tw := create_tween()
		tw.tween_property(_visual, "scale", Vector3.ONE * 0.05, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		tw.tween_callback(queue_free)


## Fim do dia, viagem: a equipe recolhe e ninguém é cobrado por isso.
func desfazer() -> void:
	_fim = true
	queue_free()
