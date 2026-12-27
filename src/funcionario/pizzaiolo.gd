class_name Pizzaiolo
extends RefCounted
## O cozinheiro fazendo pizza: abre a massa e monta na bancada, leva na pá pro forno, tira no ponto, põe orégano, passa a
## carretilha no número de pedaços que pediram e entrega na janela. Usa a bancada e o forno de verdade, os mesmos do
## jogador, com a reserva de PostosTrabalho (duas bancadas ou dois fornos: cada um no seu).
## Funcionario chama `passo` a cada quadro em que está parado; daqui ele manda andar com `_ir`.

const NA_MAO := Vector3(0, 0.78, -0.42)

var f: Funcionario
var fase := "montar"  # montar, levar, assando, lixo, finalizar
var bancada: BancadaPizza
var forno: FornoPizza
var entrada: Dictionary = {}  # a pizza dele no forno (uma de FornoPizza.pizzas)
var na_mao: Dictionary = {}
var _fila: Array = []  # ingredientes na ordem de montar
var _i := 0
var _chegou := false
var _espera := 0.0
var _cortes: Array = []
var _no_mao: Node3D
var _torto := false


func _init(p_f: Funcionario) -> void:
	f = p_f
	var quer: Array = f.cliente.pedido.esperado(Dados.ramo(Jogo.ramo))
	for ing: String in PizzaVisual.BASE:
		if quer.has(ing):
			_fila.append(ing)
	for ing: String in quer:
		if not PizzaVisual.BASE.has(ing):
			_fila.append(ing)
	_aproveitar_sobra()


## A loja tem onde fazer pizza?
static func tem_onde(loja: Loja) -> bool:
	return not PostosTrabalho.de(loja, "bancada_pizza").is_empty() and not PostosTrabalho.de(loja, "forno_pizza").is_empty()


func passo(delta: float) -> void:
	if _espera > 0.0:
		_espera -= delta
		return
	f.aguarda = ""
	match fase:
		"montar": _montar()
		"levar": _levar()
		"assando": _vigiar()
		"lixo": _jogar_fora()
		"finalizar": _finalizar()


## Vai até a peça; true quando já está lá.
func _la_em(o: ObjetoLoja) -> bool:
	if not _chegou:
		f._ir(f._ponto_de(o), func(): _chegou = true)
	return _chegou


## A bancada reservada pra ele e livre agora (sem a pizza nem a tela do jogador); null = espera.
func _minha_bancada() -> BancadaPizza:
	var b := f._posto("bancada_pizza") as BancadaPizza
	if b != bancada:  # trocou (a outra foi vendida): anda até ela
		_soltar_bancada()
		bancada = b
		_chegou = false
	if b == null or not _la_em(b):
		return null
	if b.cozinheiro != f:
		if not b.livre_pra(f):
			return null
		b.cozinheiro = f
	return b


func _montar() -> void:
	var b := _minha_bancada()
	if b == null or b.animando:
		return
	if _i == 0 and not b.pizza.is_empty():
		b.descartar()
	if _i < _fila.size():
		var ing: String = _fila[_i]
		if not Jogo.tem_na_estacao(ing):
			f._esperar_ingrediente(ing)
			_espera = 1.0
			return
		f._faltou = ""
		if ing in BancadaPizza.MIRAVEIS and f._erra():
			b.proximo_desvio = Vector2.from_angle(f._rng.randf() * TAU) * f._rng.randf_range(0.03, 0.07)
		if ing == "massa" and is_instance_valid(f.cliente) and f.cliente.pedido != null:
			var seu := b.tamanho_massa  # o tamanho que o jogador deixou escolhido continua o dele
			b.tamanho_massa = f.cliente.pedido.tamanho if f.cliente.pedido.tamanho != "" else "m"
			b.escolher(ing)
			b.tamanho_massa = seu
		else:
			b.escolher(ing)
		_i += 1
		_espera = float(f.funcao_dados.get("tempo_passo_pizza", 1.3)) * f._mult_oficio("preparo") * float(f.loja.fluxo.get("mult", 1.0))
		return
	_pegar(b.para_a_pa())
	_soltar_bancada()
	_ir_pra("levar")


func _levar() -> void:
	var novo := f._posto("forno_pizza") as FornoPizza
	if novo != forno:
		forno = novo
		_chegou = false
	if forno == null or not _la_em(forno) or forno.lugar_livre() < 0:
		return
	forno.colocar(na_mao)
	entrada = forno.pizzas[-1]
	entrada["dono"] = f
	_soltar_mao()
	_torto = f._erra()  # distraído: demora pra lembrar dela
	_ir_pra("assando", true)


func _vigiar() -> void:
	if not PostosTrabalho.serve(forno) or not forno.pizzas.has(entrada):  # venderam o forno com ela dentro
		_do_comeco()
		return
	if forno.ponto(entrada) == "cru" or entrada["entrando"]:
		return
	if _torto:
		_torto = false
		_espera = f._rng.randf_range(4.0, 12.0)
		return
	if not _la_em(forno):
		return
	var item := forno.tirar(entrada)
	entrada = {}
	forno = null
	f.postos.erase("forno_pizza")
	_pegar(item)
	if str(item["ponto"]) == "queimado":
		Eventos.avisar(Dados.t("aviso_funcionario_queimou_pizza", {"nome": f.nome()}), "ruim")
		_ir_pra("lixo")
	else:
		_ir_pra("finalizar")


func _jogar_fora() -> void:
	if not _la_em(f.loja.lixeira):
		return
	f.loja.lixeira.jogar_fora()
	_do_comeco()


func _finalizar() -> void:
	var b := _minha_bancada()
	if b == null or b.animando:
		return
	if not na_mao.is_empty():
		b.receber(na_mao)
		_soltar_mao()
		var n: int = f.cliente.pedido.pedacos if f.cliente.pedido.pedacos > 0 else 8
		_cortes = CortePizza.iguais(n, f._rng.randf() * PI)
		if f._erra():  # mão tremeu: um corte sai torto
			var c: Array = _cortes[-1]
			_cortes[-1] = [c[0] * 0.8, c[1] + 0.3 * signf(0.5 - float(c[1])), c[2], c[3]]
		_espera = 0.5
		return
	if b.pode_oregano():
		b.por_oregano()
		_espera = 0.7
		return
	if not _cortes.is_empty():
		b.cortar(_cortes.pop_front())
		Visuais.tocar("carretilha_corte", -6.0)
		_espera = 0.45 * f._mult_oficio("velocidade")
		return
	var bebida := b.bebida  # copo que o jogador deixou ali não é desse pedido
	b.por_bebida("")
	var lanche := b.servir()
	b.por_bebida(bebida)
	_soltar_bancada()
	lanche["numero"] = f.cliente.numero
	lanche["gorjeta_mult"] = float(f.trait_dados.get("gorjeta_mult", 1.0)) * Carreira.mult_gorjeta(f.dados)
	f._prato = lanche  # daqui a entrega é a mesma dos pratos do chef
	f._pizza = null


func _ir_pra(nova: String, ja_estou := false) -> void:
	fase = nova
	_chegou = ja_estou


func _do_comeco() -> void:
	_soltar_mao()
	entrada = {}
	forno = null
	f.postos.erase("forno_pizza")
	_i = 0
	_ir_pra("montar")


func _soltar_bancada() -> void:
	if is_instance_valid(bancada) and bancada.cozinheiro == f:
		bancada.cozinheiro = null
	bancada = null
	f.postos.erase("bancada_pizza")


## A pizza na pá, na frente dele.
func _pegar(item: Dictionary) -> void:
	na_mao = item
	_no_mao = Node3D.new()
	_no_mao.add_child(FornoPizza.pa())
	_no_mao.add_child(PizzaVisual.criar(item, str(item.get("ponto", "cru"))))
	_no_mao.position = NA_MAO
	_no_mao.rotation.y = PI
	f.add_child(_no_mao)


func _soltar_mao() -> void:
	na_mao = {}
	if is_instance_valid(_no_mao):
		_no_mao.queue_free()
	_no_mao = null


## Largou o pedido (freguês foi embora, fim do turno, demissão): a do forno fica pra quem precisar de uma igual.
func soltar() -> void:
	_soltar_mao()
	if is_instance_valid(bancada) and bancada.cozinheiro == f:
		bancada.largada()
	_soltar_bancada()
	if not entrada.is_empty():
		entrada["dono"] = null
		entrada["sobra"] = true
	entrada = {}


# --- Sobras no forno ------------------------------------------------------------------------------

## Tem no forno uma largada com a mesma cobertura, que ainda não queimou? É dela que ele cuida.
func _aproveitar_sobra() -> void:
	for o: FornoPizza in PostosTrabalho.de(f.loja, "forno_pizza"):
		for e: Dictionary in o.pizzas:
			if e.get("sobra", false) and o.ponto(e) != "queimado" and _mesma(e["pizza"]["coberturas"]):
				forno = o
				entrada = e
				e["dono"] = f
				e.erase("sobra")
				f.postos["forno_pizza"] = o
				_ir_pra("assando")
				return


func _mesma(coberturas: Array) -> bool:
	var a := coberturas.duplicate()
	var b := _fila.duplicate()
	a.sort()
	b.sort()
	return a == b


## Uma largada que já ficou pronta e ninguém quis: {forno, entrada} ({} = nenhuma). Vai pro lixo, senão ocupa o forno.
static func sobra_pronta(loja: Loja) -> Dictionary:
	for o: FornoPizza in PostosTrabalho.de(loja, "forno_pizza"):
		for e: Dictionary in o.pizzas:
			if e.get("sobra", false) and o.ponto(e) != "cru":
				return {"forno": o, "entrada": e}
	return {}
