class_name Fiscal
extends Node3D
## Fiscal da vigilância sanitária (evento raro e engraçado). A loja avisa uns segundos antes, ele entra,
## passa pelo salão e pela pia com a prancheta, falando bobagem, e no fim dá o veredito: loja limpa
## ganha o selo de higiene (reputação), sujeira e louça acumulada viram multa.

const VELOCIDADE := 1.4
const MODELO := "fiscal"  # do Duet: colete da vigilância sanitária, a prancheta já vem na mão

var loja: Loja
var veredito: Dictionary = {}  # {aprovado, problemas, multa} no fim da visita
var _caminho: Array[Vector3] = []
var _paradas: Array = []  # [posição, fala]
var _corpo: Node3D
var _balao: Label3D
var _espera := 0.0


func comecar(p_loja: Loja) -> void:
	loja = p_loja
	name = "Fiscal"
	Visuais.tocar("apito_fiscal", -4.0)
	_corpo = Visuais.modelo("personagem", MODELO, "", Vector3(0.6, 1.6, 0.6), {"forma": "capsula", "cor": Color("#4F6D8F")})
	add_child(_corpo)
	Perspectiva.marcar(_corpo, Perspectiva.GENTE)
	if _corpo.name == "Placeholder":  # sem o modelo do Duet: o bloquinho faz de prancheta
		var prancheta := Ferramentas.modelo("bloquinho_pedido")
		prancheta.scale = Vector3.ONE * 1.6
		prancheta.position = Vector3(0.28, 1.05, 0.2)
		prancheta.rotation.x = -0.6
		add_child(prancheta)
	_balao = Label3D.new()
	_balao.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_balao.pixel_size = 0.004
	_balao.font_size = Tema.tamanho(34)
	_balao.outline_size = 12
	_balao.width = 520
	_balao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_balao.position.y = 2.25
	add_child(_balao)
	global_position = loja.nascer
	var salao := loja.porta_entrada + Vector3(0, 0, -2.5)
	_paradas = [[loja.porta_entrada + Vector3(0, 0, -0.8), "fiscal_fala_1"], [salao, "fiscal_fala_2"]]
	if loja.pia != null and is_instance_valid(loja.pia):
		_paradas.append([loja.pia.global_position + loja.pia.global_basis.z * 0.9, "fiscal_fala_3"])
	_paradas.append([loja.nascer, ""])  # sai
	_proxima()
	Visuais.animar(_corpo, "andando")


func _proxima() -> void:
	if _paradas.is_empty():
		_julgar()
		return
	var alvo: Vector3 = _paradas[0][0]
	_caminho = loja.nav.caminho(global_position, alvo) if loja.nav != null else [alvo] as Array[Vector3]
	if _caminho.is_empty():
		_caminho = [alvo]


func _process(delta: float) -> void:
	if _espera > 0.0:
		_espera -= delta
		if _espera <= 0.0:
			_paradas.pop_front()
			_proxima()
			Visuais.animar(_corpo, "andando")
		return
	if _caminho.is_empty():
		return
	var alvo: Vector3 = _caminho[0]
	alvo.y = global_position.y
	var d := alvo - global_position
	if d.length() < 0.08:
		_caminho.pop_front()
		if _caminho.is_empty():
			_chegou_na_parada()
		return
	global_position += d.normalized() * minf(VELOCIDADE * delta, d.length())
	_corpo.rotation.y = atan2(-d.x, -d.z)  # a frente do modelo é o -Z


func _chegou_na_parada() -> void:
	var fala := str(_paradas[0][1]) if not _paradas.is_empty() else ""
	if _paradas.size() <= 1:
		_paradas.clear()
		_julgar()
		return
	if fala != "":
		falar(Dados.t(fala))
	Visuais.animar(_corpo, "parado")
	_espera = 2.6


func falar(texto: String) -> void:
	_balao.text = texto
	_balao.modulate.a = 1.0
	var tw := _balao.create_tween()
	tw.tween_interval(2.4)
	tw.tween_property(_balao, "modulate:a", 0.0, 0.4)


## Problemas: cada sujeira no chão, louça suja acima de 2 na pia e lixo transbordando.
static func avaliar(p_loja: Loja) -> Dictionary:
	var problemas := p_loja.sujeira_no_chao()
	if p_loja.pia != null and is_instance_valid(p_loja.pia):
		problemas += maxi(p_loja.pia.suja - 2, 0)
	var c := DiaEspecial.cfg("fiscal")
	return {"aprovado": problemas == 0, "problemas": problemas, "multa": problemas * float(c.get("multa_por_problema", 25))}


func _julgar() -> void:
	if not veredito.is_empty():
		return
	veredito = Fiscal.avaliar(loja)
	var c := DiaEspecial.cfg("fiscal")
	Jogo.evento_dia["fiscal_veio"] = true
	if bool(veredito["aprovado"]):
		Jogo.reputacao = minf(Jogo.reputacao + float(c.get("rep_aprovado", 0.15)), 5.0)
		Jogo.contar("fiscal_aprovou")
		Progressao.ganhar("fiscal")
		Eventos.avisar(Dados.t("fiscal_aprovado"), "bom")
		Visuais.tocar("medalha")
	else:
		Jogo.dinheiro -= float(veredito["multa"])
		Jogo.registro["multas"] = float(Jogo.registro.get("multas", 0.0)) + float(veredito["multa"])
		Eventos.dinheiro_mudou.emit(Jogo.dinheiro)
		Jogo.penalizar_reputacao(float(c.get("rep_reprovado", 0.1)))
		Eventos.avisar(Dados.t("fiscal_reprovado", {"n": veredito["problemas"], "multa": Dados.reais(float(veredito["multa"]))}), "ruim")
	if is_inside_tree():
		falar(Dados.t("fiscal_fala_limpo" if bool(veredito["aprovado"]) else "fiscal_fala_multa"))
		var tw := create_tween()
		tw.tween_interval(3.0)
		tw.tween_callback(queue_free)
