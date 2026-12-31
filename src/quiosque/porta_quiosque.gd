class_name PortaQuiosque
extends Porta
## Quiosque não tem porta: é o cavalete ABERTO/FECHADO na areia. Virar a placa abre e encerra o dia (o resto é da Porta).

var _placa: Node3D
var _letras: Array[Label3D] = []


func _desenho_proprio(_opcoes: Dictionary) -> Node3D:
	var raiz := Node3D.new()
	if Visuais.existe("loja", "placa_quiosque", "quiosque"):
		var v := Visuais.modelo("loja", "placa_quiosque", "quiosque", tamanho, {"cru": true})
		raiz.add_child(v)
		_placa = v.find_child("placa", true, false) as Node3D
	if _placa == null:
		_placa = Node3D.new()
		_placa.position.y = 0.62
		raiz.add_child(_placa)
		if raiz.get_child_count() == 1:
			var t := BoxMesh.new()
			t.size = Vector3(0.62, 0.62, 0.05)
			_placa.add_child(LojaQuiosque._parte(t, Color("#E9C98F"), Vector3.ZERO))
			var p := BoxMesh.new()
			p.size = Vector3(0.07, 1.15, 0.07)
			for x in [-0.33, 0.33]:
				raiz.add_child(LojaQuiosque._parte(p, Color("#9C7346"), Vector3(x, 0.575, 0)))
	for i in 2:
		var l := Label3D.new()
		l.font_size = 64
		l.pixel_size = 0.0016
		l.outline_size = 10
		l.position = Vector3(0, 0, 0.05 if i == 0 else -0.05)
		l.rotation.y = PI * i
		_placa.add_child(l)
		_letras.append(l)
	_por(aberta)
	return raiz


func _ready() -> void:
	Dados.idioma_mudou.connect(_escrever)
	_escrever()


## O saco cheio vai pra coleta, não pra areia.
func acao(j: Jogador) -> String:
	return "!" + Dados.t("aviso_saco_praia") if j.segura("saco_lixo") else super(j)


func interagir(j: Jogador) -> void:
	if not j.segura("saco_lixo"):
		super(j)


func arremessar_saco(de: Vector3) -> void:
	loja.jogar_saco(de)


func _escrever() -> void:
	for i in 2:  # frente (vista de quem chega da praia) e verso
		var on := i == 0
		_letras[i].text = Dados.t("placa_aberto" if on else "placa_fechado")
		_letras[i].modulate = Color("#FFF8EE")
		_letras[i].outline_modulate = Color("#1F7F5C") if on else Color("#B23A2E")


func _por(k: float) -> void:
	aberta = k
	if _placa != null:
		_placa.rotation.y = PI * (1.0 - k)


func _mexer(alvo: float, ja: bool) -> void:
	if mexendo():
		_tw.kill()
	_tw = null
	_alvo = alvo
	if ja or is_equal_approx(aberta, alvo):
		_chegou()
		return
	_tw = create_tween()
	_tw.tween_method(_por, aberta, alvo, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tw.tween_callback(_chegou)


func _chegou() -> void:
	_tw = null
	_por(_alvo)
	collision_layer = 1 | 2 | Construcao.CAMADA_MOVEL
	parou.emit()
