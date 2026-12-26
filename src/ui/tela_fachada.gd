class_name TelaFachada
extends TelaInicio
## A cara da loja depois de aberta: o mesmo palco do começo, só com a fachada. Vale na hora e não custa nada: é a sua marca.

var loja: Loja


static func abrir(p_loja: Loja) -> TelaFachada:
	var t := TelaFachada.new()
	t.loja = p_loja
	t.ramo = Jogo.ramo
	t.personagem = Jogo.personagem
	t.aparencia = Jogo.aparencia.duplicate(true)
	p_loja.abrir_tela(t)
	return t


func _ready() -> void:
	passo = 2
	super()
	_enquadrar(0.0)  # não vem de passo nenhum: a câmera já nasce no lugar


func mostrar(_n: int) -> void:
	idents[ramo] = Identidade.atual()
	nomes[ramo] = Imperio.nome(Imperio.atual())
	super(2)
	_titulo.text = Dados.t("ident_titulo")
	_pontos.visible = false
	_bt_ir.text = Dados.t("ident_pronto")


func voltar() -> void:
	loja.fechar_tela()


func avancar() -> void:
	Identidade.guardar(Imperio.atual(), idents[ramo])
	Imperio.renomear(Imperio.atual(), nomes[ramo])
	loja.refazer_fachada()
	Visuais.tocar("estrela_charme")
	loja.fechar_tela()
