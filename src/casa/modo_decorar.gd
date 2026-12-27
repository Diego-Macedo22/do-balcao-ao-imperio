class_name ModoDecorar
extends Control
## Decorar a casa vista de cima: tocar num móvel pega, arrastar leva (na grade), soltar coloca. Girar, guardar no depósito
## e pegar de lá; paredes e piso na mesma tela. Mouse, dedo, teclado e controle fazem tudo:
## setas/analógico = cursor, E/A = pegar e colocar, F/Y = girar, V/X = guardar, Q/B = desistir, Tab/Back = próximo do
## depósito, Esc/Start = pronto. Nada muda no save até o móvel caber: PlantaCasa diz onde pode.

const ANGULO := 62.0
const FOV := 40.0
const BOM := Color(0.45, 0.95, 0.5, 0.35)
const RUIM := Color(1.0, 0.3, 0.25, 0.45)
const FAIXA := 164.0  # altura da faixa de baixo

var loja: Loja
var interior: InteriorCasa
var comeca_com := ""

var _mao := {}  # o que está sendo levado: {id, lugar, de: casa|deposito|caixa, i, juntos: [{i, dx, dz}], erro}
var _marcado := -1  # o último que ele tocou ou colocou
var _cursor := Vector2.ZERO
var _cam: Camera3D
var _dist := 10.0
var _zoom := 1.0
var _centro := Vector2.ZERO
var _recuo := 0.0  # leva a câmera pra casa ficar no meio do espaço entre as barras
var _fantasma: Node3D
var _tinta: StandardMaterial3D
var _marca: MeshInstance3D
var _grade: MeshInstance3D
var _pega := Vector2.ZERO  # de onde ele segurou, em relação ao meio do móvel
var _arrastando := false
var _panorama := false
var _andou := 0.0
var _aba := "moveis"
var _pronto := false
var _anda_em := 0.0
var _lista: HBoxContainer
var _info: Label
var _estrelas: HBoxContainer
var _bt := {}
var _fotos: FotografoCasa


## As fotos dos móveis da casa entram no mesmo álbum das da loja.
class FotografoCasa:
	extends Vitrine

	func mostrar(id: String) -> void:
		_id = id
		_palco.rotation = Vector3.ZERO
		if id != "":
			var no := MoveisCasa.modelo(id)
			mostrar_no(no)


func _ready() -> void:
	name = "ModoDecorar"
	theme = Tema.criar()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	loja.camera_jogo.pausar()
	_montar_camera()
	_montar_grade()
	_montar_ui()
	_cursor = PlantaCasa.entrada() - Vector2(0, 1.0)
	if comeca_com == "caixa":
		pegar_da_caixa()
	_atualizar()


func _exit_tree() -> void:
	for n in [_cam, _grade, _marca, _fantasma]:
		if is_instance_valid(n):
			n.queue_free()
	if is_instance_valid(interior):
		interior.refazer_moveis()
		interior.refazer_caixas()
	if is_instance_valid(loja) and is_instance_valid(loja.camera_jogo):
		loja.camera_jogo.retomar()


# --- Câmera ------------------------------------------------------------------------------------------------------

func _montar_camera() -> void:
	_cam = Camera3D.new()
	_cam.fov = FOV
	_cam.near = 0.3
	_cam.far = 120.0
	interior.add_child(_cam)
	var l := PlantaCasa.lado() / 2
	var area := Rect2(24, 80, 1160, 720 - FAIXA - 92)
	_dist = 5.0
	while _dist < 60.0:  # afasta até a casa inteira caber entre a barra de cima e a faixa de baixo
		_recuo = 0.0
		for i in 3:  # centraliza na altura (a perspectiva pede umas voltas)
			_por_camera()
			var meio := (_na_tela(Vector3(0, Casa.ALTO, -l.y)).y + _na_tela(Vector3(0, 0, l.y)).y) / 2
			_recuo += (meio - area.get_center().y) * _dist * 2.0 * tan(deg_to_rad(FOV) / 2) / 720.0 / sin(deg_to_rad(ANGULO))
		_por_camera()
		if [Vector3(-l.x, 0, l.y), Vector3(l.x, 0, l.y), Vector3(-l.x, Casa.ALTO, -l.y), Vector3(l.x, Casa.ALTO, -l.y)].all(func(c): return area.has_point(_na_tela(c))):
			break
		_dist += 0.3
	_cam.current = true


## Conta de projeção no quadro 1280×720 (não depende da janela).
func _na_tela(p: Vector3) -> Vector2:
	var v := _cam.transform.affine_inverse() * p
	var f := 360.0 / tan(deg_to_rad(FOV) / 2)
	return Vector2(640, 360) + Vector2(v.x, -v.y) * f / -v.z


func _por_camera() -> void:
	var b := Basis.from_euler(Vector3(-deg_to_rad(ANGULO), 0, 0))
	var d := _dist * _zoom
	_cam.transform = Transform3D(b, Vector3(_centro.x, 0.0, _centro.y + _recuo * _zoom) + b.z * d)


func _aproximar(f: float) -> void:
	_zoom = clampf(_zoom * f, 0.4, 1.0)
	if _zoom >= 1.0:
		_centro = Vector2.ZERO
	_limitar_centro()
	_por_camera()


func _limitar_centro() -> void:
	var m := PlantaCasa.lado() / 2 * (1.0 - _zoom) * 1.3
	_centro = _centro.clamp(-m, m)


## O ponto do chão (na altura `y`) embaixo do dedo.
func _no_chao(tela: Vector2, y := 0.0) -> Vector2:
	var o := interior.to_local(_cam.project_ray_origin(tela))
	var d := _cam.project_ray_normal(tela)
	var p := o + d * ((y - o.y) / minf(d.y, -0.01))
	return Vector2(p.x, p.z)


## O móvel embaixo do dedo: o primeiro que o raio encontra (-1 = nenhum). Tapete só se não tiver mais nada.
func _movel_na_tela(tela: Vector2) -> int:
	var o := interior.to_local(_cam.project_ray_origin(tela))
	var d := _cam.project_ray_normal(tela)
	var melhor := -1
	var menor := INF
	var l: Array = Casa.estado()["moveis"]
	for i in l.size():
		var p := Casa.peca(str(l[i]["id"]))
		var no := interior.moveis()[i]
		if not no.visible:
			continue
		var t: Vector3 = p["tamanho"]
		var caixa := AABB(Vector3(-t.x / 2, float(p["elevar"]), -t.z / 2), t).grow(0.03)
		var inv := no.transform.affine_inverse()
		var bate: Variant = caixa.intersects_ray(inv * o, inv.basis * d)
		if bate == null:
			continue
		var longe := (inv * o).distance_to(bate) + (100.0 if p["camada"] == "tapete" else 0.0) - (0.4 if p["camada"] == "mesa" else 0.0)
		if longe < menor:
			menor = longe
			melhor = i
	return melhor


func _montar_grade() -> void:
	var l := PlantaCasa.lado()
	var m := ImmediateMesh.new()
	m.surface_begin(Mesh.PRIMITIVE_LINES)
	for i in int(l.x * 2) + 1:
		m.surface_add_vertex(Vector3(-l.x / 2 + i * 0.5, 0.045, -l.y / 2))
		m.surface_add_vertex(Vector3(-l.x / 2 + i * 0.5, 0.045, l.y / 2))
	for i in int(l.y * 2) + 1:
		m.surface_add_vertex(Vector3(-l.x / 2, 0.045, -l.y / 2 + i * 0.5))
		m.surface_add_vertex(Vector3(l.x / 2, 0.045, -l.y / 2 + i * 0.5))
	m.surface_end()
	_grade = MeshInstance3D.new()
	_grade.mesh = m
	_grade.material_override = _liso(Color(1, 1, 1, 0.16))
	interior.add_child(_grade)
	_marca = MeshInstance3D.new()
	_marca.mesh = PlaneMesh.new()
	_marca.material_override = _liso(Color(1, 0.85, 0.3, 0.5))
	_marca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	interior.add_child(_marca)
	_tinta = _liso(BOM)


static func _liso(cor: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = cor
	m.disable_fog = true
	return m


# --- Pegar, levar, girar, colocar, guardar -----------------------------------------------------------------------

func carregando() -> bool:
	return not _mao.is_empty()


func levantar(i: int) -> void:
	desistir()
	var e: Dictionary = Casa.estado()["moveis"][i]
	var juntos := []
	for k in PlantaCasa.em_cima_de(i):
		var o: Dictionary = Casa.estado()["moveis"][k]
		juntos.append({"i": k, "d": Vector2(float(o["x"]) - float(e["x"]), float(o["z"]) - float(e["z"]))})
	_mao = {"id": str(e["id"]), "de": "casa", "i": i, "juntos": juntos, "g0": int(e["g"]),
		"lugar": {"x": float(e["x"]), "z": float(e["z"]), "y": float(e.get("y", 0.0)), "g": int(e["g"])}, "erro": ""}
	interior.moveis()[i].visible = false
	for j: Dictionary in juntos:
		interior.moveis()[j["i"]].visible = false
	_marcado = i
	_cursor = Vector2(e["x"], e["z"])
	_fazer_fantasma()
	Visuais.tocar("pegar", -4.0)


func pegar_da_caixa() -> void:
	if not (Casa.estado()["caixas"] as Array).is_empty():
		Visuais.tocar("caixa_abre")
		_pegar_novo(str(Casa.estado()["caixas"][0]), "caixa")


func pegar_do_deposito(id: String) -> void:
	if Casa.deposito().has(id):
		Visuais.tocar("pegar", -4.0)
		_pegar_novo(id, "deposito")


func _pegar_novo(id: String, de: String) -> void:
	desistir()
	_marcado = -1
	var lugar := PlantaCasa.lugar_livre(id, _centro if _zoom < 1.0 else _cursor)
	if lugar.is_empty():
		lugar = PlantaCasa.encaixar(id, _cursor, 0)
	_mao = {"id": id, "de": de, "i": -1, "juntos": [], "g0": 0, "lugar": lugar, "erro": ""}
	_cursor = Vector2(lugar["x"], lugar["z"])
	_fazer_fantasma()
	_atualizar()


func _fazer_fantasma() -> void:
	if is_instance_valid(_fantasma):
		_fantasma.queue_free()
	_fantasma = MoveisCasa.modelo(_mao["id"])
	for j: Dictionary in _mao["juntos"]:
		var o: Dictionary = Casa.estado()["moveis"][j["i"]]
		var v := MoveisCasa.modelo(str(o["id"]))
		_fantasma.add_child(v)
		var d := (j["d"] as Vector2).rotated(int(_mao["g0"]) * PI / 2)
		v.position = Vector3(d.x, float(o.get("y", 0)), d.y)
		v.rotation.y = (int(o["g"]) - int(_mao["g0"])) * PI / 2
	for g in _fantasma.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).material_overlay = _tinta
	interior.add_child(_fantasma)
	_conferir_lugar()


## Leva pra perto de `v` (no chão). A peça só pula de casa em casa da grade.
func levar(v: Vector2) -> void:
	var novo := PlantaCasa.encaixar(_mao["id"], v, int(_mao["lugar"]["g"]), int(_mao["i"]))
	if novo == _mao["lugar"]:
		return
	_mao["lugar"] = novo
	_conferir_lugar()


func girar(quanto := 1) -> void:
	if not carregando():
		if _marcado < 0:
			return
		var i := _marcado
		levantar(i)
		_girar_na_mao(quanto)
		if _mao["erro"] == "":
			colocar()
		return
	_girar_na_mao(quanto)


func _girar_na_mao(quanto: int) -> void:
	var l: Dictionary = _mao["lugar"]
	if Casa.peca(_mao["id"])["camada"] == "parede":  # quadro não gira: vai pra parede seguinte
		var r := PlantaCasa.interior()
		var ponto: Vector2 = [Vector2(r.position.x, 0), Vector2(0, r.end.y), Vector2(r.end.x, 0), Vector2(0, r.position.y)][int(l["g"])]
		_mao["lugar"] = PlantaCasa.encaixar(_mao["id"], ponto, 0)
	else:
		_mao["lugar"] = PlantaCasa.encaixar(_mao["id"], Vector2(l["x"], l["z"]), int(l["g"]) + quanto, int(_mao["i"]))
	Visuais.tocar("pop_ui", -6.0, 1.15)
	_conferir_lugar()


func _conferir_lugar() -> void:
	var fora: Array = [_mao["i"]]
	for j: Dictionary in _mao["juntos"]:
		fora.append(j["i"])
	_mao["erro"] = PlantaCasa.motivo(_mao["id"], _mao["lugar"], fora)
	var l: Dictionary = _mao["lugar"]
	_fantasma.position = Vector3(l["x"], float(l["y"]) + 0.03, l["z"])
	_fantasma.rotation.y = int(l["g"]) * PI / 2
	_tinta.albedo_color = BOM if _mao["erro"] == "" else RUIM
	_atualizar()


## Põe no lugar. Só aqui o save muda.
func colocar() -> bool:
	if not carregando():
		return false
	if _mao["erro"] != "":
		Visuais.tocar("obra_cancela", -4.0)
		_atualizar()
		return false
	var e := Casa.estado()
	var l: Dictionary = _mao["lugar"]
	var l_moveis: Array = e["moveis"]
	if _mao["de"] == "casa":
		var m: Dictionary = l_moveis[_mao["i"]]
		m.merge(l, true)
		for j: Dictionary in _mao["juntos"]:
			var o: Dictionary = l_moveis[j["i"]]
			var quartos := int(l["g"]) - int(_mao["g0"])
			var d := (j["d"] as Vector2).rotated(-quartos * PI / 2)
			o.merge({"x": snappedf(float(l["x"]) + d.x, 0.001), "z": snappedf(float(l["z"]) + d.y, 0.001), "g": posmod(int(o["g"]) + quartos, 4)}, true)
	else:
		(e["caixas" if _mao["de"] == "caixa" else "deposito"] as Array).erase(_mao["id"])
		var novo := {"id": _mao["id"]}
		novo.merge(l)
		l_moveis.append(novo)
		_marcado = l_moveis.size() - 1
	var peca := str(_mao["id"])
	_largar()
	interior.refazer_moveis()
	interior.refazer_caixas()
	Visuais.tocar("obra_confirma", -3.0)
	var no := interior.moveis()[_marcado]
	if Casa.peca(peca)["camada"] in ["chao", "mesa"]:
		Efeitos.pulinho(no.get_child(0) if no.get_child(0) is Node3D and not no.get_child(0) is CollisionShape3D else no)
		Efeitos.poeira(interior, no.global_position)
	_atualizar()
	return true


func desistir() -> void:
	if not carregando():
		return
	_largar()
	interior.refazer_moveis()
	_atualizar()


func _largar() -> void:
	_mao = {}
	_arrastando = false
	if is_instance_valid(_fantasma):
		_fantasma.queue_free()
	_fantasma = null


## Vai pro depósito, com o que estiver em cima.
func guardar() -> bool:
	if not carregando() and _marcado >= 0:
		levantar(_marcado)
	if not carregando() or _mao["de"] == "deposito":
		desistir()
		return false
	var saem: Array = []
	if _mao["de"] == "casa":
		saem.append(_mao["i"])
		for j: Dictionary in _mao["juntos"]:
			saem.append(j["i"])
	if Casa.deposito().size() + maxi(1, saem.size()) > Casa.capacidade():
		_dizer(Dados.t("casa_deposito_cheio", {"n": Casa.capacidade()}), true)
		Visuais.tocar("obra_cancela", -4.0)
		return false
	var l: Array = Casa.estado()["moveis"]
	if _mao["de"] == "caixa":
		(Casa.estado()["caixas"] as Array).erase(_mao["id"])
		Casa.deposito().append(_mao["id"])
	saem.sort()
	saem.reverse()
	for i: int in saem:
		Casa.deposito().append(str(l[i]["id"]))
		l.remove_at(i)
	_marcado = -1
	_largar()
	interior.refazer_moveis()
	interior.refazer_caixas()
	Visuais.tocar("repor", -3.0)
	_atualizar()
	return true


func terminar() -> void:
	if _pronto:
		return
	_pronto = true
	desistir()
	Casa.conferir_decoracao()
	Jogo.salvar()
	loja.fechar_tela()


# --- Entrada -----------------------------------------------------------------------------------------------------

## Mouse e dedo (o toque chega como mouse).
func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton:
		var b := ev as InputEventMouseButton
		if b.button_index == MOUSE_BUTTON_LEFT:
			if b.pressed:
				_apertou(b.position)
			else:
				_soltou()
		elif b.pressed and b.button_index == MOUSE_BUTTON_RIGHT:
			if carregando():
				desistir()
		elif b.pressed and b.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			if carregando():
				girar(1 if b.button_index == MOUSE_BUTTON_WHEEL_UP else -1)
			else:
				_aproximar(0.9 if b.button_index == MOUSE_BUTTON_WHEEL_UP else 1.1)
	elif ev is InputEventMouseMotion:
		var m := ev as InputEventMouseMotion
		if _arrastando:
			_andou += m.relative.length()
			if _andou > 8.0:
				_cursor = _no_chao(m.position, _altura_da_mao()) - _pega
				levar(_cursor)
		elif _panorama:
			_andou += m.relative.length()
			_centro += _no_chao(m.position - m.relative) - _no_chao(m.position)
			_limitar_centro()
			_por_camera()
	elif ev is InputEventMagnifyGesture:
		_aproximar(1.0 / (ev as InputEventMagnifyGesture).factor)


func _altura_da_mao() -> float:
	var p := Casa.peca(_mao["id"])
	return float(p["elevar"]) + (p["tamanho"] as Vector3).y / 2 if p["camada"] == "parede" else 0.0


func _apertou(tela: Vector2) -> void:
	_andou = 0.0
	if carregando():
		# em qualquer lugar: o móvel que está na mão vem pra cá
		_arrastando = true
		var p := _no_chao(tela, _altura_da_mao())
		var l: Dictionary = _mao["lugar"]
		var pegada := PlantaCasa.pegada(_mao["id"], l["x"], l["z"], int(l["g"]))
		_pega = p - Vector2(l["x"], l["z"]) if pegada.grow(0.25).has_point(p) else Vector2.ZERO
		_cursor = p - _pega
		levar(_cursor)
		return
	var i := _movel_na_tela(tela)
	if i < 0:
		_panorama = true
		_marcado = -1
		_atualizar()
		return
	levantar(i)
	_arrastando = true
	_pega = _no_chao(tela, _altura_da_mao()) - Vector2(_mao["lugar"]["x"], _mao["lugar"]["z"])


func _soltou() -> void:
	_panorama = false
	if not _arrastando:
		return
	_arrastando = false
	if _andou <= 8.0 and carregando() and _mao["de"] == "casa":
		var i: int = _mao["i"]  # só um toque: fica marcado, no mesmo lugar, esperando girar ou guardar
		if _mao["erro"] == "" and Vector2(_mao["lugar"]["x"], _mao["lugar"]["z"]).is_equal_approx(Vector2(Casa.estado()["moveis"][i]["x"], Casa.estado()["moveis"][i]["z"])):
			desistir()
			_marcado = i
			_atualizar()
			return
	if carregando() and _mao["erro"] == "":
		colocar()


func _input(ev: InputEvent) -> void:
	if ev is InputEventMouse or ev is InputEventScreenTouch or ev is InputEventScreenDrag or not ev.is_pressed() or ev.is_echo():
		return
	var usou := true
	if ev.is_action_pressed("interagir_tecla") or ev.is_action_pressed("confirmar") and not ev is InputEventJoypadButton:
		if carregando():
			colocar()
		else:
			var i := _movel_no_cursor()
			if i >= 0:
				levantar(i)
	elif ev.is_action_pressed("mover") or (ev is InputEventKey and (ev as InputEventKey).physical_keycode == KEY_R):
		if not carregando():
			_marcado = _movel_no_cursor()
		girar()
	elif ev.is_action_pressed("vender") or (ev is InputEventKey and (ev as InputEventKey).physical_keycode == KEY_DELETE):
		if not carregando():
			_marcado = _movel_no_cursor()
		guardar()
	elif ev.is_action_pressed("soltar"):
		desistir()
	elif ev.is_action_pressed("receitas"):
		_proximo_do_deposito()
	elif ev.is_action_pressed("pausa"):
		if carregando():
			desistir()
		else:
			terminar()
	else:
		usou = false
	if usou:
		get_viewport().set_input_as_handled()


func _proximo_do_deposito() -> void:
	var ids := _ids_do_deposito()
	if ids.is_empty():
		return
	var agora := ids.find(_mao["id"]) if carregando() and _mao["de"] == "deposito" else -1
	pegar_do_deposito(ids[(agora + 1) % ids.size()])


## Com o cursor do teclado: o que está em cima ganha do móvel, e o móvel ganha do tapete.
func _movel_no_cursor() -> int:
	var l: Array = Casa.estado()["moveis"]
	var melhor := -1
	var nota := 99
	for i in l.size():
		var n: int = {"mesa": 0, "chao": 1, "parede": 2, "teto": 3, "tapete": 4}[Casa.peca(str(l[i]["id"]))["camada"]]
		if n < nota and PlantaCasa.pegada(str(l[i]["id"]), l[i]["x"], l[i]["z"], int(l[i]["g"])).grow(0.12).has_point(_cursor):
			nota = n
			melhor = i
	return melhor


func _process(delta: float) -> void:
	var v := Input.get_vector("mover_esquerda", "mover_direita", "mover_frente", "mover_tras")
	if v.length() > 0.2 and not _arrastando:
		_anda_em -= delta
		if carregando():
			if _anda_em <= 0.0:
				_anda_em = 0.09
				var l: Dictionary = _mao["lugar"]
				_cursor += v * 0.25
				_cursor = _cursor.clamp(PlantaCasa.interior().position, PlantaCasa.interior().end)
				levar(_cursor)
				if _cursor.distance_to(Vector2(l["x"], l["z"])) > 1.2:
					_cursor = Vector2(_mao["lugar"]["x"], _mao["lugar"]["z"])
		else:
			_cursor = (_cursor + v * 3.2 * delta).clamp(PlantaCasa.interior().position, PlantaCasa.interior().end)
			_marcado = _movel_no_cursor()
			_atualizar(false)
		if _zoom < 1.0:
			_centro = _centro.lerp(_cursor, minf(1.0, delta * 4.0))
			_limitar_centro()
			_por_camera()
	else:
		_anda_em = 0.0


# --- Tela --------------------------------------------------------------------------------------------------------

func _montar_ui() -> void:
	_fotos = FotografoCasa.new(Vector2i(220, 180))
	_fotos.foto_pronta.connect(func(_id: String, _t: Texture2D): _encher_lista())
	add_child(_fotos)
	var topo := PanelContainer.new()
	topo.add_theme_stylebox_override("panel", Tema.cartao(12))
	topo.position = Vector2(292, 12)  # do lado do cartão do dinheiro
	add_child(topo)
	var h := AppKit.linha(topo, 14)
	h.add_child(AppKit.rot(Casa.nome(), 24, Tema.DESTAQUE))
	_estrelas = Tema.estrelas(0, 26)
	h.add_child(_estrelas)
	_info = AppKit.rot("", 20)
	h.add_child(_info)
	var bt := AppKit.botao(self, Dados.t("casa_pronto"), terminar, Tema.SUCESSO.darkened(0.15), Vector2(170, 60), 24)
	bt.name = "Pronto"
	bt.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	bt.offset_left = -190
	bt.offset_right = -20
	bt.offset_top = 12
	bt.offset_bottom = 72
	var lado := VBoxContainer.new()  # perto/longe, no polegar direito
	lado.add_theme_constant_override("separation", 8)
	lado.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	lado.offset_left = -76
	lado.offset_right = -16
	lado.offset_top = -120
	add_child(lado)
	lado.add_child(Tema.botao_icone("aumentar", _aproximar.bind(0.8), 60))
	lado.add_child(Tema.botao_icone("diminuir", _aproximar.bind(1.25), 60))
	var faixa := PanelContainer.new()
	faixa.add_theme_stylebox_override("panel", Tema.cartao(10))
	faixa.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	faixa.offset_left = 12
	faixa.offset_right = -12
	faixa.offset_top = -FAIXA
	faixa.offset_bottom = -8
	faixa.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(faixa)
	var corpo := AppKit.linha(faixa, 12)
	var abas := VBoxContainer.new()
	abas.add_theme_constant_override("separation", 5)
	corpo.add_child(abas)
	for a: Array in [["moveis", "casa_aba_deposito"], ["parede", "casa_aba_paredes"], ["piso", "casa_aba_piso"]]:
		var b := AppKit.botao(abas, Dados.t(a[1]), _trocar_aba.bind(a[0]), Tema.CREME, Vector2(150, 36), 16)
		b.name = "Aba_" + a[0]
		_bt[a[0]] = b
	var rol := ScrollContainer.new()
	rol.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	corpo.add_child(rol)
	_lista = HBoxContainer.new()
	_lista.name = "Lista"
	_lista.add_theme_constant_override("separation", 8)
	rol.add_child(_lista)
	var acoes := GridContainer.new()
	acoes.columns = 2
	acoes.add_theme_constant_override("h_separation", 8)
	acoes.add_theme_constant_override("v_separation", 6)
	corpo.add_child(acoes)
	_bt["girar"] = _acao(acoes, "girar", "casa_girar", func(): girar())
	_bt["guardar"] = _acao(acoes, "grupo_moveis", "casa_guardar", func(): guardar())
	_bt["colocar"] = _acao(acoes, "certo", "casa_colocar", func(): colocar())
	_bt["desistir"] = _acao(acoes, "recusar", "casa_desistir", func(): desistir())
	for b in find_children("*", "BaseButton", true, false):  # E, espaço e Enter são do móvel, não do botão
		(b as BaseButton).focus_mode = Control.FOCUS_NONE


func _acao(pai: Control, icone: String, texto: String, f: Callable) -> Button:
	var b := AppKit.botao(pai, Dados.t(texto), f, Tema.CREME, Vector2(158, 58), 18)
	b.name = "Bt_" + texto.trim_prefix("casa_")
	Tema.por_icone(b, icone, 30)
	return b


func _trocar_aba(a: String) -> void:
	_aba = a
	_atualizar()


func _dizer(texto: String, ruim := false) -> void:
	_info.text = texto
	_info.add_theme_color_override("font_color", AppKit.VERMELHO if ruim else Tema.TEXTO)


func _atualizar(lista := true) -> void:
	if _info == null:
		return
	if carregando():
		_dizer(Dados.t(_mao["erro"]) if _mao["erro"] != "" else Casa.nome_peca(_mao["id"]), _mao["erro"] != "")
	elif _marcado >= 0:
		_dizer(Casa.nome_peca(str(Casa.estado()["moveis"][_marcado]["id"])))
	else:
		_dizer(Dados.t("casa_decorar_dica"))
	(_info.get_parent().get_parent() as Control).size = Vector2.ZERO
	Tema.acender(_estrelas, Casa.estrelas())
	for a in ["moveis", "parede", "piso"]:
		Tema.pintar_botao(_bt[a], Tema.DESTAQUE.darkened(0.1) if a == _aba else Tema.CREME)
	var algo := carregando() or _marcado >= 0
	(_bt["girar"] as Button).disabled = not algo
	(_bt["guardar"] as Button).disabled = not algo or (carregando() and _mao["de"] == "deposito")
	(_bt["colocar"] as Button).disabled = not carregando() or _mao["erro"] != ""
	(_bt["desistir"] as Button).disabled = not carregando()
	_marca.visible = true
	var r := Rect2(_cursor - Vector2.ONE * 0.12, Vector2.ONE * 0.24)
	if carregando():
		r = PlantaCasa.pegada(_mao["id"], _mao["lugar"]["x"], _mao["lugar"]["z"], int(_mao["lugar"]["g"])).grow(0.04)
	elif _marcado >= 0:
		var e: Dictionary = Casa.estado()["moveis"][_marcado]
		r = PlantaCasa.pegada(str(e["id"]), e["x"], e["z"], int(e["g"])).grow(0.06)
	elif Jogo.usar_toque():
		_marca.visible = false
	(_marca.mesh as PlaneMesh).size = r.size
	_marca.position = Vector3(r.get_center().x, 0.05, r.get_center().y)
	if lista:
		_encher_lista()


func _ids_do_deposito() -> Array:
	var ids := []
	for id in Casa.deposito():
		if not ids.has(id):
			ids.append(id)
	return ids


func _encher_lista() -> void:
	for f in _lista.get_children():
		_lista.remove_child(f)
		f.queue_free()
	(_bt["moveis"] as Button).text = Dados.t("casa_aba_deposito", {"n": Casa.deposito().size(), "max": Casa.capacidade()})
	if _aba == "moveis":
		var ids := _ids_do_deposito()
		if not (Casa.estado()["caixas"] as Array).is_empty():
			var cx := _cartao("caixa", Dados.t("casa_caixa_x", {"n": (Casa.estado()["caixas"] as Array).size()}), Visuais.icone("grupo_moveis"), pegar_da_caixa)
			Tema.pintar_botao(cx, Color("#F3C98B"))
		for id: String in ids:
			var n := Casa.deposito().count(id)
			var c := _cartao(id, Casa.nome_peca(id) + (" ×%d" % n if n > 1 else ""), Vitrine.fotos.get(id, Visuais.icone("grupo_moveis")), pegar_do_deposito.bind(id))
			if carregando() and _mao["de"] == "deposito" and _mao["id"] == id:
				Tema.pintar_botao(c, Tema.DESTAQUE)
		if _lista.get_child_count() == 0:
			var vazio := AppKit.paragrafo(Dados.t("casa_deposito_vazio"), 19, Tema.fraco(0.75))
			vazio.custom_minimum_size = Vector2(480, 110)
			vazio.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			_lista.add_child(vazio)
		_fotos.fotografar(ids)
		return
	var opcoes: Dictionary = Casa.dados()["pinturas" if _aba == "parede" else "pisos"]
	for id: String in opcoes:
		var o: Dictionary = opcoes[id]
		var tem: bool = (Casa.estado()["tintas"] as Array).has(id)
		var c := _cartao(id, Dados.t("casa_tinta_" + id) if tem or float(o["preco"]) <= 0.0 else AppKit.dinheiro(float(o["preco"])), _amostra(o), _pintar.bind(id))
		if Casa.estado()[_aba] == id:
			Tema.pintar_botao(c, Tema.DESTAQUE)


func _pintar(id: String) -> void:
	if Casa.pintar(_aba, id):
		Visuais.tocar("obra_confirma", -3.0)
	_atualizar()


static func _amostra(o: Dictionary) -> Texture2D:
	var cores := [Color(str(o["cor"])), Color(str(o["baixo"]))] if o.has("cor") else [Color(str(o["cores"][0])), Color(str(o["cores"][1]))]
	var img := Image.create(64, 48, false, Image.FORMAT_RGBA8)
	img.fill(cores[0])
	if o.has("cor"):
		img.fill_rect(Rect2i(0, 32, 64, 16), cores[1])
	else:
		for i in 4:
			for k in 3:
				if (i + k) % 2 == 1:
					img.fill_rect(Rect2i(i * 16, k * 16, 16, 16), cores[1])
	return ImageTexture.create_from_image(img)


func _cartao(id: String, texto: String, foto: Texture2D, f: Callable) -> Button:
	var b := Button.new()
	b.name = "Item_" + id
	b.custom_minimum_size = Vector2(124, 116)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(f)
	Tema.pintar_botao(b, Tema.LANCHONETE_CREME)
	_lista.add_child(b)
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 5
	v.offset_right = -5
	v.offset_top = 5
	v.offset_bottom = -8
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var t := TextureRect.new()
	t.texture = foto
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.size_flags_vertical = Control.SIZE_EXPAND_FILL
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(t)
	var l := Tema.rotulo(texto, 14)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(l)
	return b
