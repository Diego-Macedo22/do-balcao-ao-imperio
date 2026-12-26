class_name BancadaServico
extends ObjetoLoja
## A bancada de serviço: aqui se fazem as encomendas e se atende quem trouxe alguma coisa pra arrumar ou vender.

var _item: Node3D
var _de_quem: Node = null
var _placa: Label3D
var _t := 0.0
var _ocupado := false  # tem minijogo no tampo


func preparar() -> void:
	_placa = MiniJogo.letreiro("", 40)
	_placa.pixel_size = 0.004
	_placa.no_depth_test = false
	_placa.position = Vector3(0, 1.55, 0)
	add_child(_placa)


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.5
	var c := esperando()
	if c != _de_quem and not _ocupado:  # quem chega no meio de um serviço espera pra pôr a coisa dele na mesa
		_mostrar_item(c)
	var faltam := Servicos.encomendas().filter(func(e): return not e["feito"]).size() if not Jogo.demo else 0
	_placa.text = "🔧 !" if c != null else ("📋 %d" % faltam if faltam > 0 else "")


## O primeiro da fila de serviço que já chegou na bancada.
func esperando() -> ClienteServico:
	for c in loja.clientes:
		if is_instance_valid(c) and c is ClienteServico and c.estado == "esperando_servico" and c.chegou() and not c.reservado:
			return c
	return null


func _mostrar_item(c: ClienteServico) -> void:
	_de_quem = c
	if _item != null:
		_item.queue_free()
		_item = null
	if c == null:
		return
	_item = desenho_do(str(c.servico))
	_item.position = MiniOficina.CENTRO
	add_child(_item)
	Efeitos.pulinho(_item)


static func desenho_do(id: String) -> Node3D:
	var s := Servicos.servico(id)
	var i: Dictionary = s.get("item", {})
	if i.has("roupa"):
		var n := Node3D.new()
		n.add_child(Tecido.peca_aberta(str(i["roupa"]), Color("#2F6FD6"), Color("#F5F5F5")))
		return n
	if i.has("conjunto"):
		return Forma.ajustar(MontagemOficina.montar(i), float(i.get("largura", 0.36)))
	var c: Array = i.get("cores", ["#D9382E", "#F5F5F5"])
	return Forma.ajustar(Forma.peca(str(i.get("modelo", "caixa_presente")), Color(str(c[0])), Color(str(c[1]))), float(i.get("largura", 0.26)))


## Some com o que está em cima enquanto o minijogo usa o tampo.
func livre(sim: bool) -> void:
	_ocupado = sim
	_t = 0.0  # terminou: a mesa se acerta no próximo quadro
	if _item != null:
		_item.visible = not sim


func acao(j: Jogador) -> String:
	if not j.mao_vazia():
		return ""
	return Dados.t("of_acao_atender") if esperando() != null else Dados.t("of_acao_bancada")


func interagir(j: Jogador) -> void:
	if j.mao_vazia():
		abrir(esperando())


func abrir(c: ClienteServico = null, trabalho: Dictionary = {}) -> TelaOficina:
	var t := TelaOficina.new()
	t.loja = loja
	t.bancada = self
	t.cliente = c
	t.trabalho = trabalho
	if c != null:
		c.reservado = true
	loja.abrir_tela(t)
	return t
