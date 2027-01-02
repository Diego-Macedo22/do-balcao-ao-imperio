class_name Aspirador
extends Node
## O aspirador na mão do jogador: liga e desliga no botão de ação e, ligado, puxa a sujeira seca que passar perto da boca enquanto o
## jogador anda. Mancha e encardido não saem (isso é do esfregão), e o copo enche: esvazia na lixeira. Só funciona na mão de alguém:
## quem limpa é o jogador ou o zelador, nunca o aparelho sozinho.

const CABE := 6  # sujeiras até encher o copo
const ALCANCE := 0.9  # m em volta da boca
const TEMPO := 0.35  # s em cima de cada sujeira

var j: Jogador
var item: Dictionary  # o que está na mão: {"tipo": "aspirador", "po": n}
var ligado := false
var _som: AudioStreamPlayer
var _modelo: Node3D
var _t := 0.0


static func criar(p_j: Jogador, p_item: Dictionary, modelo: Node3D) -> Aspirador:
	var a := Aspirador.new()
	a.name = "Aspirador"
	a.j = p_j
	a.item = p_item
	a._modelo = modelo
	return a


func _ready() -> void:
	_som = Som.criar_laco("moto_vento", "Som_aspirador")
	_som.pitch_scale = 1.5
	add_child(_som)
	mostrar_po(_modelo, po())


static func do_jogador(quem: Jogador) -> Aspirador:
	if quem == null or not quem.segura("aspirador") or not is_instance_valid(quem.ferramenta_mao):
		return null
	return quem.ferramenta_mao.get_node_or_null("Aspirador") as Aspirador


func po() -> int:
	return int(item.get("po", 0))


static func capacidade() -> int:
	return CABE * 2 if Ferramentas.tem("aspirador_pro") else CABE


func cheio() -> bool:
	return po() >= capacidade()


## O texto do botão de ação quando não há nada na mira.
func acao() -> String:
	if cheio():
		return "!" + Dados.t("asp_cheio")
	return Dados.t("asp_desligar" if ligado else "asp_ligar") + ("" if po() == 0 else "  %d/%d" % [po(), capacidade()])


func alternar() -> void:
	ligar(not ligado)


func ligar(sim: bool) -> void:
	if sim and cheio():
		Visuais.tocar("encaixe_torto", -6.0)
		Eventos.avisar(Dados.t("asp_cheio"), "ruim")
		sim = false
	if sim == ligado:
		return
	ligado = sim
	if sim and not _som.playing:
		_som.play()
	Visuais.tocar("pegar", -8.0)
	Eventos.mao_mudou.emit()


## Onde a boca encosta no chão: um passo à frente de quem segura.
func boca() -> Vector3:
	return j.global_position - j.global_basis.z * 1.0


func _process(delta: float) -> void:
	_som.volume_db = move_toward(_som.volume_db, -9.0 if ligado else Som.MUDO, delta * 160.0)
	if not ligado and _som.playing and _som.volume_db <= Som.MUDO + 1.0:
		_som.stop()
	if not ligado or not is_instance_valid(j) or j.loja == null:
		return
	if j.bloqueado or j.moto != null:
		ligar(false)
		return
	_t += delta
	if not Acesso.calma:
		_modelo.position.y = sin(_t * 70.0) * 0.0012  # o motor treme de leve
	var onde := boca()
	var alcance := ALCANCE * 1.5 if Ferramentas.tem("aspirador_pro") else ALCANCE
	for s: Sujeira in j.loja.sujeiras.duplicate():
		if not is_instance_valid(s) or s.eh_mancha():
			continue
		var d := s.global_position - onde
		if absf(d.y) > 0.6 or Vector2(d.x, d.z).length() > alcance:
			continue
		if s.sugar(delta / TEMPO, onde):
			item["po"] = po() + 1
			mostrar_po(_modelo, po())
			j.loja.sujeira_limpa(s, j, "aspirada")
			Eventos.mao_mudou.emit()
			if cheio():
				ligar(false)
				Visuais.tocar("encaixe_torto", -6.0)
				Eventos.avisar(Dados.t("asp_encheu"), "info")
				return


## Esvazia o copo na lixeira. Devolve quanto tinha.
func esvaziar() -> int:
	var n := po()
	item["po"] = 0
	ligar(false)
	mostrar_po(_modelo, 0)
	Eventos.mao_mudou.emit()
	return n


## O pó cresce no copo transparente.
static func mostrar_po(modelo: Node3D, n: int) -> void:
	var p := Ferramentas.peca(modelo, "po")
	if p != null:
		p.visible = n > 0
		p.scale = Vector3(1.0, maxf(1.25 * n / capacidade(), 0.01), 1.0)


## A boca fica rente ao chão quando o cabo inclina `graus`.
static func deitar(modelo: Node3D, graus: float) -> void:
	var c := Ferramentas.peca(modelo, "cabeca")
	if c != null:
		c.rotation.x = deg_to_rad(graus)
