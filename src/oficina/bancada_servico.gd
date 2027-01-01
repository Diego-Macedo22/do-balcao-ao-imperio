class_name BancadaServico
extends ObjetoLoja
## A bancada de serviço: aqui se fazem as encomendas e se atende quem trouxe alguma coisa pra arrumar ou vender.
## Também é qualquer ESTAÇÃO de um ramo (diagnóstico, prensa de estampa, cadeira de corte...): o móvel diz quem ele é, e os serviços
## com esse nome em `estacao` só existem se ele estiver na loja. `lugares` na peça: [[x, z, altura, giro], ...] de quem espera.

const LUGARES := [-0.55, 0.55]  # x de cada banqueta; o meio fica pra quem trabalha
const PRA_FORA := 0.8  # z da banqueta com gente
const RECOLHIDA := 0.6  # z dela vazia, encostada na bancada
const ALTURA_BANQUETA := 0.466  # topo da almofada (Empty `assento` do modelo)
const RAIO_BANQUETA := 0.19

var _banquetas: Array[Node3D] = []
var _item: Node3D
var _de_quem: Node = null
var _placa: Label3D
var _palco: Node3D  # a vitrine da semana em cima do palco (VitrineTema)
var _palco_de := ""
var _t := 0.0
var _ocupado := false  # tem minijogo no tampo


func estacao() -> String:
	return str(get_meta("dados", {}).get("id", "bancada_servico")) if has_meta("dados") else "bancada_servico"


## Os assentos: os da estação ou as duas banquetas da bancada: [x, z, altura, giro em graus].
func lugares() -> Array:
	var p := Dados.peca(estacao())
	if p.has("lugares"):
		return p["lugares"]
	return LUGARES.map(func(x): return [x, PRA_FORA, ALTURA_BANQUETA, 0.0])


func _tem_banquetas() -> bool:
	return not Dados.peca(estacao()).has("lugares")


func altura_do_lugar(i: int) -> float:
	return float(lugares()[i][2])


func giro_do_lugar(i: int) -> float:
	var l: Array = lugares()[i]
	return deg_to_rad(float(l[3])) if l.size() > 3 else 0.0


func preparar() -> void:
	_placa = MiniJogo.letreiro("", 40)
	_placa.pixel_size = 0.004
	_placa.no_depth_test = false
	_placa.position = Vector3(0, 1.55, 0)
	add_child(_placa)
	for x: float in (LUGARES if _tem_banquetas() else []):  # dentro do desenho: vai junto com a prévia de mover e troca de cor com a bancada
		var b := Visuais.modelo("loja", "banqueta_servico", "esportes", Vector3(0.38, 0.47, 0.38))
		b.name = "Banqueta"
		b.position = Vector3(x, 0, RECOLHIDA)
		visual.add_child(b)
		_banquetas.append(b)
		if has_meta("dados") and (get_meta("dados") as Dictionary).has("acabamento"):
			Acabamentos.aplicar(b, get_meta("dados")["acabamento"])


## A primeira banqueta vaga pra `c` (-1 = nenhuma: ele espera em pé).
func lugar_vago(c: ClienteServico) -> int:
	for i in lugares().size():
		if quem_senta(i) in [null, c] and cabe_banqueta(i):
			return i
	return -1


func quem_senta(i: int) -> ClienteServico:
	for c in loja.clientes:
		if is_instance_valid(c) and c is ClienteServico and c.bancada == self and c.banqueta == i and c.estado == "esperando_servico":
			return c
	return null


func ponto_banqueta(i: int) -> Vector3:
	return to_global(Vector3(lugares()[i][0], 0, lugares()[i][1]))


## Tem chão pra banqueta ali? Encostada noutro móvel ou na parede, ela não aparece.
func cabe_banqueta(i: int) -> bool:
	if not _tem_banquetas():
		return true  # o assento é do próprio móvel
	var p := ponto_banqueta(i)
	for o in loja.pecas:
		if o == self or not is_instance_valid(o) or o.is_queued_for_deletion() or not o.bloqueia or absf(o.global_position.y - p.y) > 1.0:
			continue
		var d: Vector3 = o.to_local(p)
		if absf(d.x) < o.tamanho.x / 2.0 + RAIO_BANQUETA and absf(d.z) < o.tamanho.z / 2.0 + RAIO_BANQUETA:
			return false
	return true


func _arrumar_banquetas(delta: float) -> void:
	for i in _banquetas.size():
		var c := quem_senta(i)
		var fora := c != null and c.global_position.distance_to(ponto_banqueta(i)) < 2.5
		_banquetas[i].position.z = move_toward(_banquetas[i].position.z, PRA_FORA if fora else RECOLHIDA, delta * 0.8)


func _process(delta: float) -> void:
	_arrumar_banquetas(delta)
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.5
	for i in _banquetas.size():
		_banquetas[i].visible = cabe_banqueta(i)
	var c := esperando()
	if c != _de_quem and not _ocupado:  # quem chega no meio de um serviço espera pra pôr a coisa dele na mesa
		_mostrar_item(c)
	var meu := estacao()
	if meu == VitrineTema.ESTACAO:
		_mostrar_vitrine()
		return
	if meu == Higiene.ESTACAO:
		Higiene.mostrar(visual)
		_placa.text = "🧼 %d" % Higiene.usados() if Higiene.usados() > 0 else ""
		return
	var faltam := Servicos.encomendas().filter(func(e): return not e["feito"] and Servicos.estacao_de(e["id"]) == meu).size() if not Jogo.demo else 0
	_placa.text = "🔧 !" if c != null else ("📋 %d" % faltam if faltam > 0 else "")


## O palco mostra a vitrine em cartaz; vazio, pede uma.
func _mostrar_vitrine() -> void:
	var v := VitrineTema.atual()
	_placa.text = "🔧 !" if v.is_empty() and not _ocupado else ""
	var chave := str(v)
	if chave == _palco_de or _ocupado:
		return
	_palco_de = chave
	if _palco != null:
		_palco.queue_free()
		_palco = null
	if not v.is_empty():
		_palco = VitrineTema.desenho(v)
		add_child(_palco)


## O primeiro da fila de serviço que já chegou na bancada.
func esperando() -> ClienteServico:
	for c in loja.clientes:
		if is_instance_valid(c) and c is ClienteServico and c.bancada == self and c.estado == "esperando_servico" and c.chegou() and not c.reservado:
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
	if _palco != null:
		_palco.visible = not sim


func ocupada() -> bool:
	return _ocupado


func acao(j: Jogador) -> String:
	if not j.mao_vazia():
		return ""
	if esperando() != null:
		return Dados.t("of_acao_atender")
	return Dados.t("of_acao_bancada") if estacao() == "bancada_servico" else Dados.t("of_acao_estacao", {"nome": Dados.t("obj_" + estacao())})


func interagir(j: Jogador) -> void:
	if j.mao_vazia():
		if estacao() == Robotica.ESTACAO and esperando() == null:
			var t := TelaRobotica.new()
			t.loja = loja
			t.bancada = self
			loja.abrir_tela(t)
			return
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
