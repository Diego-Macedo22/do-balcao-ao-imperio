class_name Fujao
extends Node3D
## Quem sumiu devendo passando de fininho na calçada da loja, torcendo pra ninguém ver. Dá pra alcançar e cobrar ali
## mesmo; se ninguém for, ele passa e pronto (não prende a loja aberta: não é cliente).

const ANDA := 1.35
const CORRE := 3.6
const MEIO := 11.0  # aparece e some a esta distância da porta

var loja: Loja
var id := ""
var pego := false
var _corpo: Node3D
var _balao: Label3D
var _lado := 1.0
var _fala_t := 0.0
var _passou_a_porta := false


static func passar(p_loja: Loja, p_id: String) -> Fujao:
	var f := Fujao.new()
	f.name = "Fujao"
	f.loja = p_loja
	f.id = p_id
	f._lado = [-1.0, 1.0].pick_random()
	p_loja.add_child(f)
	f.global_position = p_loja.nascer + Vector3(-MEIO * f._lado, 0, 0)
	return f


func _ready() -> void:
	_corpo = Visuais.modelo("personagem", str(Bairro.fixo(id).get("modelo", "cliente_normal")), "", Vector3(0.6, 1.6, 0.6))
	add_child(_corpo)
	Perspectiva.marcar(_corpo, Perspectiva.GENTE)
	Visuais.animar(_corpo, "andando")
	_corpo.rotation.y = -PI / 2.0 * _lado
	_balao = Label3D.new()
	_balao.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_balao.pixel_size = 0.004
	_balao.font_size = Tema.tamanho(34)
	_balao.outline_size = 12
	_balao.width = 520
	_balao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_balao.position.y = 2.25
	add_child(_balao)
	_falar(Bairro.fala("fujao"), 6.0)
	PontoToque.criar(self, Vector3(0.9, 1.8, 0.9), Vector3(0, 0.9, 0), _texto, _pegar)


func _falar(t: String, seg: float) -> void:
	_balao.text = t
	_fala_t = seg


func _texto() -> String:
	if pego:
		return ""
	if loja.jogador != null and not loja.jogador.mao_vazia():
		return "!" + Dados.t("acao_mao_cheia").trim_prefix("!")
	return Dados.t("bai_acao_fujao", {"nome": Bairro.nome(id)})


func _pegar(_j: Jogador) -> void:
	if pego or not loja.jogador.mao_vazia():
		return
	pego = true
	var veio := Bairro.pegou_o_fujao(loja, id, global_position)
	Eventos.avisar(Dados.t("bai_aviso_fujao", {"nome": Bairro.nome(id), "valor": Dados.reais(veio)}), "bom")
	_falar(Bairro.fala("fujao_pego"), 5.0)
	Visuais.tocar_em("resmungo_surpreso", global_position + Vector3.UP * 1.5, -2.0)
	Visuais.animar(_corpo, "correndo")


func _process(delta: float) -> void:
	_fala_t -= delta
	if _fala_t <= 0.0:
		_balao.text = ""
	if not pego and not _passou_a_porta and absf(global_position.x - loja.nascer.x) < 3.5:  # bem na frente da loja: a parte difícil
		_passou_a_porta = true
		_falar(Bairro.fala("fujao"), 4.0)
	global_position.x += _lado * (CORRE if pego else ANDA) * delta
	if absf(global_position.x - loja.nascer.x) > MEIO + 0.5 or not Jogo.fase in ["aberta", "fechando"]:
		queue_free()
