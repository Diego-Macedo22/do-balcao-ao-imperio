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


func comecar() -> void:
	pass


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


## O jogador saiu no meio: guardar no móvel o que precisar.
func largar() -> void:
	pass


func fim(nota: String, espera := 0.9) -> void:
	if terminou:
		return
	terminou = true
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
	var r := letreiro(texto, tamanho)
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
	r.font_size = tamanho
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


static func pintar(mi: MeshInstance3D, cor: Color) -> void:
	((mi.mesh as PrimitiveMesh).material as StandardMaterial3D).albedo_color = cor
