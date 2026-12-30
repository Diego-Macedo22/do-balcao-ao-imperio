class_name BalaoCozinha
extends Control
## Balão de quadrinho em cima do equipamento em uso (chapa, fritadeira, fogão, forno, estação do chef) quando o
## jogador chega perto: cada comida vista de cima, na cor do ponto, com o anel do tempo e o que fazer.
## Só lê o estado dos equipamentos; fila, ordem e retirada continuam sendo deles.

const PERTO := 2.4  # m, do jogador ao equipamento
const LONGE := 2.9  # some um pouco mais longe do que aparece: não fica piscando na beirada
const CELULA := Vector2(74, 88)
const MAX_BALOES := 2
const ESTADOS := {
	"cru": Color("#9FB4C7"), "preparando": Color("#F39C3D"), "virar": Color("#FFC93C"), "pronto": Color("#4CBF6B"),
	"quase": Color("#F2603B"), "queimado": Color("#4A3B36")}
const CREME := Color("#FFFDF6")
const TINTA := Color("#4A3428")

var loja: Loja
var _baloes := {}  # equipamento -> {alfa, unidades}
var _equipamentos: Array = []
var _conferir := 0.0


func _ready() -> void:
	name = "BalaoCozinha"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


# --- Leitura dos equipamentos ---------------------------------------------------------------------

## O que está no fogo: [{ing, cor, cor2, frac (0..1 do anel), estado}]. Vazio = nada em uso.
static func ler(e: Node) -> Array:
	var r: Array = []
	if e is Chapa:
		var ch := e as Chapa
		var lista := ch.carnes.duplicate()
		lista.sort_custom(func(a, b): return int(a["lugar"]) < int(b["lugar"]))
		for c in lista:
			var ing := str(c.get("ing", "carne"))
			var lado := ch.tempo_de(c)
			var m := ch.margem_de(c)
			var p := ch.ponto(c)
			var s := float(c["lados"][c["baixo"]])
			var u := {"ing": ing, "cor": Proteina.cor_do_lado(ing, float(c["lados"][1 - int(c["baixo"])]), lado, m),
				"frac": clampf(s / lado, 0.0, 1.0), "estado": "preparando"}
			if p == "queimado":
				u.merge({"estado": "queimado", "cor": Proteina.cor_queimada(ing), "frac": 1.0}, true)
			elif p == "ponto" or ch.precisa_virar(c):
				u["frac"] = clampf(ch.tempo_ate_queimar(c) / m, 0.0, 1.0)
				u["estado"] = "quase" if u["frac"] < 0.4 else ("pronto" if p == "ponto" else "virar")
				u["virar"] = p != "ponto"
			elif float(c["lados"][0]) + float(c["lados"][1]) < lado * 0.25:
				u["estado"] = "cru"
			r.append(u)
	elif e is Fritadeira:
		var f := e as Fritadeira
		for i in f.cestos.size():
			var c := f.cestos[i]
			if not c["fritando"]:
				continue
			var item := str(c["item"])
			var t := f.tempo_fritar(item)
			var m := f.margem(item)
			var s := float(c["segundos"])
			r.append(_simples(item, s, t, m, cor_frito(item, s, t, m)))
	elif e is FornoPizza:
		var f := e as FornoPizza
		for p in f.pizzas:
			var u := _simples("pizza", float(p["t"]), f.tempo(), f.margem(), Color("#E9BE6A").lerp(Color("#C98A3C"), clampf(float(p["t"]) / f.tempo(), 0.0, 1.0)))
			u["coberturas"] = (p["pizza"] as Dictionary).get("coberturas", [])
			r.append(u)
	elif e.has_method("unidades_balao"):  # equipamento novo diz o que tem
		r = e.unidades_balao()
	return r


static func _simples(ing: String, s: float, t: float, m: float, cor: Color) -> Dictionary:
	var u := {"ing": ing, "cor": cor, "frac": clampf(s / maxf(t, 0.01), 0.0, 1.0), "estado": "preparando"}
	if s > t + m:
		u.merge({"estado": "queimado", "cor": Color("#2E2018"), "frac": 1.0}, true)
	elif s >= t:
		u["frac"] = clampf(1.0 - (s - t) / maxf(m, 0.01), 0.0, 1.0)
		u["estado"] = "quase" if u["frac"] < 0.4 else "pronto"
	elif s < t * 0.15:
		u["estado"] = "cru"
	return u


static func cor_frito(item: String, s: float, t: float, m: float) -> Color:
	match item:
		"peixe":
			return Proteina.cor_do_lado("peixe", s, t, m)
		"asinha":
			return Color("#F0B9A0").lerp(Color("#C9732B"), clampf(s / t, 0.0, 1.0))
		"pastel":
			return Color("#F6E3B4").lerp(Color("#DE9C3E"), clampf(s / t, 0.0, 1.0))
	return Fritadeira.cor_da_batata(s, t, m)


# --- Quem aparece ---------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_conferir -= delta
	if _conferir <= 0.0:
		_conferir = 0.4
		_equipamentos = loja.pecas.filter(func(n):
			return is_instance_valid(n) and (n is Chapa or n is Fritadeira or n is FornoPizza or n.has_method("unidades_balao")))
	var j := loja.jogador
	var pode: bool = j != null and is_instance_valid(j) and not j.bloqueado and j.moto == null and loja.modo_obra == null
	var perto: Array = []
	if pode:
		for e in _equipamentos:
			if not is_instance_valid(e) or not (e as Node3D).is_visible_in_tree():
				continue
			var d := _distancia(e, j)
			if d < (LONGE if _baloes.has(e) else PERTO):
				var u := ler(e)
				if not u.is_empty():
					perto.append([d, e, u])
	perto.sort_custom(func(a, b): return a[0] < b[0])
	perto = perto.slice(0, MAX_BALOES)
	for p in perto:
		if not _baloes.has(p[1]):
			_baloes[p[1]] = {"alfa": 0.0, "unidades": p[2], "t": 0.0}
			_selos(p[1], false)
		_baloes[p[1]]["unidades"] = p[2]
	for e in _baloes.keys():
		if not is_instance_valid(e):
			_baloes.erase(e)
			continue
		var b: Dictionary = _baloes[e]
		var fica := perto.any(func(p): return p[1] == e)
		b["alfa"] = move_toward(float(b["alfa"]), 1.0 if fica else 0.0, delta * 6.0)
		b["t"] = float(b["t"]) + delta
		if not fica and float(b["alfa"]) <= 0.0:
			_baloes.erase(e)
			_selos(e, true)
		elif fica:
			_selos(e, false)  # comida nova chega com o selo dela
	visible = not _baloes.is_empty()
	queue_redraw()


func mostrando() -> Array:
	return _baloes.keys()


## Do jogador até a beirada do móvel (não até o meio: um forno grande não some antes).
static func _distancia(e: Node3D, j: Node3D) -> float:
	var l := e.global_transform.affine_inverse() * j.global_position
	var t: Vector3 = e.get("tamanho") if e.get("tamanho") is Vector3 else Vector3.ONE
	return Vector2(maxf(absf(l.x) - t.x / 2.0, 0.0), maxf(absf(l.z) - t.z / 2.0, 0.0)).length()


## O selinho 3D de cada comida diz a mesma coisa: com o balão aberto ele some (fora das camadas, sem mexer nele).
func _selos(e: Node, mostra: bool) -> void:
	for s in e.find_children("*", "MeshInstance3D", true, false):
		if s is SeloFogo:
			(s as SeloFogo).layers = 1 if mostra else 0


func _exit_tree() -> void:
	for e in _baloes:
		if is_instance_valid(e):
			_selos(e, true)


# --- Desenho --------------------------------------------------------------------------------------

func _draw() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var k := clampf(minf(size.x / 1280.0, size.y / 720.0), 0.8, 1.35) * (1.12 if Jogo.usar_toque() else 1.0)
	var usados: Array[Rect2] = []
	for e: Node3D in _baloes:
		var b: Dictionary = _baloes[e]
		var un: Array = b["unidades"]
		var t: Vector3 = e.get("tamanho") if e.get("tamanho") is Vector3 else Vector3.ONE
		var ponta3 := e.global_transform * Vector3(0, t.y + 0.28, 0)
		if cam.is_position_behind(ponta3) or un.is_empty():
			continue
		var ponta := cam.unproject_position(ponta3)
		var colunas := mini(un.size(), 4)
		var linhas := ceili(un.size() / 4.0)
		var tam := (Vector2(CELULA.x * colunas, CELULA.y * linhas) + Vector2(20, 14)) * k
		var r := Rect2(ponta - Vector2(tam.x / 2.0, tam.y + 26.0 * k), tam)
		# dentro da tela, abaixo dos cartões de cima, e nos olhos sem tapar a mira
		r.position.x = clampf(r.position.x, 12.0, size.x - tam.x - 12.0)
		var teto := size.y - tam.y - 150.0 * k
		if not loja.camera_jogo.de_cima():
			teto = size.y / 2.0 - tam.y - 46.0 * k
		r.position.y = clampf(r.position.y, 92.0 * k, maxf(teto, 92.0 * k))
		if r.position.y < 170.0 * k:  # o canto de cima, à direita, é do botão Obra e dos pedidos
			r.position.x = minf(r.position.x, size.x - tam.x - 360.0 * k if loja.tickets.size() > 0 else size.x - tam.x - 200.0 * k)
		for u in usados:
			if r.intersects(u):
				r.position.x = u.end.x + 14.0 if r.get_center().x >= u.get_center().x else u.position.x - tam.x - 14.0
		usados.append(r)
		var a := float(b["alfa"])
		var pop := 0.85 + 0.15 * (1.0 - pow(1.0 - a, 3.0))
		draw_set_transform(ponta * (1.0 - pop), 0.0, Vector2.ONE * pop)
		_balao(r, ponta, k, a)
		for i in un.size():
			var c := r.position + (Vector2(10, 7) + Vector2((i % 4 + 0.5) * CELULA.x, (i / 4) * CELULA.y + 34.0)) * k
			_unidade(un[i], c, k, a)
		draw_set_transform(Vector2.ZERO)


func _balao(r: Rect2, ponta: Vector2, k: float, a: float) -> void:
	var raio := 20.0 * k
	var pts := PackedVector2Array()
	for q in 4:
		var c: Vector2 = [r.position + Vector2(raio, raio), Vector2(r.end.x - raio, r.position.y + raio), r.end - Vector2(raio, raio), Vector2(r.position.x + raio, r.end.y - raio)][q]
		if q == 3:  # o rabinho sai de baixo, na direção do equipamento
			var x := clampf(ponta.x, r.position.x + raio + 14.0 * k, r.end.x - raio - 14.0 * k)
			var bico := Vector2(clampf(ponta.x, r.position.x, r.end.x), r.end.y + clampf(ponta.y - r.end.y, 14.0 * k, 30.0 * k))
			pts.append_array([Vector2(x + 12.0 * k, r.end.y), bico, Vector2(x - 12.0 * k, r.end.y)])
		for i in 7:
			pts.append(c + Vector2.from_angle(PI + q * PI / 2.0 + i * PI / 12.0) * raio)
	var sombra := PackedVector2Array()
	for p in pts:
		sombra.append(p + Vector2(0, 5) * k)
	draw_colored_polygon(sombra, Color(0.2, 0.12, 0.08, 0.28 * a))
	draw_colored_polygon(pts, Color(CREME, 0.96 * a))
	pts.append(pts[0])
	draw_polyline(pts, Color(TINTA, a), 3.5 * k, true)


func _unidade(u: Dictionary, c: Vector2, k: float, a: float) -> void:
	var est := str(u["estado"])
	var cor: Color = Mira.COR_PERFEITO.darkened(0.12) if est == "pronto" and Acesso.cores else ESTADOS[est]
	var r := 28.0 * k
	var pulsa := 0.0
	if est in ["virar", "pronto", "quase"] and not Acesso.calma:
		pulsa = sin(Time.get_ticks_msec() / (110.0 if est == "quase" else 230.0)) * 0.5 + 0.5
	draw_circle(c, r, Color("#EFE4D2", a), true, -1.0, true)
	if pulsa > 0.0:
		draw_circle(c, r, Color(cor, 0.28 * pulsa * a), true, -1.0, true)
	comida(self, str(u["ing"]), c, 20.0 * k, Color(u["cor"], a), u.get("coberturas", []))
	draw_arc(c, r, 0.0, TAU, 32, Color(TINTA, 0.16 * a), 6.0 * k, true)
	if float(u["frac"]) > 0.01:
		draw_arc(c, r, -PI / 2.0, -PI / 2.0 + TAU * float(u["frac"]), 32, Color(cor, a), 6.0 * k, true)
	# símbolo no canto e a palavra embaixo: cor, desenho e texto dizem a mesma coisa
	var s := c + Vector2(20, -20) * k
	if est in ["virar", "pronto", "quase", "queimado"]:
		draw_circle(s, 11.0 * k, Color(CREME, a), true, -1.0, true)
		draw_circle(s, 9.0 * k, Color(cor, a), true, -1.0, true)
		_simbolo(est, s, k, a)
	var id := "balao_" + est
	if est == "quase" and u.get("virar", false):
		id = "balao_virar_ja"
	var tam := int(14.0 * k * minf(Acesso.escala_texto, 1.15))
	var txt := Dados.t(id)
	if u.has("texto"):
		txt = str(u["texto"])
	draw_string_outline(get_theme_default_font(), c + Vector2(-40 * k, 45.0 * k), txt, HORIZONTAL_ALIGNMENT_CENTER, 80 * k, tam, int(4 * k), Color(CREME, a))
	draw_string(get_theme_default_font(), c + Vector2(-40 * k, 45.0 * k), txt, HORIZONTAL_ALIGNMENT_CENTER, 80 * k, tam, Color(cor.darkened(0.35), a))


func _simbolo(est: String, s: Vector2, k: float, a: float) -> void:
	var t := Color(1, 1, 1, a)
	match est:
		"pronto":
			draw_polyline(PackedVector2Array([s + Vector2(-4, 0) * k, s + Vector2(-1, 3.5) * k, s + Vector2(4.5, -3.5) * k]), t, 2.6 * k, true)
		"virar":
			draw_arc(s, 4.6 * k, -PI * 0.9, PI * 0.45, 14, t, 2.4 * k, true)
			var p := s + Vector2.from_angle(PI * 0.45) * 4.6 * k
			draw_colored_polygon(PackedVector2Array([p + Vector2(-5, 0.5) * k, p + Vector2(1.5, -3.5) * k, p + Vector2(1.5, 4) * k]), t)
		"quase":
			draw_line(s + Vector2(0, -5) * k, s + Vector2(0, 1.2) * k, t, 3.0 * k, true)
			draw_circle(s + Vector2(0, 4.6) * k, 1.7 * k, t, true, -1.0, true)
		"queimado":
			draw_line(s + Vector2(-3.5, -3.5) * k, s + Vector2(3.5, 3.5) * k, t, 2.6 * k, true)
			draw_line(s + Vector2(3.5, -3.5) * k, s + Vector2(-3.5, 3.5) * k, t, 2.6 * k, true)


## A comida vista de cima, no lápis: forma e detalhe de cada uma, na cor do ponto.
static func comida(em: CanvasItem, ing: String, c: Vector2, r: float, cor: Color, coberturas: Array = []) -> void:
	var esc := cor.darkened(0.28)
	var cla := cor.lightened(0.22)
	match ing:
		"carne", "bife":
			em.draw_circle(c, r, esc, true, -1.0, true)
			em.draw_circle(c, r * 0.88, cor, true, -1.0, true)
			for i in [-0.45, 0.0, 0.45]:
				var h := sqrt(1.0 - i * i) * r * 0.72
				em.draw_line(c + Vector2(i * r, -h).rotated(0.5), c + Vector2(i * r, h).rotated(0.5), esc, r * 0.11, true)
		"ovo":
			var claro := Color(0.99, 0.97, 0.9, cor.a) if cor.v > 0.45 else cor
			_mancha(em, c, Vector2(r, r * 0.86), claro, claro.darkened(0.2), [1.0, 0.92, 1.05, 0.9, 1.02, 0.95, 1.08, 0.9])
			em.draw_circle(c, r * 0.4, Color("#E8961E") if cor.v > 0.45 else cor.darkened(0.3), true, -1.0, true)
			em.draw_circle(c, r * 0.33, Color("#F7B733") if cor.v > 0.45 else cor.darkened(0.2), true, -1.0, true)
		"frango":
			_mancha(em, c, Vector2(r, r * 0.72), cor, esc, [1.0, 1.05, 0.9, 0.82, 0.95, 1.06, 0.98, 0.86])
			em.draw_line(c + Vector2(-r * 0.5, r * 0.1), c + Vector2(r * 0.55, -r * 0.12), cla, r * 0.1, true)
		"linguica":
			for y in [-0.33, 0.33]:
				_capsula(em, c + Vector2(0, y * r), r, r * 0.27, cor, esc)
				em.draw_line(c + Vector2(-r * 0.6, y * r), c + Vector2(r * 0.6, y * r), cla, r * 0.1, true)
		"salsicha":
			_capsula(em, c, r, r * 0.3, cor, esc)
			for i in [-0.4, 0.0, 0.4]:
				em.draw_line(c + Vector2(i * r - r * 0.1, -r * 0.2), c + Vector2(i * r + r * 0.1, r * 0.2), esc, r * 0.09, true)
		"peixe", "tilapia":
			em.draw_colored_polygon(PackedVector2Array([c + Vector2(r * 0.5, 0), c + Vector2(r * 1.05, -r * 0.45), c + Vector2(r * 0.9, 0), c + Vector2(r * 1.05, r * 0.45)]), esc)
			_mancha(em, c - Vector2(r * 0.12, 0), Vector2(r * 0.88, r * 0.5), cor, esc, [1.0, 1.0, 1.0, 1.0])
			em.draw_circle(c + Vector2(-r * 0.62, -r * 0.1), r * 0.09, Color(0.15, 0.1, 0.08, cor.a), true, -1.0, true)
			for i in [-0.2, 0.1, 0.4]:
				em.draw_line(c + Vector2(i * r, -r * 0.28), c + Vector2(i * r - r * 0.1, r * 0.28), cla, r * 0.08, true)
		"asinha":
			for i in 3:
				var d := Vector2.from_angle(i * TAU / 3.0 - 0.5) * r * 0.5
				var p := d.normalized()
				em.draw_line(c + d + p * r * 0.2, c + d + p * r * 0.6, Color(0.97, 0.93, 0.84, cor.a), r * 0.16, true)
				em.draw_circle(c + d * 0.9, r * 0.42, esc, true, -1.0, true)
				em.draw_circle(c + d * 0.9, r * 0.35, cor, true, -1.0, true)
		"pastel":
			var pts := PackedVector2Array()
			for i in 13:
				pts.append(c + Vector2.from_angle(PI + i * PI / 12.0) * r + Vector2(0, r * 0.4))
			em.draw_colored_polygon(pts, cor)
			pts.append(pts[0])
			em.draw_polyline(pts, esc, r * 0.12, true)
		"bacon":
			for y in [-0.45, 0.0, 0.45]:
				var on := PackedVector2Array()
				for i in 9:
					on.append(c + Vector2((i / 4.0 - 1.0) * r, y * r + (r * 0.09 if i % 2 == 0 else -r * 0.09)))
				em.draw_polyline(on, cor, r * 0.34, true)
				em.draw_polyline(on, Color("#F6D9C4", cor.a).lerp(cor, 0.35), r * 0.1, true)
		"sopa", "panela":
			em.draw_circle(c, r, Color("#8E969E", cor.a), true, -1.0, true)
			em.draw_circle(c, r * 0.84, cor, true, -1.0, true)
			for i in 5:
				em.draw_circle(c + Vector2.from_angle(i * 2.4) * r * (0.25 + 0.1 * i), r * 0.14, [Color("#E8792E"), Color("#F1DE9A"), Color("#5FA544")][i % 3], true, -1.0, true)
		"pizza":
			em.draw_circle(c, r * 1.05, esc, true, -1.0, true)
			em.draw_circle(c, r * 0.95, cor, true, -1.0, true)
			if coberturas.has("molho_tomate"):
				em.draw_circle(c, r * 0.78, Color("#C73A2B", cor.a), true, -1.0, true)
			if coberturas.has("queijo"):
				em.draw_circle(c, r * 0.72, Color("#F3CF6B", cor.a).lerp(cor, 0.25), true, -1.0, true)
			var n := 0
			for ing2 in coberturas:
				if PizzaVisual.eh_cobertura(str(ing2)):
					for i in 3:
						em.draw_circle(c + Vector2.from_angle(n * 2.4) * r * (0.18 + 0.09 * (n % 6)), r * 0.13, Color(Color(str(Dados.produtos.get(ing2, {}).get("cor_placeholder", "#A0402A"))), cor.a), true, -1.0, true)
						n += 1
		_:  # fritas: palitos cruzados
			for i in 7:
				var o := Vector2.from_angle(i * 0.9) * r * 0.38
				var d := Vector2.from_angle(i * 1.15 + 0.3) * r * 0.55
				em.draw_line(c + o - d, c + o + d, esc, r * 0.3, true)
				em.draw_line(c + o - d * 0.94, c + o + d * 0.94, cor if i % 2 == 0 else cla, r * 0.2, true)


static func _mancha(em: CanvasItem, c: Vector2, raio: Vector2, cor: Color, borda: Color, ondas: Array) -> void:
	for passo in 2:
		var pts := PackedVector2Array()
		for i in 24:
			var f := i / 24.0 * ondas.size()
			var o := lerpf(ondas[int(f) % ondas.size()], ondas[(int(f) + 1) % ondas.size()], smoothstep(0.0, 1.0, f - int(f)))
			pts.append(c + Vector2.from_angle(i / 24.0 * TAU) * raio * o * (1.0 if passo == 0 else 0.88))
		em.draw_colored_polygon(pts, borda if passo == 0 else cor)


static func _capsula(em: CanvasItem, c: Vector2, meia: float, raio: float, cor: Color, borda: Color) -> void:
	for passo in 2:
		var q := raio * (1.0 if passo == 0 else 0.8)
		var x := meia - raio
		em.draw_line(c - Vector2(x, 0), c + Vector2(x, 0), borda if passo == 0 else cor, q * 2.0, true)
		for l in [-1.0, 1.0]:
			em.draw_circle(c + Vector2(x * l, 0), q, borda if passo == 0 else cor, true, -1.0, true)
