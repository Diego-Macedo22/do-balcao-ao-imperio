class_name PlacaFuncionamento
extends ObjetoLoja
## A placa ABERTO / FECHADO. Pendurada na parede da frente, aparece também do lado de fora. Mostra o estado da loja e virar a placa
## é o mesmo que mexer na porta de aço: abre o dia, ou para de receber gente mais cedo (loja.fechar_mais_cedo).

const ALTO := 1.62  # do meio da placa
const LARG := 0.6

var _tabuas: Array[Node3D] = []
var _estado := -1
var _checar := 0.0


func _desenho_proprio(_opcoes: Dictionary) -> Node3D:
	return Node3D.new()


func preparar() -> void:
	_tabuas = []
	for c in visual.get_children():
		c.free()
	_tabuas.append(_tabua(tamanho.z / 2.0, 0.0))
	if _na_frente():  # a mesma placa vista da rua
		var t := _tabua(-tamanho.z / 2.0 - 0.34, PI)
		_tabuas.append(t)
		var cs := CollisionShape3D.new()
		var cx := BoxShape3D.new()
		cx.size = Vector3(LARG, 0.4, 0.1)
		cs.shape = cx
		cs.position = Vector3(0, ALTO, t.position.z)
		add_child(cs)
	_estado = -1
	_mostrar(false)
	if not Eventos.fase_mudou.is_connected(_on_fase):
		Eventos.fase_mudou.connect(_on_fase)


func _na_frente() -> bool:
	return loja != null and absf(position.z - loja.retangulo_lote().end.y) < 0.2 and cos(rotation.y) < -0.9


func _tabua(z: float, giro: float) -> Node3D:
	var t := desenho(z, giro)
	visual.add_child(t)
	return t


static func desenho(z := 0.0, giro := 0.0) -> Node3D:
	var eixo := Node3D.new()
	eixo.position = Vector3(0, 0.2, z)
	eixo.rotation.y = giro
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	Fachada._caixa(st, Vector3.ZERO, Vector3(LARG, 0.32, 0.025), Color("#FFF7E8"))
	for s in [-1.0, 1.0]:
		Fachada._caixa(st, Vector3(s * (LARG / 2.0 - 0.012), 0, 0), Vector3(0.026, 0.34, 0.034), Color("#8A5A34"))
		Fachada._caixa(st, Vector3(0, s * 0.16, 0), Vector3(LARG, 0.026, 0.034), Color("#8A5A34"))
		var cordao := [Vector3(s * 0.22, 0.17, 0.0), Vector3(s * 0.232, 0.17, 0.0), Vector3(0.006 * s, 0.34, 0.0), Vector3(-0.006 * s, 0.34, 0.0)]
		Fachada._face(st, cordao, Color("#6B4A2E"))
		cordao.reverse()
		Fachada._face(st, cordao, Color("#6B4A2E"))
	Fachada._caixa(st, Vector3(0, 0.345, -0.005), Vector3(0.03, 0.03, 0.03), Color("#C9A24A"))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.8
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	eixo.add_child(mi)
	var l := Label3D.new()
	l.name = "Letra"
	l.font = Tema.fonte(true)
	l.font_size = 88
	l.pixel_size = 0.0012
	l.outline_size = 0
	l.position.z = 0.019
	l.width = 460
	eixo.add_child(l)
	_escrever(eixo)
	return eixo


static func aberta() -> bool:
	return Jogo.fase == "aberta"


func _on_fase(_f: String = "") -> void:
	if is_inside_tree():
		_mostrar(true)


func _mostrar(girar: bool) -> void:
	var e := 1 if aberta() else 0
	if e == _estado:
		return
	_estado = e
	for t in _tabuas:
		if girar and not Acesso.calma:
			var base: float = t.get_meta("giro", t.rotation.y)
			t.set_meta("giro", base)
			var tw := t.create_tween()
			tw.tween_property(t, "rotation:y", base + PI / 2.0, 0.14).set_ease(Tween.EASE_IN)
			tw.tween_callback(_escrever.bind(t))
			tw.tween_property(t, "rotation:y", base + PI * 1.5, 0.0)
			tw.tween_property(t, "rotation:y", base + TAU, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(t, "rotation:y", base, 0.0)
		else:
			_escrever(t)


static func _escrever(t: Node3D) -> void:
	var l: Label3D = t.get_node("Letra")
	l.text = Dados.t("placa_aberto" if aberta() else "placa_fechado")
	l.modulate = Color("#2E8B57") if aberta() else Color("#C8402F")


## Moveram a placa (ou a loja cresceu): o lado da rua aparece ou some.
func _process(delta: float) -> void:
	_checar -= delta
	if _checar > 0.0:
		return
	_checar = 1.0
	if (_tabuas.size() > 1) != _na_frente():
		for c in get_children():
			if c is CollisionShape3D and c.get_index() > 0 and absf(c.position.y - ALTO) < 0.01 and c.position.z < -0.1:
				c.queue_free()
		preparar()


func acao(j: Jogador) -> String:
	if not j.mao_vazia():
		return ""
	if Jogo.fase == "aberta":
		return Dados.t("acao_placa_fechar") if loja.pode_fechar_mais_cedo() else "!" + Dados.t("aviso_placa_aula")
	return loja.porta.acao(j)


func interagir(j: Jogador) -> void:
	if Jogo.fase == "aberta":
		loja.fechar_mais_cedo()
	else:
		loja.porta.interagir(j)
