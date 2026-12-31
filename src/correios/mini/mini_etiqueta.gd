class_name MiniEtiqueta
extends MiniCorreio
## Conferir a etiqueta: de um lado a ficha que o freguês escreveu, do outro o que foi impresso. Achou diferença, toca na linha errada e
## cola por cima o adesivo certo. Está tudo igual? "Tudo certo". Quem deixa passar só descobre quando o pacote volta.

const CAMPOS := ["nome", "rua", "cidade", "cep"]
const PAPEL := Vector3(0.40, 0.003, 0.31)
const LINHA := 0.062

var _linhas: Array = []  # [posição na etiqueta, Label3D]
var _opcoes: Array = []  # [nó, texto, casa]
var _aberta := -1  # a linha que está sendo corrigida
var _pegou := -1
var _marca: MeshInstance3D


func comecar() -> void:
	arrasta = true
	_folha(-0.225, Color("#FFF1B8"), Dados.t("cor_etq_ficha"), Correio.ficha(pacote), "#2F4F8A")
	_linhas = _folha(0.225, Color("#FFFDF4"), Dados.t("cor_etq_etiqueta"), Correio.etiqueta(pacote), "#2B2B2B")
	_marca = marca(_quadro(Vector3(0.38, 0.001, LINHA - 0.008)), Color(1.0, 0.8, 0.25, 0.55), 2)
	_marca.visible = false
	add_child(_marca)


static func _quadro(t: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = t
	return b


## Uma folha com título e quatro linhas. Devolve as linhas.
func _folha(x: float, cor: Color, nome_: String, dados: Dictionary, tinta: String) -> Array:
	var c := centro() + Vector3(x, 0.002, -0.06)
	var papel := marca(_quadro(PAPEL), cor, 0)
	papel.position = c
	add_child(papel)
	var faixa := marca(_quadro(Vector3(PAPEL.x, 0.0035, 0.045)), cor.darkened(0.18), 1)
	faixa.position = c + Vector3(0, 0.001, -PAPEL.z / 2.0 + 0.022)
	add_child(faixa)
	_escrever(nome_, faixa.position + Vector3(0, 0.003, 0), 34, Color("#6B4A34"), cor, 0.38)
	var r := []
	for i in CAMPOS.size():
		var p := c + Vector3(0, 0.004, -0.075 + i * LINHA)
		r.append([p, _escrever(texto_do(dados, CAMPOS[i]), p, 42, Color(tinta), cor, 0.38)])
	return r


func _escrever(t: String, pos: Vector3, tam: int, tinta: Color, fundo: Color, larga: float) -> Label3D:
	var l := letreiro(t, tam)
	l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	l.rotation.x = -PI / 2.0
	l.modulate = tinta
	l.outline_modulate = fundo
	l.outline_size = 4
	while l.font_size > 22 and Tema.fonte().get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, l.font_size).x * l.pixel_size > larga:
		l.font_size -= 2
	l.position = pos
	add_child(l)
	return l


static func texto_do(f: Dictionary, campo: String) -> String:
	match campo:
		"rua": return "%s, %d" % [Dados.t("cor_rua_%d" % int(f["rua"])), int(f["num"])]
		"cidade": return Correio.nome_destino(str(f["cidade"]))
		"cep": return Dados.t("cor_triagem_cep", {"n": f["cep"]})
	return str(f[campo])


## Em qual linha está o erro; -1 = nenhuma.
func linha_errada() -> int:
	var e := str(pacote.get("erro", ""))
	return CAMPOS.find("rua" if e == "num" else e) if e != "" else -1


func texto_confirmar() -> String:
	return Dados.t("cor_etq_tudo_certo") if _aberta < 0 and not terminou else ""


func confirmar() -> void:
	if _aberta >= 0 or terminou:
		return
	fez["etiqueta"] = linha_errada() < 0
	recado(Dados.t("cor_etq_conferida"), centro() + Vector3(0, 0.12, 0), cor_nota("bom" if linha_errada() >= 0 else "perfeito"), 46)
	Visuais.tocar("carimbo", -6.0)
	fim("bom" if linha_errada() >= 0 else nota_por(10.0), 0.8)


func _linha_em(q: Vector3) -> int:
	for i in _linhas.size():
		var p: Vector3 = _linhas[i][0]
		if absf(q.x - p.x) < 0.2 and absf(q.z - p.z) < LINHA * 0.5:
			return i
	return -1


func apertar() -> void:
	if _aberta < 0:
		var i := _linha_em(ponta)
		if i < 0:
			return
		if i != linha_errada():
			errou(_linhas[i][0], "cor_etq_igual")
			return
		_abrir(i)
		return
	for k in _opcoes.size():
		if absf(ponta.x - _opcoes[k][2].x) < 0.14 and absf(ponta.z - _opcoes[k][2].z) < 0.045:
			_pegou = k
			Visuais.tocar("pegar", -10.0, 1.3)


## Achou a linha: três adesivos embaixo, um deles o certo.
func _abrir(i: int) -> void:
	_aberta = i
	_marca.visible = true
	_marca.position = _linhas[i][0] - Vector3(0, 0.001, 0)
	Visuais.tocar("encaixe_bom", -8.0)
	var campo: String = pacote["erro"]
	var certo := Correio.ficha(pacote)
	var textos := [texto_do(certo, CAMPOS[i])]
	for jeito in [1, 2, 3, 4]:
		var f := certo.duplicate()
		f[campo] = Correio.trocado(pacote, campo, jeito)
		var t := texto_do(f, CAMPOS[i])
		if not textos.has(t) and textos.size() < 3:
			textos.append(t)
	for k in range(textos.size() - 1, 0, -1):
		var j := _rng.randi() % (k + 1)
		var x = textos[k]
		textos[k] = textos[j]
		textos[j] = x
	for k in textos.size():
		var casa := centro() + Vector3((k - (textos.size() - 1) / 2.0) * 0.295, 0.004, 0.2)
		var no := Node3D.new()
		no.position = casa
		add_child(no)
		var a := marca(_quadro(Vector3(0.28, 0.003, 0.07)), Color("#FFFFFF"), 4)
		no.add_child(a)
		var l := _escrever(textos[k], Vector3.ZERO, 38, Color("#2B2B2B"), Color.WHITE, 0.26)
		remove_child(l)
		l.position = Vector3(0, 0.004, 0)
		no.add_child(l)
		Efeitos.pulinho(no, 0.02)
		_opcoes.append([no, textos[k], casa])


func soltar() -> void:
	if _pegou < 0:
		return
	var o: Array = _opcoes[_pegou]
	_pegou = -1
	var linha: Vector3 = _linhas[_aberta][0]
	var parado := ponta.distance_to(o[2]) < 0.05  # um toque no adesivo também cola
	if not parado and (absf(ponta.x - linha.x) > 0.24 or absf(ponta.z - linha.z) > 0.09):
		(o[0] as Node3D).create_tween().tween_property(o[0], "position", o[2], 0.12)
		return
	if o[1] != texto_do(Correio.ficha(pacote), CAMPOS[_aberta]):
		errou(linha, "cor_etq_nao_e_esse")
		(o[0] as Node3D).create_tween().tween_property(o[0], "position", o[2], 0.18)
		return
	fez["etiqueta"] = true
	var tw := (o[0] as Node3D).create_tween()
	tw.tween_property(o[0], "position", linha + Vector3(0, 0.004, 0), 0.08)
	tw.tween_callback(func(): Visuais.tocar("carimbo", -5.0))
	_linhas[_aberta][1].visible = false
	recado(Dados.t("cor_etq_corrigida"), linha + Vector3(0, 0.1, 0), cor_nota("perfeito"), 46)
	fim(nota_por(14.0), 1.0)


func dica() -> String:
	return Dados.t("mini_cor_etiqueta_dica2") if _aberta >= 0 else super()


func andar(delta: float) -> void:
	if _pegou >= 0:
		seguir(_opcoes[_pegou][0], delta, 0.02)


## A mão só entrega onde está o erro na primeira etiqueta da vida.
func demo() -> Array:
	if linha_errada() < 0 or int(Correio.estado().get("conferidos", 0)) > 0:
		return []
	return demo_toque(_linhas[linha_errada()][0])


func gesto() -> Array:
	if _aberta < 0:
		return [_linhas[linha_errada()][0], _linhas[linha_errada()][0]] if linha_errada() >= 0 else []
	for o: Array in _opcoes:
		if o[1] == texto_do(Correio.ficha(pacote), CAMPOS[_aberta]):
			return [o[2], _linhas[_aberta][0]]
	return []
