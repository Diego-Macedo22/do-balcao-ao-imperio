class_name PincelPatio
extends Node3D
## O que se está desenhando no pátio (modo Obra → Pátio), antes de confirmar: a malha do pátio já aparece como vai ficar, com
## a grade do terreno em volta, o que muda em verde e o que não pode em vermelho. As regras são da GradePatio.

const PECAS := ["via", "vaga", "faixa", "totem_digital", "painel_menu", "placa_patio", "poste_patio", "jardineira_patio", "apagar"]

var loja: Loja
var peca := "via"
var antes: GradePatio
var novo: GradePatio  # null = nada sendo desenhado
var motivo := ""  # por que o último quadrado não deu
var _base: GradePatio  # como estava quando o dedo desceu
var _de := Vector3.INF
var _q_ruim := Vector2i.MIN
var _linhas: MeshInstance3D
var _marcas: MeshInstance3D
var _aberto := false


func preparar(p_loja: Loja) -> void:
	loja = p_loja
	_linhas = _malha(0.05)
	_marcas = _malha(0.055)


func _malha(y: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.position.y = y
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	return m


## A ferramenta entrou (ou saiu): mostra o terreno.
func abrir(sim: bool) -> void:
	if sim == _aberto:
		return
	_aberto = sim
	limpar()
	if not sim:
		_linhas.mesh = null


func existe() -> bool:
	return novo != null and not novo.igual(antes)


func limpar() -> void:
	novo = null
	motivo = ""
	_q_ruim = Vector2i.MIN
	_de = Vector3.INF
	if loja.patio.grade != null:
		_mostrar(loja.patio.grade)


func _comecar() -> void:
	if novo == null:
		antes = loja.patio.grade.copia()
		novo = antes.copia()
	motivo = ""
	_q_ruim = Vector2i.MIN


func _por(q: Vector2i) -> void:
	var m := ""
	match peca:
		"via":
			m = novo.por_via(q)
		"vaga":
			m = novo.por_vaga(q)
		"faixa":
			m = novo.levar_faixa(q)
		"apagar":
			novo.apagar(q)
		_:
			m = novo.por_objeto(q, peca)
	if m != "" and not (_de != Vector3.INF and m == "pt_ocupado"):
		motivo = m
		_q_ruim = q


## Toque: um quadrado. Tocar de novo no que acabou de ser posto tira.
func tocar(p: Vector3) -> void:
	_comecar()
	var q := novo.em(p)
	if peca in ["via", "vaga"] and antes.tem(q) == "" and novo.tem(q) != "":
		novo.apagar(q)
	else:
		_por(q)
	_mostrar(novo)


## Arraste: a faixa vai até o dedo; o resto preenche em linha (em L, quando muda de direção).
func arrastar(de: Vector3, ate: Vector3) -> void:
	_comecar()
	if _de != de:
		_de = de
		_base = novo.copia()
	novo = _base.copia()
	var a := novo.em(de)
	var b := novo.em(ate)
	if peca == "faixa":
		if novo.faixa.is_empty():
			_por(a)
		if not novo.faixa.is_empty():
			_por(b)
	else:
		var p := a
		_por(p)
		var eixo := 1 if absi(b.y - a.y) >= absi(b.x - a.x) else 0
		for e: int in [eixo, 1 - eixo]:
			while p[e] != b[e]:
				p[e] += signi(b[e] - p[e])
				_por(p)
	_mostrar(novo)


func soltar() -> void:
	_de = Vector3.INF
	_base = null


## Um modelo pronto entra na prévia, por cima do que já tem. "" = coube.
func modelo(id: String) -> String:
	_comecar()
	var r := ""
	if id == "estacionamento":
		var g := novo.estacionamento()
		if g == null:
			r = "pt_modelo_nao_cabe"
		else:
			novo = g
	else:
		var g := novo.copia()
		g.faixa = [] as Array[Vector2i]
		var f := g.volta() if id == "volta" else g.volta_comprida()
		if f.is_empty() or f.any(func(q: Vector2i) -> bool: return g.motivo_livre(q) != ""):
			r = "pt_modelo_nao_cabe"
		else:
			novo.faixa = f
			for q: Vector2i in novo.obj.keys():  # o que não tem mais beirada sai junto
				if novo.motivo_objeto(q, novo.obj[q]) != "":
					novo.obj.erase(q)
	motivo = r
	_mostrar(novo)
	return r


## O que impede de confirmar agora ("" = nada).
func problema() -> String:
	if novo == null:
		return ""
	novo.orientar()
	var p := novo.problema()
	if not p.is_empty():
		_q_ruim = p["q"]
		return p["motivo"]
	return em_uso(loja, novo)


## Tem carro em cima do que vai mudar?
static func em_uso(p_loja: Loja, g: GradePatio) -> String:
	var a := p_loja.patio.grade
	if (a.faixa != g.faixa or a.obj != g.obj) and p_loja.drive != null and not p_loja.drive.carros.is_empty():
		return "pt_carro_na_faixa"
	for v in p_loja.patio.visitas:
		if g.cel.get(v.vaga["q"], "") != "vaga%d" % int(v.vaga["d"]):
			return "pt_carro_na_vaga"
		if v.estado in ["vindo", "entrando", "quer_sair", "re", "saindo"] and a.cel != g.cel:
			return "pt_carro_na_vaga"
		if g.caminho(g.entrada_de(v.vaga["q"] - GradePatio.DIR[int(v.vaga["d"])]), v.vaga["q"] - GradePatio.DIR[int(v.vaga["d"])]).is_empty():
			return "pt_carro_na_vaga"
	return ""


func custo() -> float:
	return novo.custo(antes) if novo != null else 0.0


# --- Desenho ----------------------------------------------------------------------------------------------------

func _mostrar(g: GradePatio) -> void:
	loja.patio.desenhar(g, _aberto)
	if loja.drive != null and loja.drive.pista != null:  # na ferramenta, a faixa aparece em quadrados
		loja.drive.pista.visible = not _aberto
	if not _aberto:
		_marcas.mesh = null
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := 0.035
	for i in range(-6, g.nx + 6):
		for k in range(0, g.nz + 6):
			var q := Vector2i(i, k)
			if g.motivo_terreno(q) != "":
				continue
			var r := g.ret(q)
			var cor := Color(1, 1, 1, 0.55)
			PatioCarros._chao(st, Rect2(r.position.x, r.position.y, r.size.x, w), 0.0, cor)
			PatioCarros._chao(st, Rect2(r.position.x, r.position.y, w, r.size.y), 0.0, cor)
			PatioCarros._chao(st, Rect2(r.position.x, r.end.y - w, r.size.x, w), 0.0, cor)
			PatioCarros._chao(st, Rect2(r.end.x - w, r.position.y, w, r.size.y), 0.0, cor)
	_linhas.mesh = st.commit()
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var algo := false
	if novo != null:
		var bom := Color("#3FA7E8", 0.45) if Acesso.cores else Color("#57E06B", 0.42)
		for q in novo.mudou(antes):
			algo = true
			PatioCarros._chao(st, g.ret(q).grow(-0.05), 0.0, bom if novo.tem(q) != "" or novo.obj.has(q) else Color("#FFB03A", 0.5))
	if _q_ruim != Vector2i.MIN:
		algo = true
		PatioCarros._chao(st, g.ret(_q_ruim).grow(-0.05), 0.01, Color("#FF4B33", 0.6))
	_marcas.mesh = st.commit() if algo else null


func ver_problema() -> void:
	_mostrar(novo)
