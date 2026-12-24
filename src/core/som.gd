class_name Som
extends RefCounted
## Mesa de som do jogo: canais com volume próprio (salvo no aparelho) e as regras de repetição.
## Quem toca é o Visuais (tocar, tocar_em, tocar_arquivo); aqui ficam as decisões. Padrão em DIRECAO_ARTE.md,
## seção 6; o que é cada som e as medidas, em AUDIO.md; de onde eles saem, em fontes_audio/.
##
## Pra tela de opções: Som.CANAIS, Som.volume(canal), Som.definir_volume(canal, 0..1). "Geral" vale pra todos.

const CANAIS := ["Geral", "Efeitos", "Ambiente", "Interface", "Vozes"]
const MUDO := -60.0  # dB: daqui pra baixo o som em laço para de verdade
const DE_INTERFACE := ["pop_ui", "erro_pedido", "estrela_charme", "medalha", "comemoracao", "contratou", "nivel_subiu",
	"transicao_dia", "mapa_abrir", "caixa_dinheiro", "camera_troca", "obra_confirma", "obra_cancela", "moveis_ocupado"]
## Som afinado (ou de máquina) não muda de tom: sairia da escala. O resto varia ±5%.
const TOM_FIXO := ["sino_entrada", "cliente_saindo", "sino_bancada", "apito_pronto", "brilho", "pc_liga", "pc_desliga", "pedido_entregue", "sino_moto",
	"apito_fiscal", "motor", "buzina", "liquidificador", "limpou", "lampada_acende",
	"moto_motor", "moto_lenta", "moto_ligar", "encaixe_perfeito", "encaixe_bom", "tira_no_ponto", "macarico"]
## Tempo mínimo entre dois disparos do mesmo som (milissegundos). O geral só evita o dobro no mesmo instante.
const TRAVA_MS := {"sino_entrada": 700, "cliente_saindo": 700, "chapa_chiando": 120, "moedas": 120, "passos": 140,
	"cadeira_arrastando": 150, "apito_pronto": 250, "esfregar": 300, "limpou": 150, "lampada_acende": 500,
	"moto_freada": 500, "moto_ligar": 900, "colher_mexe": 200, "concha_serve": 600, "sal_polvilha": 120, "sacode_tigela": 120,
	"bisnaga_aperta": 250, "carretilha_corte": 120, "moveis_ocupado": 250,
	"macarico": 400, "wok_chia": 400, "wok_salto": 300, "escorre_massa": 500, "espalha_arroz": 200, "espalha_goma": 250,
	"espalha_crepe": 300, "esteira": 250, "molda_massa": 200, "empana": 250, "rala_queijo": 250, "caramelo_quebra": 100, "dobra_massa": 200}
const TRAVA_PADRAO_MS := 60
const PASTA := "res://assets/audio/sfx/"

static var arquivo := "user://som.cfg"  # os testes trocam
static var _volumes: Dictionary = {}  # canal -> 0..1
static var _caminhos: Dictionary = {}  # id -> caminhos das variações
static var _ultima: Dictionary = {}  # id -> última variação sorteada
static var _quando: Dictionary = {}  # id -> instante (ms) do último disparo
static var _prontos: Dictionary = {}  # caminho -> AudioStream já carregado (não lê o disco a cada passo)


# --- Canais e volumes ---------------------------------------------------------------------------

## Garante os canais (default_bus_layout.tres já traz) e aplica os volumes salvos.
static func preparar() -> void:
	for canal in CANAIS:
		if canal != "Geral" and AudioServer.get_bus_index(canal) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, canal)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	var cfg := ConfigFile.new()
	cfg.load(arquivo)
	for canal in CANAIS:
		definir_volume(canal, float(cfg.get_value("volume", canal, 1.0)), false)


static func volume(canal: String) -> float:
	return float(_volumes.get(canal, 1.0))


static func definir_volume(canal: String, v: float, salvar := true) -> void:
	var i := AudioServer.get_bus_index("Master" if canal == "Geral" else canal)
	if i < 0 or not canal in CANAIS:
		return
	v = clampf(v, 0.0, 1.0)
	_volumes[canal] = v
	AudioServer.set_bus_mute(i, v <= 0.001)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(v, 0.001)))
	if salvar:
		var cfg := ConfigFile.new()
		cfg.load(arquivo)
		cfg.set_value("volume", canal, v)
		cfg.save(arquivo)


## Canal de um som pelo nome.
static func canal_de(id: String) -> String:
	if id in DE_INTERFACE:
		return "Interface"
	if id.begins_with("resmungo_"):
		return "Vozes"
	if id.begins_with("salao_") or id.begins_with("rua_"):
		return "Ambiente"
	return "Efeitos"


# --- Variações, tom e trava -----------------------------------------------------------------------

## Arquivos de um som: `id_1`, `id_2`... se existirem, senão o `id` sozinho (.wav, .ogg ou .mp3).
static func variacoes(id: String) -> Array:
	if not _caminhos.has(id):
		var lista := []
		for i in range(1, 10):
			var c := _achar("%s_%d" % [id, i])
			if c == "":
				break
			lista.append(c)
		if lista.is_empty() and _achar(id) != "":
			lista.append(_achar(id))
		_caminhos[id] = lista
	return _caminhos[id]


static func _achar(nome: String) -> String:
	for ext in [".wav", ".ogg", ".mp3"]:
		if ResourceLoader.exists(PASTA + nome + ext):
			return PASTA + nome + ext
	return ""


## Sorteia uma variação diferente da última. "" se o som não existe.
static func sortear(id: String) -> String:
	var lista := variacoes(id)
	if lista.is_empty():
		return ""
	var i := randi() % lista.size()
	if lista.size() > 1 and i == int(_ultima.get(id, -1)):
		i = (i + 1 + randi() % (lista.size() - 1)) % lista.size()
	_ultima[id] = i
	return lista[i]


## Som carregado (fica guardado: tocar de novo não lê o disco).
static func abrir(c: String) -> AudioStream:
	if not _prontos.has(c):
		_prontos[c] = load(c)
	return _prontos[c]


## Uma variação já carregada, pra quem tem o próprio player. null se o som não existe.
static func som(id: String) -> AudioStream:
	var c := sortear(id)
	return abrir(c) if c != "" else null


## Pode tocar agora? Segura o mesmo som disparado de novo em poucos milissegundos (vira um estouro só).
static func liberado(id: String) -> bool:
	var agora := Time.get_ticks_msec()
	if agora - int(_quando.get(id, -100000)) < int(TRAVA_MS.get(id, TRAVA_PADRAO_MS)):
		return false
	_quando[id] = agora
	return true


## Pequena variação de tom de ação física (±5%); som musical fica no tom.
static func tom(id: String) -> float:
	return 1.0 if id in TOM_FIXO or id in DE_INTERFACE else randf_range(0.95, 1.05)


# --- Som em laço ------------------------------------------------------------------------------------

## Leva um player em laço até o volume `alvo`, sem degrau. Começa quando precisa e para quando fica mudo
## (AudioStreamPlayer ou 3D). Chamar todo quadro não reinicia nada.
static func levar(p: Node, alvo: float, delta: float, por_segundo := 20.0) -> void:
	p.volume_db = move_toward(maxf(p.volume_db, MUDO), maxf(alvo, MUDO), delta * por_segundo)
	if p.volume_db <= MUDO:
		if p.playing:
			p.stop()
	elif not p.playing and p.stream != null and p.is_inside_tree():
		p.play()


## Player de laço pronto pra `levar`: começa mudo, no canal certo.
static func criar_laco(id: String, nome: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.name = nome
	p.stream = som(id)
	p.bus = canal_de(id)
	p.volume_db = MUDO
	return p
