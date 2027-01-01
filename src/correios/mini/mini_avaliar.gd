class_name MiniAvaliar
extends MiniVolume
## Avaliar a encomenda grande antes de mexer: passar a trena de ponta a ponta e achar os lugares que não aguentam pancada. O que se
## acha aqui fica marcado, com a proteção que pede, na hora de embalar.

var _mediu := false
var _pegou := false
var _fita: MeshInstance3D
var _pontas: Array = []
var _rotulo: Label3D
var _pontos: Array = []  # [centro, brilho, achado, tipo]


func comecar() -> void:
	arrasta = true
	desenhar()
	var t := tamanho()
	var z := t.z / 2.0 + 0.06
	for s in [-1, 1]:
		_pontas.append(alvo(Vector3(s * t.x / 2.0, t.y * 0.06 + 0.02, z), 0.07, Color("#FFD23F")))
	_fita = Forma.caixa(Vector3(1, 0.05, 0.008), Color("#FFC93C"), Vector3.ZERO, 0.1)
	_fita.visible = false
	add_child(_fita)
	_rotulo = letreiro("", 60)
	_rotulo.pixel_size = 0.0022
	add_child(_rotulo)


func progresso() -> float:
	return 0.0 if not _mediu else 0.2 + 0.8 * float(_pontos.filter(func(x): return x[2]).size()) / maxf(_pontos.size(), 1.0)


func dica() -> String:
	return Dados.t("mini_cor_avaliar_dica" if not _mediu else "mini_cor_avaliar_dica2")


func apertar() -> void:
	if not _mediu:
		_pegou = em_cima(_pontas[0].position, 0.10)
		if _pegou:
			Visuais.tocar("pegar", -8.0)
		return
	for x: Array in _pontos:
		if not x[2] and em_cima(x[0], 0.085):
			x[2] = true
			(x[1] as Node3D).queue_free()
			add_child(Volume.protecao([x[3], x[0].x, x[0].y, x[0].z] + x[4]))
			Forma.fantasma(get_child(-1), Color(1.0, 0.55, 0.25, 0.45))
			aviso(Dados.t("vol_fraco_" + str(x[3])), x[0] + Vector3(0, 0.12, 0.1), Color("#FFD23F"))
			Visuais.tocar("pop_ui", -4.0, 0.8 + 0.2 * progresso())
			if progresso() >= 0.999:
				fez["avaliado"] = true
				var n := nota_por(16.0, 0.12)
				aviso(Dados.t("vol_avaliado", {"kg": "%.0f" % float(pacote["peso"])}), _letreiro_em(), cor_nota(n), 56, 1.3)
				fim(n, 1.2)
			return
	falhou(na_mao(), "vol_ali_aguenta")


func soltar() -> void:
	if _mediu or not _pegou:
		return
	_pegou = false
	if not em_cima(_pontas[1].position, 0.10):
		_fita.visible = false
		_rotulo.text = ""
		falhou(_pontas[1].position, "vol_trena_curta")
		return
	_mediu = true
	_esticar(_pontas[1].position)
	for a in _pontas:
		a.queue_free()
	var m := tamanho()
	aviso("%d × %d × %d cm" % [roundi(m.x * 100), roundi(m.z * 100), roundi(m.y * 100)], _letreiro_em(), cor_nota("perfeito"), 56, 1.4)
	Visuais.tocar("encaixe_bom", -4.0)
	var tw := create_tween()
	tw.tween_interval(0.7)
	tw.tween_callback(func():
		_fita.visible = false
		_rotulo.text = "")
	var it := Volume.item(pacote)
	for i in (it["pontos"] as Array).size():
		var pt: Array = it["pontos"][i]
		if (it.get("aval", {}) as Dictionary).has(str(i)):  # ainda montada, o lugar é outro
			pt = [pt[0]] + (it["aval"][str(i)] as Array)
		elif it.has("corpo"):
			pt = pt.duplicate()
			pt[2] = float(pt[2]) + float(it["corpo"][1])
		var c := Volume.v3(pt, 1)
		if c.z < -0.1 and _pontos.any(func(o): return absf(o[0].x - c.x) < 0.05 and absf(o[0].y - c.y) < 0.05):
			continue  # a quina de trás vai junto com a da frente
		_pontos.append([c, alvo(c + Vector3(0, 0, Volume.v3(pt, 4).z / 2.0 + 0.02), 0.045, Color(1, 1, 1, 0.5)), false, pt[0], pt.slice(4)])


func _esticar(ate: Vector3) -> void:
	var de: Vector3 = _pontas[0].position
	var t := tamanho().x
	var k := clampf((ate.x - de.x) / t, 0.02, 1.0)
	_fita.visible = true
	_fita.scale.x = t * k
	_fita.position = de + Vector3(t * k / 2.0, 0, 0)
	_rotulo.text = "%d cm" % roundi(t * k * 100.0)
	_rotulo.position = _fita.position + Vector3(0, 0.16, 0.05)


func andar(_delta: float) -> void:
	if _pegou:
		var a := na_tela(_pontas[0].position)
		var b := na_tela(_pontas[1].position)
		_esticar((_pontas[0].position as Vector3).lerp(_pontas[1].position, clampf((na_tela(ponta).x - a.x) / maxf(b.x - a.x, 0.01), 0.0, 1.0)))
	for i in _pontos.size():  # um brilho que passa: quem olha com calma acha
		if not _pontos[i][2]:
			pintar(_pontos[i][1], Color(1, 1, 1, 0.12 + 0.55 * maxf(sin(tempo * 2.2 - i * 0.9), 0.0)))


## Em cima da coisa; nas altas, na frente dela, senão o letreiro some atrás do cartão.
func _letreiro_em() -> Vector3:
	return Vector3(0, minf(tamanho().y + 0.22, 0.98), tamanho().z / 2.0 + 0.15)


func demo() -> Array:
	return demo_arrastar(no_plano(_pontas[0].position), no_plano(_pontas[1].position), 1.1) if not _mediu else []


func gesto() -> Array:
	if not _mediu:
		return [no_plano(_pontas[0].position), no_plano(_pontas[1].position)]
	for x: Array in _pontos:
		if not x[2]:
			return [no_plano(x[0]), no_plano(x[0])]
	return []
