class_name CartaoNivel
extends PanelContainer
## Subiu de nível: o cartão que entra embaixo da tela depois da vinheta, com o que a loja ganhou e o próximo alvo. Não trava nada:
## o jogo segue, ele sai sozinho, e um toque nele abre a Evolução. Níveis que vieram juntos cabem num cartão só.

const FICA := 7.0
const LARGURA := 620.0
const CABEM := 5  # recompensas escritas; o resto vira "e mais N"

signal terminou

var de := 1
var ate := 2
var loja: Loja


static func criar(p_loja: Loja, p_de: int, p_ate: int) -> CartaoNivel:
	var c := CartaoNivel.new()
	c.loja = p_loja
	c.de = p_de
	c.ate = p_ate
	return c


func _ready() -> void:
	name = "CartaoNivel"
	mouse_filter = Control.MOUSE_FILTER_STOP
	var sb := Tema.cartao(12) as StyleBoxFlat
	var cor := AppEvolucao.cor_do_estagio(ate)
	if sb != null:
		sb.border_color = cor.darkened(0.15)
		sb.set_border_width_all(4)
		add_theme_stylebox_override("panel", sb)
	custom_minimum_size.x = LARGURA
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(h)
	h.add_child(AppEvolucao.selo(ate, 96.0))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(v)
	v.add_child(_linha("%s  %s" % [Dados.t("evo_subiu", {"n": ate}), AppEvolucao.titulo_da_casa(ate)], 23, AppEvolucao.COR))
	var g := novidades(de, ate)
	if not g.is_empty():
		var t := ", ".join(g.slice(0, CABEM))
		if g.size() > CABEM:
			t += " " + Dados.t("evo_e_mais", {"n": g.size() - CABEM})
		v.add_child(_linha("%s: %s" % [Dados.t("evo_subiu_ganhou"), t], 17))
	if not Progressao.escolhas_pendentes().is_empty():
		v.add_child(_linha("★ " + Dados.t("evo_escolha_pendente"), 17, AppKit.VERDE))
	if ate < Progressao.nivel_max():
		var alvo := Dados.t("evo_subiu_proximo", {"xp": AppEvolucao.inteiro(Jogo.xp_do_nivel(ate + 1))})
		if not Progressao.metas_feitas(ate + 1):
			alvo += " " + Dados.t("evo_subiu_metas", {"p": Progressao.marco(ate + 1)["precisa"]})
		v.add_child(_linha(alvo, 16, Tema.fraco(0.8)))
	gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and loja != null and not loja.tem_tela_aberta():
			accept_event()
			_sair()
			TelaEvolucao.abrir(loja, "" if Progressao.escolhas_pendentes().is_empty() else "escolhas"))
	resized.connect(_posicionar)
	minimum_size_changed.connect(func(): _posicionar.call_deferred())
	get_viewport().size_changed.connect(_posicionar)
	_posicionar.call_deferred()
	modulate.a = 0.0
	var tw := create_tween()
	if Acesso.calma:
		tw.tween_property(self, "modulate:a", 1.0, 0.25)
	else:
		scale = Vector2(0.85, 0.85)
		tw.tween_property(self, "modulate:a", 1.0, 0.15)
		tw.parallel().tween_property(self, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(FICA)
	tw.tween_property(self, "modulate:a", 0.0, 0.3)
	tw.tween_callback(_sair)


func _linha(t: String, tam: int, cor: Color = Tema.TEXTO) -> Label:
	var l := Tema.rotulo(t, tam, cor)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Embaixo, no meio: entre o joystick e os botões do toque, abaixo do texto da ação.
func _posicionar() -> void:
	if size != get_combined_minimum_size():
		size = get_combined_minimum_size()  # fora de container o tamanho só cresce: o texto que quebrou linha volta pro justo
	var tela := get_viewport_rect().size
	pivot_offset = size / 2.0
	position = Vector2((tela.x - size.x) / 2.0, tela.y - size.y - 60.0)


func _sair() -> void:
	if is_queued_for_deletion():
		return
	terminou.emit()
	queue_free()


## O que os níveis (de, ate] deram, em nomes: primeiro o que é da casa, depois os sistemas e o resto.
static func novidades(p_de: int, p_ate: int) -> Array:
	var casa: Array = []
	var resto: Array = []
	for n in range(p_de + 1, p_ate + 1):
		for g: Dictionary in AppEvolucao.recompensas(n):
			if g.has("texto") or g["grupo"] == "caminho_escolha":
				continue  # o título e a especialidade têm linha própria
			if g.get("casa", false):
				casa.append_array(g["itens"])
			elif n > Progressao.nivel_das_outras():  # o que a empresa já tinha por outra unidade não é novidade
				resto.append_array(g["itens"])
	return casa + resto
