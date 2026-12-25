class_name MiniJogo
extends Node3D
## Base dos minijogos de cozinha (cortar a pizza, mexer a sopa, virar o peixe...). O PalcoMini cuida da câmera, do
## ponteiro (mouse, dedo, teclado ou controle, tudo vira o mesmo ponto em cima do móvel) e do cartão com a dica;
## cada minijogo só diz o que acontece quando o ponteiro anda, aperta e solta.
## Fica como filho do móvel: as coordenadas são as do tampo.

signal acabou(nota: String)  # "perfeito", "bom" ou "torto" (a mesma régua do minigame de encaixe)

const NOTAS := ["torto", "bom", "perfeito"]

var movel: Node3D
var ponta := Vector3.ZERO  # onde o ponteiro está, no plano()
var apertado := false
var por_tecla := false  # jogando no teclado/controle: o palco mostra o cursor
var arrasta := false  # pegar e soltar: no teclado o primeiro toque pega e o segundo solta
var terminou := false
var cfg: Dictionary = {}  # ajustes deste passo nesta receita (data/pratos_mundo.json); vazio = os pratos de sempre
var passo := ""


func comecar() -> void:
	pass


## Texto do passo: primeiro o desta receita (mini_moldar_onigiri), senão o do passo (mini_moldar).
func texto(sufixo := "") -> String:
	var chaves := ["mini_%s_%s%s" % [passo, cfg.get("txt", ""), sufixo], "mini_%s%s" % [passo, sufixo]]
	for c in chaves:
		if Dados.textos.has(c):
			return Dados.t(c)
	return Dados.t(chaves[1])


func texto_dica() -> String:
	if por_tecla:
		for c in ["mini_%s_%s_dica_teclas" % [passo, cfg.get("txt", "")], "mini_%s_dica_teclas" % passo]:
			if Dados.textos.has(c):
				return Dados.t(c)
	return texto("_dica")


## Meio da ação: a boca do fogo ou o prato.
func centro() -> Vector3:
	return EstacaoChef.BOCA + Vector3(0, 0.004, 0) if cfg.get("boca", 0) else EstacaoChef.PRATO


## O que já está pronto no lugar da ação ("cena" do passo).
func cena() -> Node3D:
	var v := PratosMundo.montar(cfg.get("cena", []), movel.como_lanche())
	v.position = centro()
	add_child(v)
	return v


## Mostra como ficou: a palavra da nota em cima do prato.
func nota_final(n: String, espera := 0.9) -> void:
	recado(Dados.t("chef_nota_" + n), centro() + Vector3(0, 0.14, 0), cor_nota(n), 46)
	fim(n, espera)


static func media(notas: Array) -> String:
	var v := 0.0
	for q in notas:
		v += NOTAS.find(q) / 2.0
	return nota_de(v / maxf(notas.size(), 1.0))


## Altura do plano em que o ponteiro anda.
func plano() -> float:
	return 0.8


## De onde a câmera olha e pra onde: [olho, alvo, fov].
func vista() -> Array:
	return [Vector3(0, plano() + 0.9, 0.6), Vector3(0, plano(), 0), 42.0]


func titulo() -> String:
	return ""


func dica() -> String:
	return ""


## 0..1 na barra do cartão; -1 = sem barra.
func progresso() -> float:
	return -1.0


## Trecho verde da barra (de, até); zero = sem trecho.
func faixa_boa() -> Vector2:
	return Vector2.ZERO


## Largura (m) do que precisa caber na tela, de ponta a ponta; 0 = tanto faz.
func largura() -> float:
	return 0.0


## Até onde o cursor do teclado vai (x, z).
func limites() -> Rect2:
	return Rect2(-0.5, -0.4, 1.0, 0.8)


## No celular, o que está na mão aparece acima do dedo.
func acima_do_dedo() -> float:
	return 0.0


## Setas/analógico. Devolve true se o minijogo tratou (senão o cursor anda).
func teclas(_v: Vector2, _delta: float) -> bool:
	return false


func apertar() -> void:
	pass


func soltar() -> void:
	pass


func andar(_delta: float) -> void:
	pass


## Tem botão de terminar? (texto do botão; "" = termina sozinho)
func texto_confirmar() -> String:
	return ""


func pode_confirmar() -> bool:
	return not terminou


func confirmar() -> void:
	pass


## Roteiro da mão que mostra o gesto (MaoFantasma): [[segundos até lá, ponto (no móvel), apertado], ...]. [] = sem mão.
func demo() -> Array:
	return []


## Tecla que a mão mostra quando se joga no teclado.
func demo_tecla(preso: bool) -> String:
	return Dados.t("tecla_espaco") if preso else Dados.t("tecla_setas")


## Nome do gesto: a mão aparece uma vez por gesto, não por prato.
func passo_id() -> String:
	return passo if passo != "" else str((get_script() as Script).get_global_name())


## Roteiros prontos: tocar, segurar, arrastar e rodar.
static func demo_toque(p: Vector3) -> Array:
	return [[0.01, p + Vector3(0.05, 0, 0.05), false], [0.6, p, false], [0.25, p, true], [0.5, p, false]]


static func demo_segurar(p: Vector3, t := 1.2) -> Array:
	return [[0.01, p + Vector3(0.05, 0, 0.05), false], [0.5, p, false], [t, p, true], [0.5, p, false]]


static func demo_arrastar(de: Vector3, ate: Vector3, t := 1.0) -> Array:
	return [[0.01, de + Vector3(0.03, 0, 0.04), false], [0.45, de, false], [0.2, de, true], [t, ate, true], [0.5, ate, false]]


static func demo_passar(pontos: Array, t := 2.4) -> Array:
	var r := [[0.01, pontos[0], false], [0.4, pontos[0], false], [0.15, pontos[0], true]]
	for p in pontos.slice(1):
		r.append([t / maxf(pontos.size() - 1, 1), p, true])
	r.append([0.4, pontos[-1], false])
	return r


static func demo_roda(c: Vector3, raio: float, t := 1.7, voltas := 1.0) -> Array:
	return demo_passar(range(17).map(func(k): return c + Vector3(cos(k * TAU * voltas / 16.0), 0, sin(k * TAU * voltas / 16.0)) * raio), t)


## O jogador saiu no meio: guardar no móvel o que precisar.
func largar() -> void:
	pass


func fim(nota: String, espera := 0.9) -> void:
	if terminou:
		return
	terminou = true
	if nota != "":
		Visuais.tocar("encaixe_" + nota, -4.0)
	await get_tree().create_timer(espera).timeout
	if is_inside_tree():
		acabou.emit(nota)


## Nota de um valor 0..1 (1 = impecável).
static func nota_de(v: float) -> String:
	return "perfeito" if v >= 0.8 else ("bom" if v >= 0.5 else "torto")


static func cor_nota(nota: String) -> Color:
	return {"perfeito": Mira.COR_PERFEITO.lightened(0.3), "bom": Mira.COR_BOM, "torto": Mira.COR_LONGE.lightened(0.3)}.get(nota, Color("#FFF8EE"))


## Recado que sobe e some.
func recado(texto: String, onde: Vector3, cor := Color("#FFF8EE"), tamanho := 40, dura := 0.9) -> void:
	# um recado por lugar: o novo toma a vez do que ainda estava subindo ali
	for v in get_children():
		if v.has_meta("recado") and (v as Node3D).position.distance_to(onde) < 0.14:
			v.queue_free()
	var r := letreiro(texto, tamanho)
	r.set_meta("recado", true)
	r.modulate = cor
	r.position = onde
	add_child(r)
	var tw := r.create_tween()
	tw.tween_property(r, "position:y", onde.y + 0.05, dura).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(r, "modulate:a", 0.0, dura * 0.4).set_delay(dura * 0.6)
	tw.parallel().tween_property(r, "outline_modulate:a", 0.0, dura * 0.4).set_delay(dura * 0.6)
	tw.tween_callback(r.queue_free)


static func letreiro(texto: String, tamanho := 40) -> Label3D:
	var r := Label3D.new()
	r.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	r.no_depth_test = true
	r.render_priority = 9
	r.outline_render_priority = 8
	r.pixel_size = 0.0008
	r.font_size = Tema.tamanho(tamanho)
	r.outline_size = 14
	r.outline_modulate = Color("#4A3428")
	r.text = texto
	return r


## Disco/anel/caixa sem luz, por cima de tudo (marcas do minijogo).
static func marca(malha: PrimitiveMesh, cor: Color, prioridade := 3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	malha.material = Mira._sem_luz(cor, prioridade)
	mi.mesh = malha
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func anel(raio: float, grossura: float, cor: Color, prioridade := 3) -> MeshInstance3D:
	var t := TorusMesh.new()
	t.inner_radius = raio - grossura / 2.0
	t.outer_radius = raio + grossura / 2.0
	t.rings = 40
	t.ring_segments = 4
	var a := marca(t, cor, prioridade)
	a.scale.y = 0.15
	return a


## No ponto, o anel também ganha um ✔: a hora certa se lê sem depender da cor.
static func pintar(mi: MeshInstance3D, cor: Color) -> void:
	if mi.mesh is TorusMesh:
		var sinal := mi.get_node_or_null("Sinal") as Label3D
		var no_ponto := Color(cor, 1.0).is_equal_approx(Mira.COR_PERFEITO)
		if no_ponto and sinal == null:
			sinal = letreiro("✔", 34)
			sinal.name = "Sinal"
			sinal.position = Vector3(0, 0, -(mi.mesh as TorusMesh).outer_radius)
			mi.add_child(sinal)
		if sinal != null:
			sinal.visible = no_ponto
	((mi.mesh as PrimitiveMesh).material as StandardMaterial3D).albedo_color = cor
