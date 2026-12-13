class_name DinheiroBalcao
extends StaticBody3D
## Notas e moedas que o cliente deixa no balcão depois de receber o lanche. O jogador pega
## (dá pra juntar vários na mão) e leva até a caixa registradora: só lá o dinheiro entra no caixa.

const ESCALA := 1.3  # o modelo da Marin tem 26 cm; um pouco maior pra ler de longe

var loja: Node = null
var valor := 0.0
var gorjeta := 0.0
var idade := 0.0  # segundos no balcão (o funcionário recolhe depois de um tempo)
var _rotulo: Label3D


func preparar(p_loja: Node, p_valor: float, p_gorjeta: float) -> void:
	loja = p_loja
	valor = p_valor
	gorjeta = p_gorjeta
	collision_layer = 2
	collision_mask = 0
	var forma := CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	caixa.size = Vector3(0.4, 0.18, 0.3)
	forma.shape = caixa
	forma.position.y = 0.06
	add_child(forma)
	var v := Visuais.modelo("loja", "dinheiro_balcao", Jogo.ramo, Vector3(0.24, 0.04, 0.12),
		{"cor": Color("#5FA35A")})
	v.scale = Vector3.ONE * ESCALA
	v.rotation.y = randf_range(-0.4, 0.4)
	add_child(v)
	_rotulo = Label3D.new()
	_rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_rotulo.pixel_size = 0.0018
	_rotulo.font_size = 30
	_rotulo.outline_size = 9
	_rotulo.modulate = Tema.SUCESSO
	_rotulo.position = Vector3(0, 0.2, 0)
	_rotulo.text = "R$ " + Dados.reais(total())
	add_child(_rotulo)
	# cai no balcão com um quiquezinho
	v.position.y = 0.25
	var tw := create_tween()
	tw.tween_property(v, "position:y", 0.0, 0.22).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func total() -> float:
	return valor + gorjeta


func _process(delta: float) -> void:
	idade += delta


func acao(j: Jogador) -> String:
	if j.mao_vazia() or j.segura("dinheiro"):
		return Dados.t("acao_pegar_dinheiro", {"valor": Dados.reais(total())})
	return Dados.t("acao_mao_cheia")


func interagir(j: Jogador) -> void:
	if not (j.mao_vazia() or j.segura("dinheiro")):
		return
	var item := {"tipo": "dinheiro", "valor": valor, "gorjeta": gorjeta}
	if j.segura("dinheiro"):
		item["valor"] = float(j.segurando["valor"]) + valor
		item["gorjeta"] = float(j.segurando["gorjeta"]) + gorjeta
	j.segurar(item)
	Visuais.tocar("moedas")
	loja.dinheiro_recolhido(self)
