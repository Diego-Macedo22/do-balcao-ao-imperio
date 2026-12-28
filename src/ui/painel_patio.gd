class_name PainelPatio
extends PanelContainer
## O quadrinho do lado de fora, em cima das comandas: quantas vagas livres, e cada carro do drive-thru com a cor, o número,
## em que pé está o pedido e há quanto tempo espera. Só aparece com a loja aberta e alguma coisa construída.

const MAX := 4
const COR := {"vindo": "#7C8A93", "pedindo": "#E8A21C", "fila": "#7C8A93", "preparo": "#4A7FB5", "pronto": "#3E9B57", "liberado": "#3E9B57"}

var loja: Loja
var _vagas: Label
var _vagas_ic: TextureRect
var _drive: Label
var _drive_ic: TextureRect
var _linhas: Array = []
var _t := 0.0


func _ready() -> void:
	name = "PainelPatio"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", Tema.cartao(6))
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 1)
	add_child(v)
	var cab := HBoxContainer.new()
	cab.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cab.add_theme_constant_override("separation", 5)
	v.add_child(cab)
	_drive_ic = PainelReceita.imagem("patio_faixa", 26)
	_drive = _rotulo("", 17, Tema.TEXTO)
	_drive.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_vagas_ic = PainelReceita.imagem("patio_vaga", 26)
	_vagas = _rotulo("", 17, Tema.TEXTO)
	for n in [_drive_ic, _drive, _vagas_ic, _vagas]:
		cab.add_child(n)
	for i in MAX:
		var h := HBoxContainer.new()
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_theme_constant_override("separation", 6)
		v.add_child(h)
		var cor := Panel.new()
		cor.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cor.custom_minimum_size = Vector2(22, 14)
		cor.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var s := StyleBoxFlat.new()
		s.set_corner_radius_all(5)
		s.set_border_width_all(2)
		s.border_color = Color("#3A2A20")
		cor.add_theme_stylebox_override("panel", s)
		h.add_child(cor)
		var quem := _rotulo("", 17, Tema.TEXTO)
		h.add_child(quem)
		var pe := _rotulo("", 17, Tema.TEXTO)
		pe.name = "Estado"
		pe.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(pe)
		var tempo := _rotulo("", 17, Tema.fraco(0.85))
		h.add_child(tempo)
		_linhas.append({"no": h, "cor": s, "quem": quem, "pe": pe, "tempo": tempo})
	atualizar()


func _rotulo(texto: String, tamanho: int, cor: Color) -> Label:
	var l := Tema.rotulo(texto, tamanho, cor)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	return l


func _process(delta: float) -> void:
	_t -= delta
	if _t <= 0.0:
		_t = 0.25
		atualizar()


## Em que pé está: vindo, pedindo, fila (na cozinha, ninguém pegou), preparo, pronto ou liberado.
static func situacao(p_loja: Loja, c: CarroDrive) -> String:
	if c.estado in ["vindo", "pedindo"]:
		return c.estado
	if c.estado in ["servido", "saindo"]:
		return "liberado"
	var n: int = c.cliente.numero
	for l in p_loja.lanches_prontos:
		if is_instance_valid(l) and int(l.lanche.get("numero", 0)) == n:
			return "pronto"
	for f in p_loja.funcionarios_nos:
		if is_instance_valid(f) and f.cliente == c.cliente:
			return "pronto" if str(f.dados.get("funcao", "")) != "cozinheiro" else "preparo"
	if int(p_loja.jogador.segurando.get("numero", 0)) == n:
		return "pronto"
	return "preparo" if c.cliente.pedido.responsavel == "funcionario" else "fila"


func atualizar() -> void:
	if loja == null or loja.patio == null or loja.drive == null:
		visible = false
		return
	var vagas := loja.patio.total()
	var tem_drive := loja.drive.ativo()
	visible = Jogo.fase in ["aberta", "fechando"] and (vagas > 0 or tem_drive)
	if not visible:
		return
	_vagas_ic.visible = vagas > 0
	_vagas.visible = vagas > 0
	_vagas.text = Dados.t("pt_hud_vagas", {"livres": loja.patio.livres(), "total": vagas})
	_vagas.add_theme_color_override("font_color", Color("#C2452F") if loja.patio.livres() == 0 else Tema.TEXTO)
	var carros: Array[CarroDrive] = loja.drive.carros if tem_drive else [] as Array[CarroDrive]
	_drive_ic.visible = tem_drive
	_drive.text = Dados.t("dt_painel", {"n": loja.drive.pendentes().size(), "max": loja.drive.capacidade()}) if tem_drive else ""
	for i in MAX:
		var l: Dictionary = _linhas[i]
		var c: CarroDrive = carros[i] if i < carros.size() else null
		l["no"].visible = c != null and is_instance_valid(c.cliente) and not (c.estado == "saindo" and c.na_fase > 6.0)
		if not l["no"].visible:
			continue
		var e := situacao(loja, c)
		l["cor"].bg_color = Color(CarroDrive.CORES[c.cor])
		l["quem"].text = "#%d" % c.cliente.numero
		l["pe"].text = Dados.t("dt_est_" + e)
		l["pe"].add_theme_color_override("font_color", Color(COR[e]).darkened(0.2))
		var s := int(c.cliente.paciencia_max - c.cliente.paciencia)
		l["tempo"].text = "" if e in ["vindo", "liberado"] else "%d:%02d" % [s / 60, s % 60]
