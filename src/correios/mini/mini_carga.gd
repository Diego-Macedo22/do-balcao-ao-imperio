class_name MiniCarga
extends MiniCorreio
## Arrumar a carga: a van aberta de lado, em cima da prancheta. Os pacotes caem e empilham como num jogo de encaixe, e valem duas regras:
## nada em cima do que é frágil, e a primeira parada fica perto da porta, sem nada na frente nem por cima. O que está errado acende na
## hora: é quebra-cabeça, não é memória. Carga em ordem gasta menos combustível e a van volta antes.

const COLUNAS := 8
const LINHAS := 4
const CASA := 0.084
const TAM := {"p": Vector2i(1, 1), "m": Vector2i(2, 1), "g": Vector2i(2, 2)}
const NA_FILA := 0.62  # escala de quem ainda não subiu
const AREA_MAX := 21
const PESADO := 40.0  # kg: daqui pra cima, só no piso


class Bloco extends RefCounted:
	var p: Dictionary
	var no: Node3D
	var t := Vector2i.ONE
	var pos := Vector2i(-1, -1)  # coluna e linha (0 = piso); -1 = na fila
	var parada := 1
	var fragil := false
	var casa := Vector3.ZERO
	var aviso: Node3D


var blocos: Array[Bloco] = []
var solucao: Array = []  # [bloco, coluna], na ordem de pôr: sempre existe uma arrumação sem nada errado
var _contas := 0
var _pegou: Bloco
var _sombra: MeshInstance3D


func centro() -> Vector3:
	return Vector3(0, 2.6, 0.0)


func plano() -> float:
	return centro().y + 0.02


func vista() -> Array:
	return [centro() + Vector3(0, 0.98, 0.30), centro() + Vector3(0, 0, 0.03), 46.0]


func limites() -> Rect2:
	return Rect2(-0.5, -0.3, 1.0, 0.68)


func largura() -> float:
	return 1.12


## O canto de baixo, do lado da porta (esquerda), da casa (c, l).
func _canto(c: int, l: int) -> Vector3:
	return centro() + Vector3((c - COLUNAS / 2.0) * CASA, 0.012, 0.115 - l * CASA)


func _lugar(b: Bloco) -> Vector3:
	return _canto(b.pos.x, b.pos.y) + Vector3(b.t.x * CASA / 2.0, 0, -b.t.y * CASA / 2.0)


func tapete() -> void:
	var c := centro()
	add_child(Forma.caixa(Vector3(1.24, 0.02, 0.92), Color("#9A6B42"), c + Vector3(0, -0.014, 0.05), 0.2))
	add_child(marca(MiniEtiqueta._quadro(Vector3(1.18, 0.002, 0.86)), Color("#FBF4E2"), 0))
	(get_child(-1) as Node3D).position = c + Vector3(0, -0.002, 0.05)


func comecar() -> void:
	arrasta = true
	var c := centro()
	var w := COLUNAS * CASA
	var h := LINHAS * CASA
	var meio := _canto(0, 0) + Vector3(w / 2.0, -0.010, -h / 2.0)
	_desenho(Vector3(w + 0.03, 0.002, h + 0.03), meio, Color("#159A8C"), 1)  # o baú
	_desenho(Vector3(w, 0.002, h), meio, Color("#DDE8E4"), 2)
	for i in COLUNAS * LINHAS:
		if (i + i / COLUNAS) % 2 == 0:
			_desenho(Vector3(CASA, 0.002, CASA), _canto(i % COLUNAS, i / COLUNAS) + Vector3(CASA / 2.0, -0.009, -CASA / 2.0), Color("#CFDDD8"), 3)
	_desenho(Vector3(0.12, 0.002, 0.2), meio + Vector3(w / 2.0 + 0.075, 0, h / 2.0 - 0.1), Color("#159A8C"), 1)  # a cabine
	_desenho(Vector3(0.07, 0.002, 0.07), meio + Vector3(w / 2.0 + 0.07, 0.001, h / 2.0 - 0.145), Color("#BFE3F2"), 2)
	for x in [-w * 0.32, w * 0.40]:
		var r := marca(CylinderMesh.new(), Color("#3A3D45"), 4)
		(r.mesh as CylinderMesh).top_radius = 0.042
		(r.mesh as CylinderMesh).bottom_radius = 0.042
		(r.mesh as CylinderMesh).height = 0.002
		r.position = meio + Vector3(x, 0.002, h / 2.0 + 0.03)
		add_child(r)
	_texto(Dados.t("cor_carga_porta"), meio + Vector3(-w / 2.0 - 0.07, 0.004, 0), 34, Color("#0B5F57"))
	_desenho(Vector3(0.012, 0.003, h + 0.05), meio + Vector3(-w / 2.0 - 0.012, 0.001, 0), Color("#F2B33D"), 4)
	_sombra = marca(MiniEtiqueta._quadro(Vector3.ONE), Color(0.2, 0.55, 0.45, 0.4), 4)
	_sombra.visible = false
	add_child(_sombra)
	_escolher_blocos()
	var total := -0.022
	for b in blocos:
		total += b.t.x * CASA * NA_FILA + 0.022
	var de := -total / 2.0
	var aperta := minf(1.06 / total, 1.0)
	for b in blocos:
		var larga := b.t.x * CASA * NA_FILA
		b.casa = centro() + Vector3((de + larga / 2.0) * aperta, 0.012, 0.30)
		de += larga + 0.022
		_montar_bloco(b)


func _desenho(t: Vector3, p: Vector3, cor: Color, prioridade: int) -> void:
	var m := marca(MiniEtiqueta._quadro(t), cor, prioridade)
	m.position = p
	add_child(m)


func _texto(t: String, p: Vector3, tam: int, cor: Color, pai: Node3D = self) -> Label3D:
	var l := letreiro(t, tam)
	l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	l.rotation.x = -PI / 2.0
	l.modulate = cor
	l.outline_modulate = Color("#FFFDF4")
	l.outline_size = 8
	l.position = p
	pai.add_child(l)
	return l


## Quem entra no quebra-cabeça: com a prática vêm mais. O resto da van já está amarrado no canto.
func _escolher_blocos() -> void:
	var lista := Correio.em("van")
	lista.sort_custom(func(a, b): return Volume.eh(a) if Volume.eh(a) != Volume.eh(b) else int(a["fragil"]) > int(b["fragil"]) if a["fragil"] != b["fragil"] else str(a["lugar"]) < str(b["lugar"]))
	var quantos := 5 + mini(int(Correio.estado().get("cargas", 0)) / 2, 4)
	var rotas := Correio.rotas_da_van()
	var area := 0
	for p: Dictionary in lista:
		var t: Vector2i = tamanho_de(p)
		if not Volume.eh(p) and (blocos.size() >= quantos or area + t.x * t.y > AREA_MAX):
			continue
		area += t.x * t.y
		var b := Bloco.new()
		b.p = p
		b.t = t
		b.parada = rotas.find(p["lugar"]) + 1
		b.fragil = p["fragil"] and not p.get("engradado", false)  # o engradado aguenta peso em cima
		blocos.append(b)
	_paradas_do_bairro()
	if _resolver():
		return
	if blocos.any(func(b): return Volume.eh(b.p)):  # sem jeito de sair tudo na ordem: vale só caber
		for b in blocos:
			b.parada = 1
		if _resolver():
			return
	while blocos.size() > 2:  # frágil demais pra tão pouco chão: um deles vai no colo do motorista
		var leves := blocos.filter(func(b): return not Volume.eh(b.p))
		if leves.is_empty():
			break
		blocos.erase(leves.filter(func(b): return b.fragil)[-1] if leves.any(func(b): return b.fragil) else leves[-1])
		if _resolver():
			return


## As encomendas grandes vão cada uma pra uma casa: a mais perto sai primeiro.
func _paradas_do_bairro() -> void:
	var casas := blocos.filter(func(b): return Volume.eh(b.p))
	if casas.size() < 2:
		return
	casas.sort_custom(func(a, b): return float(a.p.get("longe", 0.0)) < float(b.p.get("longe", 0.0)))
	for b in blocos:
		b.parada = casas.find(b) + 1 if b in casas else (1 if str(b.p["lugar"]) == "bairro" else b.parada + casas.size())


## Estas encomendas cabem juntas no carro de agora, sem peso em cima do que quebra?
static func cabem(lista: Array) -> bool:
	var m := MiniCarga.new()
	for p: Dictionary in lista:
		var b := Bloco.new()
		b.p = p
		b.t = tamanho_de(p)
		b.fragil = p["fragil"] and not p.get("engradado", false)
		m.blocos.append(b)
	var deu := m._resolver()
	m.free()
	return deu


## Acha uma arrumação perfeita: do fundo pra porta, a última parada primeiro, o frágil por cima.
func _resolver() -> bool:
	_contas = 0
	var ordem := blocos.duplicate()
	ordem.sort_custom(func(a: Bloco, b: Bloco):
		if a.parada != b.parada:
			return a.parada > b.parada
		if (float(a.p["peso"]) >= PESADO) != (float(b.p["peso"]) >= PESADO):
			return float(a.p["peso"]) >= PESADO
		return a.t.x * a.t.y > b.t.x * b.t.y if a.fragil == b.fragil else b.fragil)
	solucao = []
	var alturas := PackedInt32Array()
	alturas.resize(COLUNAS)
	var deu := _tentar(ordem, 0, alturas)
	for b in blocos:
		b.pos = Vector2i(-1, -1)
	return deu


func _tentar(ordem: Array, i: int, alturas: PackedInt32Array) -> bool:
	if i >= ordem.size():
		return true
	_contas += 1
	if _contas > 160:
		return false
	var b: Bloco = ordem[i]
	for c in range(COLUNAS - b.t.x, -1, -1):
		var l := 0
		for x in b.t.x:
			l = maxi(l, alturas[c + x])
		if l + b.t.y > LINHAS:
			continue
		b.pos = Vector2i(c, l)
		var ruim := no_alto(b)
		for k in i:  # só o que chegou agora pode criar problema
			var o: Bloco = ordem[k]
			if (o.fragil and _em_cima(b, o)) or _prende(o, b) or _prende(b, o):
				ruim = true
				break
		if ruim:
			continue
		var novas := alturas.duplicate()
		for x in b.t.x:
			novas[c + x] = l + b.t.y
		solucao.append([b, c])
		if _tentar(ordem, i + 1, novas):
			return true
		solucao.pop_back()
	b.pos = Vector2i(-1, -1)
	return false


static func tamanho_de(p: Dictionary) -> Vector2i:
	if Volume.eh(p):
		return Volume.casas(p)
	if Correio.gigante(p):
		return Vector2i(4, 1)
	return TAM[p["caixa"] if str(p.get("caixa", "")) != "" else p["tam"]]


func _montar_bloco(b: Bloco) -> void:
	b.no = Node3D.new()
	add_child(b.no)
	var t := Vector3(b.t.x * CASA - 0.006, 0.02, b.t.y * CASA - 0.006)
	b.no.add_child(marca(MiniEtiqueta._quadro(t), Color("#8A6238"), 5))
	var m := marca(MiniEtiqueta._quadro(t - Vector3(0.006, -0.001, 0.006)), Correio.PAPELAO, 6)
	b.no.add_child(m)
	var cor := Correio.cor_destino(str(b.p["lugar"]))
	var lado := 0.038 if b.fragil and b.t.x == 1 else 0.05  # no pequeno, o número divide o espaço com a taça
	var selo := marca(MiniEtiqueta._quadro(Vector3(lado, 0.022, lado)), cor, 7)
	selo.position = Vector3(-t.x / 2.0 + lado / 2.0 + 0.007, 0.001, -t.z / 2.0 + lado / 2.0 + 0.007)
	b.no.add_child(selo)
	_texto(str(b.parada), selo.position + Vector3(0, 0.013, 0), roundi(lado * 920.0), Color.WHITE, b.no).outline_modulate = cor.darkened(0.5)
	if Volume.eh(b.p):
		m.mesh.material.albedo_color = Volume.MADEIRA if b.p.get("engradado", false) else Color("#E8C9A0")
		_texto(Correio.conteudo(b.p), Vector3(0, 0.014, 0.0), 24, Color("#5A3A22"), b.no)
		_texto("%.0f kg" % float(b.p["peso"]), Vector3(0, 0.014, 0.034), 20, Color("#8A5227"), b.no)
	if b.fragil:  # a taça de sempre
		var v := Sprite3D.new()
		v.texture = Visuais.icone("cor_fragil")
		v.pixel_size = 0.042 / maxf(v.texture.get_width(), 1.0) if v.texture != null else 0.001
		v.rotation.x = -PI / 2.0
		v.no_depth_test = true
		v.render_priority = 8
		v.position = Vector3(t.x / 2.0 - 0.024, 0.014, t.z / 2.0 - 0.026)
		b.no.add_child(v)
	b.aviso = marca(MiniEtiqueta._quadro(Vector3(t.x + 0.012, 0.018, t.z + 0.012)), Color("#E2574C"), 4)
	b.aviso.visible = false
	b.no.add_child(b.aviso)
	b.no.position = b.casa
	b.no.scale = Vector3.ONE * NA_FILA


# --- Pôr e tirar ----------------------------------------------------------------------------------

func _ocupado(c: int, l: int, fora: Bloco = null) -> Bloco:
	for b in blocos:
		if b != fora and b.pos.x >= 0 and Rect2i(b.pos, b.t).has_point(Vector2i(c, l)):
			return b
	return null


## A altura em que o bloco para caindo na coluna `c`; -1 = não cabe.
func linha_de(b: Bloco, c: int) -> int:
	if c < 0 or c + b.t.x > COLUNAS:
		return -1
	var topo := 0
	for x in range(c, c + b.t.x):
		for l in LINHAS:
			if _ocupado(x, l, b) != null:
				topo = maxi(topo, l + 1)
	return topo if topo + b.t.y <= LINHAS else -1


func _coluna_da_ponta(b: Bloco) -> int:
	var x := (ponta.x - centro().x) / CASA + COLUNAS / 2.0 - b.t.x / 2.0
	return clampi(roundi(x), 0, COLUNAS - b.t.x) if x > -1.2 and x < COLUNAS - b.t.x + 1.2 and ponta.z < centro().z + 0.2 else -1


func apertar() -> void:
	for b in blocos:
		var meio: Vector3 = b.no.position
		var k := 1.0 if b.pos.x >= 0 else NA_FILA
		if absf(ponta.x - meio.x) > maxf(b.t.x * CASA * k / 2.0, 0.045) or absf(ponta.z - meio.z) > maxf(b.t.y * CASA * k / 2.0, 0.045):
			continue
		if b.pos.x >= 0 and blocos.any(func(o): return o != b and _em_cima(o, b)):
			errou(meio, "cor_carga_tem_em_cima")
			erros -= 1  # só avisa
			return
		_pegou = b
		b.pos = Vector2i(-1, -1)
		b.no.scale = Vector3.ONE
		_conferir()
		Visuais.tocar("pegar", -8.0)
		return


func soltar() -> void:
	if _pegou == null:
		return
	var b := _pegou
	_pegou = null
	_sombra.visible = false
	var c := _coluna_da_ponta(b)
	var l := linha_de(b, c) if c >= 0 else -1
	if l < 0:
		var tw := b.no.create_tween().set_parallel(true)
		tw.tween_property(b.no, "position", b.casa, 0.16)
		tw.tween_property(b.no, "scale", Vector3.ONE * NA_FILA, 0.16)
		return
	b.pos = Vector2i(c, l)
	b.no.create_tween().tween_property(b.no, "position", _lugar(b), 0.12).set_ease(Tween.EASE_IN)
	Visuais.tocar("caixa_batendo", -8.0, maxf(1.3 - 0.15 * b.t.x * b.t.y, 0.6))
	_conferir()


func _em_cima(o: Bloco, b: Bloco) -> bool:
	return o.pos.x >= 0 and b.pos.x >= 0 and o.pos.y == b.pos.y + b.t.y and o.pos.x < b.pos.x + b.t.x and b.pos.x < o.pos.x + o.t.x


## Frágil com peso em cima.
func esmagado(b: Bloco) -> bool:
	return b.fragil and b.pos.x >= 0 and blocos.any(func(o): return o != b and _em_cima(o, b))


## Peso grande longe do piso: numa curva ele desce sozinho.
func no_alto(b: Bloco) -> bool:
	return b.pos.y > 0 and float(b.p["peso"]) >= PESADO


## Parada que vem antes, presa atrás ou embaixo de uma que vem depois.
func preso(b: Bloco) -> bool:
	return b.pos.x >= 0 and blocos.any(func(o): return o != b and _prende(o, b))


## `o` fica pra depois e está em cima de `b`, ou entre ele e a porta.
func _prende(o: Bloco, b: Bloco) -> bool:
	return o.parada > b.parada and o.pos.x >= 0 and (_em_cima(o, b) or (o.pos.x + o.t.x <= b.pos.x and o.pos.y < b.pos.y + b.t.y and b.pos.y < o.pos.y + o.t.y))


func problemas() -> int:
	return blocos.filter(func(b): return esmagado(b) or preso(b) or no_alto(b)).size()


func _conferir() -> void:
	for b in blocos:
		b.aviso.visible = esmagado(b) or preso(b) or no_alto(b)


func _todos() -> bool:
	return blocos.all(func(b): return b.pos.x >= 0)


func progresso() -> float:
	return float(blocos.filter(func(b): return b.pos.x >= 0).size()) / maxf(blocos.size(), 1.0)


func dica() -> String:
	return Dados.t("mini_cor_carga_dica" if problemas() == 0 else ("cor_carga_esmaga" if blocos.any(esmagado) else ("cor_carga_peso" if blocos.any(no_alto) else "cor_carga_preso")))


func texto_confirmar() -> String:
	return Dados.t("cor_carga_fechar") if _todos() and not terminou else ""


func confirmar() -> void:
	if terminou or not _todos():
		return
	var n := problemas()
	for b in blocos:  # é assim que a carga aparece dentro do baú
		b.p["casa"] = [b.pos.x, b.pos.y]
	var nota := "perfeito" if n == 0 else ("bom" if n <= 2 else "torto")
	fez["carga"] = nota
	fez["esmagados"] = blocos.filter(esmagado).map(func(b): return int(b.p["id"]))
	recado(Dados.t("cor_carga_" + nota), centro() + Vector3(0, 0.1, -0.05), cor_nota(nota), 52, 1.2)
	Visuais.tocar("caixa_batendo", -2.0, 0.7)
	fim(nota, 1.1)


func andar(delta: float) -> void:
	if _pegou == null:
		return
	seguir(_pegou.no, delta, 0.06)
	var c := _coluna_da_ponta(_pegou)
	var l := linha_de(_pegou, c) if c >= 0 else -1
	_sombra.visible = l >= 0
	if l >= 0:
		_sombra.scale = Vector3(_pegou.t.x * CASA - 0.004, 0.002, _pegou.t.y * CASA - 0.004)
		_sombra.position = _canto(c, l) + Vector3(_pegou.t.x * CASA / 2.0, -0.004, -_pegou.t.y * CASA / 2.0)


func demo() -> Array:
	if solucao.is_empty() or progresso() > 0.0:
		return []
	return demo_arrastar(solucao[0][0].casa, _alvo_de(solucao[0]), 0.9)


func _alvo_de(par: Array) -> Vector3:
	return _canto(par[1], 1) + Vector3(par[0].t.x * CASA / 2.0, 0, 0)


## Pro robô dos testes: o próximo da arrumação perfeita.
func gesto() -> Array:
	for par: Array in solucao:
		if par[0].pos.x < 0:
			return [par[0].casa, _alvo_de(par)]
	return []
