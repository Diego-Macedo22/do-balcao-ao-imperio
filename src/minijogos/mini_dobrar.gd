class_name MiniDobrar
extends MiniMundo
## Dobrar a tapioca e o crepe: puxa a borda até encostar na outra. O crepe leva duas dobras.

var _dobra := 0
var _g := 0.0  # 0 aberto .. 1 dobrado
var _pegou := false
var _notas: Array = []
var _disco: Node3D
var _aba: Node3D
var _anel: MeshInstance3D
var _seta: MeshInstance3D
var _alvo: MeshInstance3D
var _espera := 0.0


func _r() -> float:
	return float(cfg["raio"])


## De onde pega e pra onde leva: a primeira dobra junta direita com esquerda (o recheio fica à esquerda), a segunda, frente com fundo.
func _de() -> Vector3:
	return centro() + (Vector3(_r() * 0.92, 0.012, 0) if _dobra == 0 else Vector3(-_r() * 0.45, 0.02, _r() * 0.80))


func _ate() -> Vector3:
	return centro() + (Vector3(-_r() * 0.92, 0.012, 0) if _dobra == 0 else Vector3(-_r() * 0.45, 0.02, -_r() * 0.80))


func plano() -> float:
	return centro().y + 0.014


func largura() -> float:
	return 0.46


func vista() -> Array:
	return [centro() + Vector3(0, 0.50, 0.30), centro() + Vector3(0, 0.0, 0.0), 40.0]


func limites() -> Rect2:
	var c := centro()
	return Rect2(c.x - _r() * 1.1, c.z - _r() * 1.1, _r() * 2.2, _r() * 2.2)


func progresso() -> float:
	return (_dobra + _g) / float(cfg["dobras"])


func comecar() -> void:
	arrasta = true
	_desenhar()
	_anel = anel(0.02, 0.005, Color("#FFD23F"), 6)
	add_child(_anel)
	_alvo = anel(0.026, 0.004, Mira.COR_PERFEITO, 5)
	add_child(_alvo)
	var b := BoxMesh.new()
	b.size = Vector3(1, 0.0008, 0.006)
	_seta = marca(b, Color("#FFD23F", 0.6), 4)
	add_child(_seta)


## Meio disco parado e a aba que gira em volta da dobra.
func _desenhar() -> void:
	for n in [_disco, _aba]:
		if n != null:
			n.queue_free()
	_disco = Node3D.new()
	_aba = Node3D.new()
	add_child(_disco)
	add_child(_aba)
	_disco.position = centro() + Vector3(0, 0.004, 0)
	var recheio := PratosMundo.montar(cfg["recheio"], movel.como_lanche()) if cfg.has("recheio") else PratosMundo.arranjo(movel.como_lanche())
	_disco.add_child(recheio)
	if _dobra == 0:
		_disco.add_child(_fatia(PI / 2.0, PI * 1.5, 0.0))
		_aba.position = centro() + Vector3(0, 0.005, 0)
		_aba.add_child(_fatia(-PI / 2.0, PI / 2.0, 0.0))
	else:
		recheio.scale.z = 0.5
		recheio.position.z = -_r() * 0.3
		for y in [0.0, 0.012]:
			_disco.add_child(_fatia(PI, PI * 1.5, y))
			_aba.add_child(_fatia(PI / 2.0, PI, y))
		_aba.position = centro() + Vector3(0, 0.005, 0)


func _fatia(a0: float, a1: float, y: float) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 18:
		var a := lerpf(a0, a1, k / 18.0)
		var b := lerpf(a0, a1, (k + 1) / 18.0)
		for v in [Vector3.ZERO, Vector3(cos(a), 0, sin(a)) * _r(), Vector3(cos(b), 0, sin(b)) * _r()]:
			st.set_normal(Vector3.UP)
			st.add_vertex(v + Vector3(0, y, 0))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(str(cfg["cor"]))
	m.roughness = 0.75
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	return mi


func apertar() -> void:
	_pegou = Vector2(ponta.x - _de().x, ponta.z - _de().z).length() < 0.06 and _espera <= 0.0
	if _pegou:
		Visuais.tocar("pop_ui", -6.0)


func soltar() -> void:
	if not _pegou:
		return
	_pegou = false
	var d := Vector2(ponta.x - _ate().x, ponta.z - _ate().z).length()
	if _g < 0.6:
		return  # volta sozinha
	var n := "perfeito" if d < 0.022 else ("bom" if d < 0.05 else "torto")
	_notas.append(n)
	recado(Dados.t("mira_" + n), _ate() + Vector3(0, 0.05, 0), cor_nota(n), 34)
	Visuais.tocar("dobra_massa", -5.0)
	_dobra += 1
	_g = 0.0
	_espera = 0.25
	if _dobra >= int(cfg["dobras"]):
		for x in [_disco, _aba]:
			x.visible = false
		var f := PratosMundo.peca(str(cfg["final"]))
		f.scale *= float(cfg.get("ex", 1.0))
		f.position = centro() + Vector3(0, 0.004, 0)
		f.rotation.y = deg_to_rad(float(cfg.get("g", 0.0)))
		add_child(f)
		Efeitos.pulinho(f)
		if cfg.has("g"):  # gira a borda pro jogador, já pronta pras pregas
			f.create_tween().tween_property(f, "rotation:y", 0.0, 0.3).set_delay(0.12).set_trans(Tween.TRANS_SINE)
		nota_final(media(_notas))
	else:
		_desenhar()


func andar(delta: float) -> void:
	_espera -= delta
	for m in [_anel, _alvo, _seta]:
		m.visible = not terminou
	if terminou:
		return
	var de := _de()
	var ate := _ate()
	if _pegou:
		var v := Vector2(ate.x - de.x, ate.z - de.z)
		_g = clampf(Vector2(ponta.x - de.x, ponta.z - de.z).dot(v) / v.length_squared(), 0.0, 1.0)
	else:
		_g = move_toward(_g, 0.0, delta * 3.0)
	if _dobra == 0:
		_aba.rotation = Vector3(0, 0, PI * 0.97 * _g)
	else:
		_aba.rotation = Vector3(-PI * 0.97 * _g, 0, 0)
	_anel.position = de.lerp(ate, _g) + Vector3(0, sin(_g * PI) * _r() * 0.8, 0)
	_alvo.position = ate
	_alvo.scale = Vector3(1, 0.15, 1) * (1.0 + 0.08 * sin(Time.get_ticks_msec() / 140.0))
	var falta := ate - _anel.position
	_seta.position = (Vector3(_anel.position.x, de.y, _anel.position.z) + ate) / 2.0 + Vector3(0, 0.002, 0)
	_seta.scale.x = maxf(Vector2(falta.x, falta.z).length() - 0.05, 0.001)
	_seta.rotation.y = -Vector2(falta.x, falta.z).angle()


## A mão mostra o gesto na primeira vez.
func demo() -> Array:
	return demo_arrastar(_de(), _ate(), 0.9)
