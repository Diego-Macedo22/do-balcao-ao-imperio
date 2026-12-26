class_name TutorialVarejo
extends Tutorial
## Os primeiros passos na loja de prateleira. Quem escolheu "montar do zero" começa escolhendo os móveis e a primeira leva de
## produtos (que chega na hora e já vai pra prateleira); quem pegou a loja pronta vai direto pro atendimento.

const MONTAR := ["v_moveis", "v_comprar", "v_abrir", "v_vender", "v_bancada", "v_computador", "fim"]
const PRONTA := ["andar", "v_abrir", "v_vender", "v_bancada", "v_computador", "fim"]
const MOVEIS := 3  # quantos expositores até valer
const PECAS := 12  # quanta mercadoria exposta até valer


func _init() -> void:
	passos = MONTAR if abrindo() else PRONTA
	icones = {"andar": "camera_primeira", "v_moveis": "grupo_moveis", "v_comprar": "app_fornecedores", "v_abrir": "relogio", "v_vender": "moeda",
		"v_bancada": "acao_mexer", "v_computador": "interface", "fim": "estrela"}


static func abrindo() -> bool:
	return bool(Jogo.extra("preparo").get("abrindo", false))


static func expostas() -> int:
	var n := 0
	for e: Dictionary in Mercadoria.expositores():
		for v: Dictionary in Mercadoria.vagas(e):
			n += Mercadoria.na_vaga(v)
	return n


func _feito(id: String) -> bool:
	match id:
		"v_moveis": return Mercadoria.expositores().size() >= MOVEIS and loja.modo_obra == null
		"v_comprar": return expostas() >= PECAS
		"v_abrir": return Jogo.fase != "fechada"
		"v_vender": return int(Jogo.registro.get("atendidos", 0)) > 0
		"v_bancada": return _abriu_bancada or (loja as LojaVarejo).bancada_servico() == null
		"v_computador": return _abriu_computador
	return super(id)


var _abriu_bancada := false


func _process(delta: float) -> void:
	if loja._tela_aberta is TelaOficina:
		_abriu_bancada = true
	if id_passo() in ["v_moveis", "v_comprar"]:
		_abriu_computador = false  # passear no computador nesta hora não conta pro passo dele
	super(delta)


func _alvo(id: String) -> Variant:
	match id:
		"v_abrir": return _em_cima(loja.porta, 0.6)
		"v_vender": return _em_cima(loja.caixa, 0.6) if loja.caixa != null else null
		"v_bancada": return _em_cima((loja as LojaVarejo).bancada_servico(), 0.3)
		"v_computador": return super("computador")
	return super(id)


func atalho(id: String) -> void:
	match id:
		"v_moveis":
			if loja.abrir_obra():
				loja.modo_obra._catalogo("varejo")
		"v_comprar":
			loja.abrir_computador("fornecedores")


func _comemorar() -> void:
	if passos == MONTAR and passo >= 2 and abrindo():
		Jogo.extra("preparo")["abrindo"] = false  # daqui pra frente o fornecedor tem prazo
	super()


func pular_tutorial() -> void:
	Jogo.extra("preparo").erase("abrindo")
	super()
