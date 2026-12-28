class_name LegendaSom
extends CanvasLayer
## Legendas dos sons que avisam alguma coisa (opção "Legendas de sons"): sino da porta, apito da chapa, moto chegando...
## Uma linha escrita embaixo, por cima de qualquer tela, com a seta do lado de onde o som veio.
## O Visuais chama `ouvir` em todo som; aqui só entram os que dizem algo (passo e panelada não viram legenda).

const SONS := {
	"sino_entrada": "chegou", "cliente_saindo": "saiu", "apito_pronto": "apito", "sino_bancada": "campainha", "apito_fiscal": "fiscal",
	"alarme_loja": "alarme", "moto_chegando": "moto", "sino_moto": "moto_sino", "buzina": "buzina", "latido": "latido", "miado": "miado", "porta_carro": "porta_carro", "caixa_batendo": "caixa", "resmungo_bravo": "bravo",
	"resmungo_feliz": "feliz", "erro_pedido": "erro", "moveis_ocupado": "erro", "pedido_entregue": "entregue",
	"caixa_dinheiro": "dinheiro", "nivel_subiu": "nivel", "chapa_chiando": "chiado", "carne_chapa": "chiado"}
const DURA := 2.6
const MAX := 3

static var _aqui: LegendaSom

var _coluna: VBoxContainer
var _linhas: Dictionary = {}  # chave -> {no, ate (ms)}


func _ready() -> void:
	name = "LegendaSom"
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_aqui = self
	_coluna = VBoxContainer.new()
	add_child(_coluna)
	_coluna.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_coluna.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_coluna.offset_bottom = -64.0
	_coluna.alignment = BoxContainer.ALIGNMENT_END
	_coluna.add_theme_constant_override("separation", 6)
	_coluna.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _exit_tree() -> void:
	if _aqui == self:
		_aqui = null


## Um som tocou. `pos`: onde no mundo (null = na cara do jogador).
static func ouvir(id: String, pos: Variant = null) -> void:
	if Acesso.legendas and SONS.has(id) and is_instance_valid(_aqui):
		_aqui._mostrar(SONS[id], pos)


func _mostrar(chave: String, pos: Variant) -> void:
	var texto := Dados.t("legenda_" + chave)
	match _lado(pos):
		-1: texto = "←  " + texto
		1: texto = texto + "  →"
	if _linhas.has(chave):
		(_linhas[chave]["no"].get_child(0) as Label).text = texto
		_linhas[chave]["ate"] = Time.get_ticks_msec() + int(DURA * 1000.0)
		return
	if _linhas.size() >= MAX:
		_tirar(_linhas.keys()[0])
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.09, 0.05, 0.03, 0.86)
	s.set_corner_radius_all(10)
	s.set_content_margin_all(8)
	s.content_margin_left = 16
	s.content_margin_right = 16
	p.add_theme_stylebox_override("panel", s)
	var l := Tema.rotulo(texto, 21, Color.WHITE)
	l.add_theme_font_override("font", Tema.fonte())
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(l)
	_coluna.add_child(p)
	_linhas[chave] = {"no": p, "ate": Time.get_ticks_msec() + int(DURA * 1000.0)}


## -1 veio da esquerda, 1 da direita, 0 da frente (ou não dá pra dizer).
func _lado(pos: Variant) -> int:
	var cam := get_viewport().get_camera_3d()
	if not pos is Vector3 or cam == null:
		return 0
	var local := cam.global_transform.affine_inverse() * (pos as Vector3)
	if absf(local.x) < maxf(absf(local.z) * 0.45, 0.8):
		return 0
	return -1 if local.x < 0.0 else 1


func _process(_delta: float) -> void:
	for k in _linhas.keys():
		if Time.get_ticks_msec() > int(_linhas[k]["ate"]) or not Acesso.legendas:
			_tirar(k)


func _tirar(chave: String) -> void:
	_linhas[chave]["no"].queue_free()
	_linhas.erase(chave)
