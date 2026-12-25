class_name PlacaSetor
extends ObjetoLoja
## Totem que diz o setor do pedaço da loja. Interagir troca o setor; setor bem sinalizado chama o freguês certo mais rápido.

var _rotulos: Array = []


func preparar() -> void:
	for r in _rotulos:
		r.queue_free()
	_rotulos.clear()
	var s := setor()
	MalhaLeve.desfazer(visual)
	for x in Acabamentos._superficies(visual):  # o painel na cor do setor
		if Visuais.componente_do_material(x[2]) == "pintura":
			var m := (x[2] as StandardMaterial3D).duplicate() as StandardMaterial3D
			m.albedo_color = Color(str(Mercadoria.setor(s).get("cor", "#2F6FD6")))
			(x[0] as MeshInstance3D).set_surface_override_material(x[1], m)
	MalhaLeve.aplicar(visual)
	for lado in [1.0, -1.0]:
		var l := Label3D.new()
		l.font = Tema.fonte()
		l.text = Dados.t("setor_" + s).to_upper()
		l.font_size = 72
		l.pixel_size = minf(0.0018, 0.62 / maxf(l.text.length() * 44.0, 1.0))
		l.outline_size = 10
		l.modulate = Color.WHITE
		l.outline_modulate = Color(str(Mercadoria.setor(s).get("cor", "#2F6FD6"))).darkened(0.35)
		l.position = Vector3(0, 1.25, lado * (tamanho.z / 2.0 + 0.015))
		l.rotation.y = 0.0 if lado > 0.0 else PI
		l.no_depth_test = false
		add_child(l)
		_rotulos.append(l)


func setor() -> String:
	var abertos: Array = Mercadoria.estado()["setores"]
	var s := str((get_meta("dados", {}) as Dictionary).get("setor", ""))
	return s if Mercadoria.setor_aberto(s) else str(abertos[0])


func acao(j: Jogador) -> String:
	return Dados.t("vj_acao_placa") if j.mao_vazia() else ""


func interagir(j: Jogador) -> void:
	if not j.mao_vazia():
		return
	var abertos: Array = Mercadoria.estado()["setores"]
	(get_meta("dados") as Dictionary)["setor"] = abertos[(abertos.find(setor()) + 1) % abertos.size()]
	preparar()
	Visuais.tocar("pop_ui", -4.0)
