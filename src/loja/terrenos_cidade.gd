class_name TerrenosCidade
extends Node3D
## Os lotes da cidade vistos e tocados no mundo: placa de VENDE-SE (compra ali mesmo, com as mesmas regras do
## computador), canteiro de obra, o prédio da filial pronta e a porta dela, por onde se entra e se troca de unidade.
## A placa é uma malha só, dividida por todos os lotes, e some de longe (visibility_range).

const LETREIRO_NOBRE := Vector3(0, 3.42, 9.7)  # no palacete o nome vai no frontão do portal
const FRENTE := 9.7  # do meio do lote até a placa: na calçada, por fora da cerca e ao lado do portão
const ROXO := Color("#7B4BB7")
const VISTA_PLACA := 85.0
const VISTA_PREDIO := 420.0

var loja: Loja
static var _malhas: Dictionary = {}


func montar(p_loja: Loja) -> void:
	name = "TerrenosCidade"
	loja = p_loja
	Eventos.imperio_mudou.connect(refazer)
	Dados.idioma_mudou.connect(refazer)
	refazer()


func refazer() -> void:
	for f in get_children():
		remove_child(f)  # sai já: os novos têm os mesmos nomes
		f.queue_free()
	var aqui := str(Imperio.unidade(Imperio.atual()).get("terreno", "loja"))
	var marcas: Dictionary = loja.cidade.marcadores
	for id: String in Imperio.terrenos():
		if id == aqui or not marcas.has(id):
			continue
		var lote := Node3D.new()
		lote.name = id
		add_child(lote)
		lote.position = marcas[id]["pos"]
		lote.rotation.y = float(marcas[id]["giro"])
		loja.cidade.mostrar_lote_vazio(id, Imperio.situacao(id) in ["livre", "meu"])
		match Imperio.situacao(id):
			"livre", "meu": _placa(lote, id)
			"obra": _canteiro(lote, id)
			"filial": _predio(lote, Imperio.chave(id))
	if aqui != "loja" and Imperio.terreno_da_matriz() == "loja" and marcas.has("loja"):  # visitando uma filial: a matriz está no lugar dela, com o prédio do Duet
		var porta := Node3D.new()
		porta.name = "Matriz"
		add_child(porta)
		porta.position = marcas["loja"]["pos"]
		porta.rotation.y = float(marcas["loja"]["giro"])
		_porta(porta, Imperio.MATRIZ, Vector3(0, 0, -1.4))


# --- O que tem no lote ----------------------------------------------------------------------------

func _placa(lote: Node3D, id: String) -> void:
	var meu := Imperio.situacao(id) == "meu"
	var p := Ponto.new()
	p.position = Vector3(-3.4, 0, FRENTE)
	lote.add_child(p)
	p.caixa(Vector3(2.5, 2.3, 0.35), Vector3(0, 1.15, 0))
	p.texto = Dados.t("acao_ver_meu_terreno" if meu else "acao_ver_terreno")
	p.ao_tocar = func(_j: Jogador): TelaTerreno.abrir(loja, id)
	p.add_child(_malha("placa_minha" if meu else "placa", _malha_placa.bind(Tema.SUCESSO.darkened(0.2) if meu else Color("#E4572E")), VISTA_PLACA))
	var t := Imperio.terreno(id)
	_letra(p, Dados.t("placa_meu") if meu else Dados.t("placa_vende"), 0.30, Vector3(0, 1.82, 0.07), Color.WHITE)
	_letra(p, "%d m²\nR$ %s" % [int(t["area"]), Dados.reais(float(t["preco"]))], 0.19, Vector3(0, 1.28, 0.07), Color("#4A3428"))
	# os quatro cantos do lote, marcados
	var estacas := _malha("estacas", _malha_estacas.bind(Vector2(float(t["largura"]), float(t["fundo"]))), VISTA_PLACA)
	estacas.position.z = 1.25 if Imperio.eh_praia(id) else 0.0
	lote.add_child(estacas)


func _canteiro(lote: Node3D, id: String) -> void:
	var corpo := StaticBody3D.new()
	lote.add_child(corpo)
	for b in [[Vector3(14, 2, 0.12), Vector3(0, 1, 8.4)], [Vector3(14, 2, 0.12), Vector3(0, 1, -8.4)],
			[Vector3(0.12, 2, 16.8), Vector3(-7, 1, 0)], [Vector3(0.12, 2, 16.8), Vector3(7, 1, 0)]]:
		var cs := CollisionShape3D.new()
		var f := BoxShape3D.new()
		f.size = b[0]
		cs.shape = f
		cs.position = b[1]
		corpo.add_child(cs)
	lote.add_child(_malha("canteiro", _malha_canteiro, VISTA_PREDIO))
	var p := Ponto.new()
	p.position = Vector3(0, 0, 8.55)
	lote.add_child(p)
	p.caixa(Vector3(4.0, 2.0, 0.3), Vector3(0, 1.0, 0))
	var faltam := maxi(int(Imperio.meus_terrenos()[id]["obra"]["pronto"]) - Jogo.dia, 0)
	p.texto = Dados.t("acao_ver_obra", {"n": faltam})
	p.ao_tocar = func(_j: Jogador): TelaTerreno.abrir(loja, id)
	_letra(p, Dados.t("placa_obra", {"n": faltam}), 0.32, Vector3(0, 1.3, 0.02), Color.WHITE)


## Fachada da filial por fora. Por dentro é a loja de verdade, que só existe quando o jogador está nela.
func _predio(lote: Node3D, id: String) -> void:
	var u := Imperio.unidade(id)
	var porte := str(u.get("porte", "lanchonete"))
	var larg: float = {"lanchonete": 9.4, "restaurante": 11.4, "casarao": 14.0, "palacete": 14.0, "imperial": 14.0}.get(porte, 9.4)
	var neg := Imperio.negocio(id)
	if Imperio.eh_praia(str(u.get("terreno", id))):
		LojaQuiosque.por_fora(lote, int((Imperio.campo(id, "layout") as Dictionary).get("ampliacao", 0)))
		var nome := Fachada.so_letreiro(Identidade.da_unidade(id), Imperio.nome(id), 4.2)
		nome.position = LojaQuiosque.LETREIRO
		lote.add_child(nome)
		_porta(lote, id, Vector3(0, 0, 7.1))
		return
	if neg.eh_varejo():
		larg = 9.4 + 2.2 * neg.portes().find(porte)
	var andares := 2 if Obra.liberado_em(Imperio.campo(id, "obra"), "andar2") else 1
	if Obra.liberado_em(Imperio.campo(id, "obra"), "andar3"):
		andares = 4 if Obra.liberado_em(Imperio.campo(id, "obra"), "andar4") else 3
	var cor := Color("#F0E2C8")
	var tinta := str((Imperio.campo(id, "layout") as Dictionary).get("pintura", ""))
	cor = {"menta": Color("#BFE3CC"), "pessego": Color("#F7CBAA"), "ceu": Color("#BCDDF0"), "lilas": Color("#D6C8EC"), "rosa_pastel": Color("#F5C9D2")}.get(tinta, cor)
	var modelo := str(neg.dados.get("predio", ""))
	if modelo != "" and Visuais.existe("loja", modelo, neg.ramo):  # o ramo tem prédio próprio
		var pr := Visuais._instanciar(Visuais.caminho("loja", modelo, neg.ramo))
		pr.scale = Vector3(larg / 11.0, 1.0 + 0.45 * (andares - 1), 1.0)
		lote.add_child(pr)
		for mi in pr.find_children("*", "GeometryInstance3D", true, false):
			(mi as GeometryInstance3D).visibility_range_end = VISTA_PREDIO
		_corpo_e_nome(lote, id, larg, andares, Vector3(0, 2.86 * pr.scale.y, 7.36))
		return
	lote.add_child(_malha("predio_%s_%d_%s" % [porte, andares, tinta], _malha_predio.bind(larg, andares, cor, porte in ["palacete", "imperial"]), VISTA_PREDIO))
	_corpo_e_nome(lote, id, larg, andares, LETREIRO_NOBRE if porte in ["palacete", "imperial"] else Vector3(0, 2.86, 7.36))


func _corpo_e_nome(lote: Node3D, id: String, larg: float, andares: int, onde: Vector3) -> void:
	var corpo := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var f := BoxShape3D.new()
	f.size = Vector3(larg, 3.2 * andares, 12.0)
	cs.shape = f
	cs.position = Vector3(0, 1.6 * andares, 1.0)
	corpo.add_child(cs)
	lote.add_child(corpo)
	var placa := Fachada.so_letreiro(Identidade.da_unidade(id), Imperio.nome(id), minf(larg - 1.2, 7.0))
	placa.position = onde + Vector3(0, 0.1, 0.12)
	lote.add_child(placa)
	for g in placa.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).visibility_range_end = 160.0
	_porta(lote, id, Vector3(0, 0, 7.1))


func _porta(lote: Node3D, id: String, onde: Vector3) -> void:
	var p := Ponto.new()
	p.name = "Porta"
	p.position = onde
	lote.add_child(p)
	p.caixa(Vector3(2.4, 2.4, 0.6), Vector3(0, 1.2, 0))
	p.texto = Dados.t("acao_entrar_unidade", {"nome": Imperio.nome(id)})
	p.ao_tocar = func(_j: Jogador): Viagem.ir(loja, id, true)


# --- Malhas (cada desenho uma vez só) -------------------------------------------------------------

static func _malha(chave: String, desenhar: Callable, vista: float) -> MeshInstance3D:
	if not _malhas.has(chave):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		desenhar.call(st)
		_malhas[chave] = st.commit()
	var mi := MeshInstance3D.new()
	mi.mesh = _malhas[chave]
	mi.material_override = _material()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = vista
	mi.visibility_range_end_margin = 6.0
	return mi


static func _material() -> StandardMaterial3D:
	if not _malhas.has("material"):
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.roughness = 0.85
		_malhas["material"] = m
	return _malhas["material"]


static func _bloco(st: SurfaceTool, tam: Vector3, onde: Vector3, cor: Color, giro := 0.0) -> void:
	var b := Basis(Vector3.BACK, giro)
	for eixo in 3:
		for s in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[eixo] = s
			var a := Vector3.ZERO
			a[(eixo + 1) % 3] = 1.0
			var c := n.cross(a)
			st.set_color(cor)
			st.set_normal(b * n)
			var q := []
			for k in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
				q.append(onde + b * ((n + a * k[0] + c * k[1]) * tam / 2.0))
			for i in [0, 2, 1, 0, 3, 2]:
				st.add_vertex(q[i])


static func _malha_placa(st: SurfaceTool, cor: Color) -> void:
	for x in [-1.05, 1.05]:
		_bloco(st, Vector3(0.1, 2.25, 0.1), Vector3(x, 1.12, 0), Color("#8A5A34"))
	_bloco(st, Vector3(2.4, 1.34, 0.08), Vector3(0, 1.5, 0), Color("#FFF6E8"))
	_bloco(st, Vector3(2.4, 0.48, 0.1), Vector3(0, 1.86, 0), cor)


static func _malha_estacas(st: SurfaceTool, lote: Vector2) -> void:
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			var p := Vector3(x * (lote.x / 2.0 - 0.3), 0, z * (lote.y / 2.0 - 0.5))
			_bloco(st, Vector3(0.09, 0.8, 0.09), p + Vector3(0, 0.4, 0), Color("#C98F5A"))
			_bloco(st, Vector3(0.11, 0.14, 0.11), p + Vector3(0, 0.76, 0), Color("#E4572E"))


static func _malha_canteiro(st: SurfaceTool) -> void:
	for k in 14:  # tapume de chapas, uma sim uma não mais clara
		var c := Color("#4E8FC7") if k % 2 == 0 else Color("#5E9FD6")
		for z in [-8.4, 8.4]:
			_bloco(st, Vector3(0.98, 2.0, 0.08), Vector3(-6.5 + k, 1.0, z), c)
	for k in 17:
		var c := Color("#4E8FC7") if k % 2 == 0 else Color("#5E9FD6")
		for x in [-7.0, 7.0]:
			_bloco(st, Vector3(0.08, 2.0, 0.98), Vector3(x, 1.0, -8.0 + k), c)
	for x in [-4.0, 0.0, 4.0]:  # pilares e vigas subindo
		for z in [-4.0, 1.0, 6.0]:
			_bloco(st, Vector3(0.35, 3.6, 0.35), Vector3(x, 1.8, z), Color("#B9B2A6"))
	_bloco(st, Vector3(9.0, 0.3, 11.0), Vector3(0, 3.2, 1.0), Color("#CFC4B4"))
	for z in [-3.0, 0.5, 4.0]:
		_bloco(st, Vector3(0.12, 1.6, 0.12), Vector3(-5.2, 0.8, z), Color("#F2B632"))
	_bloco(st, Vector3(1.2, 0.7, 0.9), Vector3(5.4, 0.35, 5.6), Color("#A8552F"))
	_bloco(st, Vector3(0.5, 7.5, 0.5), Vector3(5.4, 3.75, -5.0), Color("#F2B632"))  # grua
	_bloco(st, Vector3(9.0, 0.35, 0.35), Vector3(2.4, 7.4, -5.0), Color("#F2B632"))
	_bloco(st, Vector3(0.06, 2.6, 0.06), Vector3(-1.2, 6.0, -5.0), Color("#4A3428"))
	_bloco(st, Vector3(1.0, 0.5, 0.5), Vector3(-1.2, 4.6, -5.0), Color("#A8552F"))


static func _malha_predio(st: SurfaceTool, larg: float, andares: int, cor: Color, nobre := false) -> void:
	var rodape := cor.darkened(0.35)
	var vidro := Color("#8FC3D9")
	var moldura := Color("#FFF6E8")
	for a in andares:
		var y := a * 3.2
		_bloco(st, Vector3(larg, 3.2, 12.0), Vector3(0, y + 1.6, 1.0), cor if a % 2 == 0 else cor.lightened(0.18))
		_bloco(st, Vector3(larg + 0.3, 0.16, 12.3), Vector3(0, y + 3.14, 1.0), rodape)
		for s in [-1.0, 1.0]:
			if a > 0:
				_janela(st, Vector3(s * larg * 0.27, y + 1.65, 7.0), Vector2(larg * 0.24, 1.5), moldura, vidro)
			else:
				_janela(st, Vector3(s * larg * 0.32, 1.35, 7.0), Vector2(larg * 0.26, 1.5), moldura, vidro)
				_bloco(st, Vector3(larg * 0.28, 0.28, 0.36), Vector3(s * larg * 0.32, 0.42, 7.2), Color("#8A5A34"))
				for k in 5:
					_bloco(st, Vector3(0.24, 0.24, 0.24), Vector3(s * larg * 0.32 + (k - 2) * larg * 0.055, 0.66, 7.2), Color("#5FA05A") if k % 2 == 0 else Color("#E57A8A"))
			for z in [-3.0, 1.0, 5.0]:
				_bloco(st, Vector3(0.1, 1.4, 1.5), Vector3(s * (larg / 2.0 + 0.02), y + 1.65, z), moldura)
				_bloco(st, Vector3(0.12, 1.2, 1.3), Vector3(s * (larg / 2.0 + 0.03), y + 1.65, z), vidro)
	_bloco(st, Vector3(larg + 0.1, 0.4, 12.1), Vector3(0, 0.2, 1.0), rodape)
	_bloco(st, Vector3(2.1, 2.3, 0.12), Vector3(0, 1.15, 7.02), moldura)
	_bloco(st, Vector3(1.8, 2.1, 0.14), Vector3(0, 1.05, 7.04), Color("#8A4B2E"))
	_bloco(st, Vector3(1.3, 1.0, 0.16), Vector3(0, 1.45, 7.05), vidro)
	_bloco(st, Vector3(minf(larg - 1.0, 7.6), 0.72, 0.2), LETREIRO_NOBRE - Vector3(0, 0, 0.16) if nobre else Vector3(0, 2.86, 7.2), Color("#C7402D"))
	var n := int(larg / 0.5)
	for k in n:  # toldo listrado, caído pra frente
		_bloco(st, Vector3(larg / n, 0.1, 1.1), Vector3((k + 0.5) * larg / n - larg / 2.0, 2.38, 7.5), Color("#E4572E") if k % 2 == 0 else Color("#FFF6E8"))
	var topo := andares * 3.2
	_bloco(st, Vector3(larg, 0.5, 0.2), Vector3(0, topo + 0.25, 6.9), cor.darkened(0.12))
	for s in [-1.0, 1.0]:
		_bloco(st, Vector3(0.2, 0.5, 12.0), Vector3(s * (larg / 2.0 - 0.1), topo + 0.25, 1.0), cor.darkened(0.12))
	if nobre:  # palacete: colunas claras de alto a baixo, friso dourado e uma torre com cúpula no meio
		var ouro := Color("#F2C04A")
		for x in [-0.49, -0.17, 0.17, 0.49]:
			_bloco(st, Vector3(0.46, topo - 3.2, 0.4), Vector3(x * larg, 3.2 + (topo - 3.2) / 2.0, 7.12), moldura)
			_bloco(st, Vector3(0.66, 0.26, 0.56), Vector3(x * larg, topo - 0.12, 7.14), ouro)
		_bloco(st, Vector3(4.4, 0.3, 2.6), Vector3(0, 0.15, 8.2), Color("#CFC4B4"))  # portal: degraus, colunas e frontão
		for x in [-1.7, 1.7]:
			_bloco(st, Vector3(0.42, 2.9, 0.42), Vector3(x, 1.7, 8.9), moldura)
			_bloco(st, Vector3(0.6, 0.24, 0.6), Vector3(x, 3.05, 8.9), ouro)
		_bloco(st, Vector3(4.6, 0.4, 2.5), Vector3(0, 3.35, 8.2), moldura)
		_bloco(st, Vector3(4.8, 0.16, 2.7), Vector3(0, 3.6, 8.2), ouro)
		_bloco(st, Vector3(larg + 0.5, 0.2, 12.5), Vector3(0, topo + 0.1, 1.0), ouro)
		_bloco(st, Vector3(4.6, 2.4, 3.8), Vector3(0, topo + 1.4, 4.6), cor.lightened(0.18))
		_janela(st, Vector3(0, topo + 1.4, 6.5), Vector2(2.2, 1.4), moldura, vidro)
		for k in 5:
			var w := 5.0 - k * 0.95
			_bloco(st, Vector3(w, 0.42, w * 0.84), Vector3(0, topo + 2.8 + k * 0.4, 4.6), ouro if k % 2 == 0 else rodape)
		_bloco(st, Vector3(0.12, 1.4, 0.12), Vector3(0, topo + 5.2, 4.6), ouro)
		_bloco(st, Vector3(1.1, 0.6, 0.05), Vector3(0.57, topo + 5.6, 4.6), Color("#C7402D"))
	_bloco(st, Vector3(1.6, 0.9, 1.2), Vector3(-larg * 0.25, topo + 0.45, -2.5), Color("#B9C0C4"))
	_bloco(st, Vector3(0.6, 1.3, 0.6), Vector3(larg * 0.28, topo + 0.65, -3.4), Color("#A8552F"))


static func _janela(st: SurfaceTool, onde: Vector3, tam: Vector2, moldura: Color, vidro: Color) -> void:
	_bloco(st, Vector3(tam.x + 0.18, tam.y + 0.18, 0.1), onde + Vector3(0, 0, 0.02), moldura)
	_bloco(st, Vector3(tam.x, tam.y, 0.12), onde + Vector3(0, 0, 0.04), vidro)
	_bloco(st, Vector3(0.07, tam.y, 0.14), onde + Vector3(0, 0, 0.05), moldura)


static func _letra(pai: Node3D, texto: String, alto: float, onde: Vector3, cor: Color) -> Label3D:
	var l := Label3D.new()
	l.text = texto
	l.font = Tema.fonte(true)
	l.font_size = 64
	l.outline_size = 0
	l.pixel_size = alto / 64.0
	l.modulate = cor
	l.position = onde
	l.double_sided = false
	l.visibility_range_end = VISTA_PLACA * 0.7
	pai.add_child(l)
	return l


## Um lugar que o botão de ação reconhece.
class Ponto:
	extends StaticBody3D
	var texto := ""
	var ao_tocar: Callable

	func _init() -> void:
		collision_layer = 2
		collision_mask = 0

	func caixa(tam: Vector3, onde: Vector3) -> void:
		var cs := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = tam
		cs.shape = b
		cs.position = onde
		add_child(cs)

	func acao(_j: Jogador) -> String:
		return texto

	func interagir(j: Jogador) -> void:
		ao_tocar.call(j)
