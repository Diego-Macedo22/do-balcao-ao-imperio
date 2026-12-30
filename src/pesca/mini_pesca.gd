class_name MiniPesca
extends MiniJogo
## Pescar, em quatro gestos: arremessar (segura e solta na força), esperar sem puxar nas beliscadas, fisgar quando a boia
## afunda de verdade e brigar (segura pra recolher, solta quando a linha estica; puxa pro lado contrário de onde ele foge).
## `movel` é o ponto de pesca, e o mar é o +Z dele. A vara escolhida muda alcance, espera, verde e fôlego.

signal pescou(peixe: Dictionary)

const AGUA := -0.25  # altura da água em relação ao ponto

var local := "beira"
var peixe := {}
var _fase := "lancar"
var _forca := 0.0
var _sobe := 1.0
var _metros := 0.0
var _t := 0.0
var _belisca: Array = []
var _janela := 0.0
var _tensao := 0.4
var _falta := 0.0
var _folga := 0.0  # s com a linha frouxa
var _esticou := 0.0  # s com a linha no limite
var _lado := 0.0
var _dedo := 0.0
var _foge := 0.0  # pra onde ele corre (-1..1)
var _troca := 0.0
var _agua := AGUA
var _vara: Node3D
var _ponta_vara: Node3D
var _boia: Node3D
var _linha: MeshInstance3D
var _placar: Label3D
var _rng := RandomNumberGenerator.new()


func plano() -> float:
	return 0.9


func vista() -> Array:
	return [Vector3(0.0, 1.75, -1.7), Vector3(0, 0.55, 4.5), 52.0]


func limites() -> Rect2:
	return Rect2(-1.2, 0.2, 2.4, 0.4)


func titulo() -> String:
	return Dados.t("pesca_mini_" + _fase)


func dica() -> String:
	var c := "pesca_mini_%s_dica" % _fase
	return Dados.t(c + "_teclas" if por_tecla and Dados.textos.has(c + "_teclas") else c)


func passo_id() -> String:
	return "pesca_" + _fase


func progresso() -> float:
	match _fase:
		"lancar": return _forca
		"puxar": return _tensao
	return -1.0


func _controle() -> float:
	return float(Pesca.vara()["controle"])


func faixa_boa() -> Vector2:
	match _fase:
		"lancar": return Vector2(0.72, 0.95)
		"puxar": return Vector2(0.55 - 0.17 * _controle(), minf(0.55 + 0.17 * _controle(), 0.9))
	return Vector2.ZERO


func demo() -> Array:
	return demo_segurar(Vector3(0, plano(), 0.4), 0.8) if _fase == "lancar" else []


func teclas(v: Vector2, _delta: float) -> bool:
	_lado = v.x
	return true


func comecar() -> void:
	_rng.randomize()
	_agua = float(movel.get_meta("agua", AGUA))
	_vara = Node3D.new()
	_vara.position = Vector3(0.32, 0.65, -0.35)
	_vara.add_child(Pesca.modelo_vara(str(Pesca.estado()["vara"])))
	_vara.rotation.x = 0.55
	add_child(_vara)
	_ponta_vara = _vara.find_child("ponta", true, false) as Node3D
	_boia = Node3D.new()
	if Visuais.existe("produto", "boia", "pesca"):
		_boia.add_child(Visuais.modelo("produto", "boia", "pesca", Vector3.ONE * 0.08, {"cru": true}))
		(_boia.get_child(0) as Node3D).scale *= 2.0
	else:
		for a: Array in [[0.0, Color("#FFF8EE")], [0.028, Color("#E4472E")]]:
			var s := SphereMesh.new()
			s.radius = 0.045
			s.height = 0.08
			_boia.add_child(Drinks._parte(s, a[1], Vector3(0, a[0], 0)))
	_boia.scale = Vector3.ONE * 1.8
	add_child(_boia)
	_linha = MeshInstance3D.new()
	_linha.mesh = ImmediateMesh.new()
	_linha.material_override = Mira._sem_luz(Color(1, 1, 1, 0.75), 2)
	_linha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_linha)
	_placar = letreiro("", 54)
	_placar.pixel_size = 0.0022
	add_child(_placar)


## Na tela os metros encolhem: 60 m de mar cabem em 14.
func _longe() -> float:
	return 3.0 + _metros * 0.19


func apertar() -> void:
	match _fase:
		"lancar":
			_forca = 0.0
			_sobe = 1.0
		"esperar":
			_assustou()
		"fisgar":
			_dedo = get_viewport().get_mouse_position().x
			_fisgou()
		"puxar":
			_dedo = get_viewport().get_mouse_position().x


func soltar() -> void:
	if _fase == "lancar" and _forca > 0.08:
		_arremessou()


func _arremessou() -> void:
	_metros = maxf(3.0, float(Pesca.vara()["alcance"]) * (_forca if _forca <= 0.95 else 0.7))
	Pesca.gastar_isca()
	Pesca.desgastar()
	_fase = "voando"
	Visuais.tocar("whoosh", -4.0)
	var tw := create_tween()
	tw.tween_property(_vara, "rotation:x", -0.35, 0.12)
	tw.tween_property(_vara, "rotation:x", 0.75, 0.18)
	var de := Vector3(0.3, 1.9, 0.2)
	tw.parallel().tween_method(func(k: float): _boia.position = de.lerp(Vector3(0, _agua, _longe()), k) + Vector3(0, sin(k * PI) * 1.6, 0), 0.0, 1.0, 0.75)
	tw.tween_callback(func():
		_respingo(0.6)
		recado("%d m" % roundi(_metros), _boia.position + Vector3(0, 0.6, 0), Color("#FFF8EE"), 110, 1.2)
		_esperar())


func _esperar() -> void:
	_fase = "esperar"
	_t = _rng.randf_range(3.5, 8.0) / float(Pesca.vara()["pressa"])
	_belisca = []
	for i in _rng.randi_range(0, 2):
		_belisca.append(_t * _rng.randf_range(0.25, 0.8))


## Puxou antes da hora: o peixe foge e às vezes leva a isca.
func _assustou() -> void:
	recado(Dados.t("pesca_cedo"), _boia.position + Vector3(0, 0.5, 0), Mira.COR_LONGE.lightened(0.3), 90)
	if _rng.randf() < 0.4 or Pesca.iscas() <= 0:
		_acabou_sem("pesca_levou_isca")
	else:
		_esperar()


func _mordeu() -> void:
	peixe = Pesca.sortear(local, _metros, _rng)
	if peixe.is_empty():
		_acabou_sem("pesca_nada")
		return
	_fase = "fisgar"
	_janela = 0.75 + 0.35 * _controle()
	_respingo(1.0)
	Visuais.tocar("sininho", -2.0)


func _fisgou() -> void:
	_fase = "puxar"
	_tensao = 0.35
	_falta = _metros
	_troca = 1.0
	Visuais.tocar("whoosh", -8.0, 1.4)
	recado(Dados.t("pesca_fisgou"), _boia.position + Vector3(0, 0.6, 0), Mira.COR_PERFEITO.lightened(0.3), 110)


func _briga() -> float:
	var e: Dictionary = Pesca.cfg("especies")[peixe["e"]]
	return float(e["briga"]) * (0.7 + 0.6 * clampf(float(peixe["kg"]) / float(Pesca.vara()["forca"]), 0.0, 1.8))


func _respingo(forca: float) -> void:
	Visuais.tocar("esfregar", -8.0 + 4.0 * forca, 1.3)
	Efeitos.rajada(self, to_global(_boia.position), Color("#EAF7FB", 0.9), int(14 * forca), 0.04, 0.6, 1.6 * forca, 0.6)


func _acabou_sem(chave: String) -> void:
	if terminou:
		return
	peixe = {}
	recado(Dados.t(chave), Vector3(0, 1.5, 2.5), Color("#FFF8EE"), 90, 1.4)
	_fase = "fim"
	fim("", 1.3)


func _pegou() -> void:
	_fase = "fim"
	_placar.text = ""
	_boia.visible = false
	_linha.visible = false
	var recorde := Pesca.guardar(peixe)
	var no := Node3D.new()
	no.add_child(Pesca.modelo(str(peixe["e"])))
	no.scale = Vector3.ONE * clampf(1.5 + 0.24 * float(peixe["kg"]), 1.6, 3.6)
	no.position = Vector3(0, _agua, 3.0)
	add_child(no)
	_respingo(1.3)
	var tw := no.create_tween()
	tw.tween_method(func(k: float): no.position = Vector3(0, _agua, 3.0).lerp(Vector3(0, 1.15, 0.6), k) + Vector3(0, sin(k * PI) * 0.7, 0), 0.0, 1.0, 0.6)
	if not Acesso.calma:
		tw.parallel().tween_property(no, "rotation:y", TAU, 0.6)
	recado(Dados.t("pesca_peixe_kg", {"p": Dados.t("peixe_" + str(peixe["e"])), "kg": ("%.2f" % float(peixe["kg"])).replace(".", "," if Dados.idioma != "en" else ".")}) + ("\n★ " + Dados.t("pesca_recorde") if recorde else ""),
		Vector3(0, 1.72, 0.6), Color("#FFF8EE"), 105, 2.2)
	pescou.emit(peixe)
	fim("perfeito" if recorde else "bom", 2.0)


func andar(delta: float) -> void:
	_desenhar_linha()
	_boia.scale = Vector3.ONE * (1.6 + 0.22 * _boia.position.z)  # de longe ela cresce: tem que dar pra ler a mordida
	_placar.pixel_size = 0.0022 + 0.0005 * maxf(_boia.position.z, 0.0)
	match _fase:
		"lancar":
			_boia.position = _na_ponta() + Vector3(0, -0.35, 0)
			if apertado:  # passou do máximo, a força volta: soltar na hora é o que vale
				_forca = clampf(_forca + delta * 0.95 * _sobe, 0.0, 1.0)
				if _forca >= 1.0 or _forca <= 0.0:
					_sobe *= -1.0
				_vara.rotation.x = 0.55 - 1.1 * _forca
		"esperar":
			_t -= delta
			_boia.position = Vector3(0, _agua + 0.03 * sin(Time.get_ticks_msec() / 420.0), _longe())
			for b in _belisca.duplicate():
				if _t < b:
					_belisca.erase(b)
					create_tween().tween_method(func(k: float): _boia.position.y = _agua - 0.05 * sin(k * PI), 0.0, 1.0, 0.25)
					Visuais.tocar("pegar", -18.0)
			if _t <= 0.0:
				_mordeu()
		"fisgar":
			_janela -= delta
			_boia.position = Vector3(0, _agua - 0.34, _longe())
			_placar.text = "!"
			_placar.modulate = Mira.COR_PERFEITO.lightened(0.3)
			_placar.position = _boia.position + Vector3(0, 0.75, 0)
			if _janela <= 0.0:
				_placar.text = ""
				_acabou_sem("pesca_tarde")
		"puxar":
			_brigar(delta)


func _brigar(delta: float) -> void:
	_troca -= delta
	if _troca <= 0.0:
		_troca = _rng.randf_range(0.9, 2.0)
		_foge = _rng.randf_range(-1.0, 1.0)
		if _rng.randf() < 0.5:
			_respingo(0.5 + 0.6 * _briga())
	var lado := _lado if por_tecla else clampf(ponta.x / 0.7, -1.0, 1.0)
	if Jogo.usar_toque() and not por_tecla:
		lado = clampf((get_viewport().get_mouse_position().x - _dedo) / (get_viewport().get_visible_rect().size.x * 0.09), -1.0, 1.0) if apertado else 0.0
	# puxar pro lado contrário cansa o peixe; acompanhar a fuga estica a linha
	var contra := clampf(-lado * _foge, -1.0, 1.0)
	var arranco := _briga() * (0.55 + 0.45 * absf(_foge)) * (1.0 - 0.45 * contra)
	_tensao = clampf(_tensao + delta * ((0.55 + 0.75 * arranco) if apertado else -(0.85 - 0.45 * arranco)), 0.0, 1.0)
	var bom := faixa_boa()
	var rende := 0.0
	if apertado:
		rende = 1.0 if _tensao >= bom.x and _tensao <= bom.y else 0.35
	_falta -= delta * rende * (5.2 + 0.05 * _metros) * (1.0 - 0.45 * _briga()) - delta * arranco * (0.0 if apertado else 0.8)
	_falta = minf(_falta, _metros * 1.15)
	_esticou = _esticou + delta if _tensao >= 0.985 else maxf(_esticou - delta, 0.0)
	_folga = _folga + delta if _tensao <= 0.03 else maxf(_folga - delta * 2.0, 0.0)
	_boia.position = _boia.position.lerp(Vector3(_foge * (0.6 + 0.02 * _falta), _agua - 0.1, 1.6 + _falta * 0.19), 1.0 - exp(-4.0 * delta))
	_vara.rotation = Vector3(0.75 - 0.75 * _tensao, 0, -0.35 * lado)
	_placar.text = "%d m" % maxi(ceili(_falta), 0)
	_placar.modulate = Color("#FFF8EE")
	_placar.position = _boia.position + Vector3(0, 0.6, 0)
	if _esticou > 0.45 * _controle():
		Pesca.desgastar(2)
		_placar.text = ""
		Visuais.tocar("faca_corte_unico", 0.0, 0.6)
		_acabou_sem("pesca_arrebentou")
	elif _folga > 1.6:
		_placar.text = ""
		_acabou_sem("pesca_escapou")
	elif _falta <= 0.0:
		_pegou()


func _na_ponta() -> Vector3:
	return to_local(_ponta_vara.global_position) if _ponta_vara != null else _vara.position + Vector3(0, 1.4, 0)


func _desenhar_linha() -> void:
	var m := _linha.mesh as ImmediateMesh
	m.clear_surfaces()
	var a := _na_ponta()
	var b := _boia.position + Vector3(0, 0.08, 0)
	var barriga := 0.5 * (1.0 - (_tensao if _fase == "puxar" else 0.3))
	m.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 13:
		var k := i / 12.0
		var p := a.lerp(b, k) - Vector3(0, sin(k * PI) * barriga, 0)
		m.surface_add_vertex(p + Vector3(0.004, 0, 0))
		m.surface_add_vertex(p - Vector3(0.004, 0, 0))
	m.surface_end()

