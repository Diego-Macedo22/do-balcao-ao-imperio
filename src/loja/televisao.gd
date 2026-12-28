class_name Televisao
extends ObjetoLoja
## As TVs da loja: de parede em três tamanhos, painel em pé, de móvel e a de tubo. Passam os canais de sempre (DecoracaoViva) e o
## da loja, que muda com o ramo (assets/texturas/tv_loja_<ramo>_quadros.png, de fontes_dados/canais_tv.py). Tocar troca o
## canal; o último é desligada. O canal fica salvo com a peça.

## id -> [largura, altura, jeito]. A tela tem 16:10; no painel em pé ela mostra o miolo do quadro.
const MODELOS := {"tv_parede_pequena": "parede", "tv_parede_grande": "parede", "tv_painel": "painel", "tv_movel": "pe", "tv_tubo": "tubo"}
const CANAIS := ["loja", "futebol", "novela", "jornal", ""]
const QUADROS := DecoracaoViva.QUADROS

var canal := 0
var _tempo := 0.0
var _tela: MeshInstance3D
var _mat: StandardMaterial3D


static func eh(id: String) -> bool:
	return MODELOS.has(id)


## Alguma TV ligada, deste arquivo ou a primeira (tv_parede).
static func ligada(o: Node) -> bool:
	return (o is Televisao and CANAIS[(o as Televisao).canal] != "") or (o is DecoracaoViva and (o as ObjetoLoja).id_peca == "tv_parede")


static func textura(c: String, ramo := Jogo.ramo) -> Texture2D:
	var caminho := "res://assets/texturas/tv_%s_quadros.png" % (("loja_" + ramo) if c == "loja" else c)
	if not ResourceLoader.exists(caminho):
		caminho = "res://assets/texturas/tv_futebol_quadros.png"
	return load(caminho)


static func desenho(id: String) -> Node3D:
	var t: Array = Dados.peca(id)["tamanho"]
	var w := float(t[0])
	var h := float(t[1])
	var p := float(t[2])
	var raiz := Node3D.new()
	raiz.name = "Visual"
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var preto := Color("#23262E")
	var tela := Rect2(-w / 2.0 + 0.03, 0.03, w - 0.06, h - 0.06)  # no plano da frente
	var z := 0.03
	match MODELOS[id]:
		"parede", "painel":
			Fachada._caixa(st, Vector3(0, h / 2.0, -p / 2.0 + 0.02), Vector3(w * 0.4, h * 0.4, 0.04), Color("#5B5F6B"))
			Fachada._caixa(st, Vector3(0, h / 2.0, 0.005), Vector3(w, h, p - 0.03), preto)
			z = p / 2.0 - 0.006
			if MODELOS[id] == "painel":
				Fachada._caixa(st, Vector3(0, h - 0.012, z + 0.004), Vector3(w, 0.024, 0.02), Color("#FF7A3D"))
				Fachada._caixa(st, Vector3(0, 0.012, z + 0.004), Vector3(w, 0.024, 0.02), Color("#FF7A3D"))
		"pe":
			Fachada._caixa(st, Vector3(0, 0.012, 0), Vector3(w * 0.45, 0.024, p), preto.lightened(0.15))
			Fachada._caixa(st, Vector3(0, 0.05, -0.02), Vector3(0.09, 0.08, 0.05), preto.lightened(0.1))
			Fachada._caixa(st, Vector3(0, 0.08 + (h - 0.08) / 2.0, 0), Vector3(w, h - 0.08, 0.05), preto)
			tela = Rect2(-w / 2.0 + 0.025, 0.105, w - 0.05, h - 0.13)
			z = 0.029
		"tubo":
			var madeira := Color("#8A5A34")
			Fachada._caixa(st, Vector3(0, 0.05 + (h - 0.2) / 2.0, 0), Vector3(w, h - 0.2, p * 0.8), madeira)
			Fachada._caixa(st, Vector3(0, 0.05 + (h - 0.2) / 2.0, -p * 0.44), Vector3(w * 0.7, (h - 0.2) * 0.7, p * 0.12), madeira.darkened(0.3))
			for s in [-1.0, 1.0]:
				Fachada._caixa(st, Vector3(s * w * 0.36, 0.025, 0), Vector3(0.04, 0.05, p * 0.6), madeira.darkened(0.35))
				Fachada._caixa(st, Vector3.ZERO, Vector3(0.012, 0.2, 0.012), Color("#C9CCD3"), Transform3D(Basis(Vector3.BACK, -s * 0.5), Vector3(s * 0.06, h - 0.07, 0)))
			tela = Rect2(-w / 2.0 + 0.04, 0.09, w * 0.68, h - 0.28)
			z = p * 0.4 + 0.012
			Fachada._caixa(st, Vector3(tela.get_center().x, tela.get_center().y, p * 0.4), Vector3(tela.size.x + 0.03, tela.size.y + 0.03, 0.02), preto)
			for k in 2:
				Fachada._caixa(st, Vector3(w / 2.0 - 0.075, h - 0.24 - k * 0.09, p * 0.4 + 0.01), Vector3(0.05, 0.05, 0.03), Color("#F2D9B0"))
	var caixa := MeshInstance3D.new()
	caixa.name = "Caixa"
	caixa.mesh = st.commit()
	caixa.material_override = FigurinoPecas.material()
	raiz.add_child(caixa)
	# a tela: um retângulo com o quadro inteiro, ou só o miolo dele se ela for em pé
	var u := minf(1.0, (tela.size.x / tela.size.y) / 1.6)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	var a := tela.position
	var b := tela.end
	arr[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(a.x, a.y, z), Vector3(a.x, b.y, z), Vector3(b.x, b.y, z), Vector3(b.x, a.y, z)])
	arr[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK, Vector3.BACK])
	arr[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0.5 - u / 2, 1), Vector2(0.5 - u / 2, 0), Vector2(0.5 + u / 2, 0), Vector2(0.5 + u / 2, 1)])
	arr[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var no := MeshInstance3D.new()
	no.name = "Tela"
	no.mesh = m
	no.material_override = _material("loja")
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	raiz.add_child(no)
	return raiz


static func _material(c: String) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.roughness = 0.35
	if c == "":
		mat.albedo_color = Color("#10131C")
		mat.roughness = 0.15
		return mat
	var tex := textura(c)
	mat.albedo_texture = tex
	mat.uv1_scale = Vector3(1.0 / QUADROS, 1, 1)
	mat.emission_enabled = true
	mat.emission_texture = tex
	mat.emission_energy_multiplier = 0.55
	return mat


func _desenho_proprio(_opcoes: Dictionary) -> Node3D:
	return desenho(id_peca)


func preparar() -> void:
	_tela = visual.find_child("Tela", true, false) as MeshInstance3D if visual != null else null
	_por_canal(int((get_meta("dados", {}) as Dictionary).get("canal", 0)))


func refazer_visual(categoria: String, id: String, opcoes: Dictionary) -> void:
	super(categoria, id, opcoes)
	preparar()


func _por_canal(c: int) -> void:
	canal = posmod(c, CANAIS.size())
	if has_meta("dados"):
		(get_meta("dados") as Dictionary)["canal"] = canal
	if _tela != null:
		_mat = _material(CANAIS[canal])
		_tela.material_override = _mat
	set_process(_tela != null and CANAIS[canal] != "")


func _process(delta: float) -> void:
	_tempo += delta
	var q := int(_tempo / (DecoracaoViva.TEMPO_QUADRO * 1.4)) % QUADROS
	_mat.uv1_offset.x = float(q) / QUADROS


static func nome_canal(c: int) -> String:
	return Dados.t("canal_" + (CANAIS[c] if CANAIS[c] != "" else "desligada"))


func acao(j: Jogador) -> String:
	return Dados.t("acao_trocar_canal", {"canal": nome_canal(canal)}) if j.mao_vazia() else ""


func interagir(_j: Jogador) -> void:
	_por_canal(canal + 1)
	Visuais.tocar("pegar")
	Eventos.avisar(Dados.t("aviso_canal", {"canal": nome_canal(canal)}))
