class_name VanCorreio
extends StaticBody3D
## O carro da firma na beira da calçada. Recebe pacote solto (vai pela rota do carimbo) e malote (vai pela rota da gaiola), na mão ou
## arremessado. "Despachar" manda ele rodar as rotas: some na esquina e volta vazio. Pela porta da cabine, o jogador mesmo dirige
## (CaminhaoJogador): enquanto isso este aqui fica guardado, e volta quando o caminhão volta pra vaga.

const VAGA := Vector3(5.6, 0, 14.55)
const VAI := 34.0
const VEM := -30.0
const VEL := 8.5

var loja: Node
var arrumada := ""  # nota da carga arrumada à mão ("" = foi jogada lá dentro)
var estado := "parada"  # parada, saindo, fora, voltando, dirigida
var caminhao: CaminhaoJogador  # com o jogador, na rua
var _modelo := ""
var _visual: Node3D  # corpo, rodas e carga: o que voa quando leva uma vassourada
var _corpo: CorpoCarga
var _placa: Label3D
var _forma: CollisionShape3D
var _t := 0.0
var _confere := 0.0
var _viu := "?"
var _motor: AudioStreamPlayer3D


func _ready() -> void:
	name = "VanCorreio"
	collision_layer = 1 | 2
	collision_mask = 0
	position = Vector3(VAGA.x, loja.altura_rua(), VAGA.z)
	_forma = CollisionShape3D.new()
	_forma.shape = BoxShape3D.new()
	add_child(_forma)
	_visual = Node3D.new()
	add_child(_visual)
	_placa = MiniJogo.letreiro("", 44)
	_placa.pixel_size = 0.004
	_placa.no_depth_test = false
	_placa.visibility_range_end = 16.0
	add_child(_placa)
	_motor = AudioStreamPlayer3D.new()
	_motor.stream = SonsGerados.som("motor")
	_motor.unit_size = 5.0
	_motor.volume_db = -7.0
	_motor.bus = "Efeitos"
	add_child(_motor)
	add_to_group(Arremessaveis.ALVO)
	_montar()


func _montar() -> void:
	_modelo = str(Correio.veiculo()["id"])
	if is_instance_valid(_corpo):
		_corpo.queue_free()
	_corpo = CorpoCarga.criar(str(Correio.veiculo()["modelo"]))
	_visual.add_child(_corpo)
	var t := _corpo.medida()
	(_forma.shape as BoxShape3D).size = Vector3(t.x, t.y - 0.2, t.z - 0.1)
	_forma.position.y = t.y / 2.0 + 0.1
	_placa.position = Vector3(-0.3, t.y + 0.42, 0)
	_viu = "?"


func parada() -> bool:
	return estado == "parada" and not has_meta("voando")


func novo_dia() -> void:
	if is_instance_valid(caminhao):
		caminhao.estacionar()
		caminhao.queue_free()
	caminhao = null
	estado = "parada"
	arrumada = ""
	position = Vector3(VAGA.x, loja.altura_rua(), VAGA.z)
	visible = true
	_forma.disabled = false
	_motor.stop()
	_viu = "?"


func _process(delta: float) -> void:
	match estado:
		"parada":
			_confere -= delta
			if _confere <= 0.0:
				_confere = 0.4
				_atualizar()
		"saindo":
			_rodar(VEL * minf(_t + 0.2, 1.0), delta)
			_t += delta
			if position.x > VAI:
				estado = "fora"
				visible = false
				_motor.stop()
				_t = float(Correio.veiculo()["volta"]) * ({"perfeito": Correio.num("volta_ordem", 0.7), "bom": 0.85}.get(arrumada, 1.0) as float)
		"fora":
			_t -= delta
			if _t <= 0.0:
				estado = "voltando"
				visible = true
				position.x = VEM
				_motor.play()
		"voltando":
			_rodar(clampf((VAGA.x - position.x) * 1.4, 0.5, VEL), delta)
			if position.x >= VAGA.x - 0.03:
				novo_dia()
				Visuais.tocar_em("moto_freada", global_position, -10.0)


func _rodar(v: float, delta: float) -> void:
	position.x += v * delta
	_corpo.position.y = sin(position.x * 3.0) * 0.012
	_corpo.rodar(v * delta)


func _atualizar() -> void:
	if str(Correio.estado()["veiculo"]) != _modelo:
		_montar()
	# as portas abrem pra quem chega perto da traseira
	var j: Jogador = loja.jogador
	_corpo.abrir(1.0 if j != null and is_instance_valid(j) and j.is_inside_tree() and j.global_position.distance_to(to_global(Vector3(float(_corpo.ficha()["bau"][0]), 0, 0))) < 4.2 else 0.0)
	var lista := Correio.em("van")
	_corpo.mostrar(lista)
	var sinal := str(lista.size()) + _modelo
	if sinal == _viu:
		return
	_viu = sinal
	_placa.text = "📦 %d/%d" % [lista.size(), int(Correio.veiculo()["cabe"])] + ("  ·  %d/%d kg" % [roundi(Correio.peso_na_van()), int(Correio.veiculo().get("kg", 60))] if not lista.is_empty() else "")


# --- Na mão ---------------------------------------------------------------------------------------

func acao(j: Jogador) -> String:
	if not parada():
		return ""
	if j.mao_vazia() and _na_cabine(j):
		return Dados.t("vol_acao_dirigir")
	if j.segura("volume"):
		return Dados.t("vol_acao_carregar") if Volume.cabe(Correio.pacote(j.segurando["id"])) else "!" + Dados.t("vol_nao_cabe_junto")
	if j.segura("pacote"):
		if str(Correio.pacote(j.segurando["id"]).get("etapa", "")) != "pronto":
			return "!" + Dados.t("cor_nao_pronto")
		return Dados.t("cor_acao_carregar") if Correio.ha_lugar(Correio.pacote(j.segurando["id"])) else "!" + Dados.t("cor_van_cheia")
	if j.segura("malote"):
		return Dados.t("cor_acao_carregar_malote", {"d": Correio.nome_destino(j.segurando["destino"])}) if Correio.cabe_na_van() > 0 else "!" + Dados.t("cor_van_cheia")
	if j.mao_vazia():
		if Correio.na_van() == 0:
			return "!" + Dados.t("cor_van_vazia")
		return Dados.t("cor_acao_despachar", {"n": Correio.na_van(), "v": Dados.reais(Correio.combustivel())})
	return ""


func interagir(j: Jogador) -> void:
	var a := acao(j)
	if a == "" or a.begins_with("!"):
		return
	if j.segura("pacote") or j.segura("malote") or j.segura("volume"):
		carregar(j.esvaziar_mao())
	elif _na_cabine(j):
		dirigir(j)
	elif Correio.na_van() >= 4 and Correio.liberado("carga") or not Volume.na_van().is_empty():  # carga de verdade: dá pra escolher o que vai e arrumar antes
		loja.preparar_despacho(self)
	else:
		sair()


## Do lado da porta do motorista ou do carona?
func _na_cabine(j: Jogador) -> bool:
	var q := to_local(j.global_position)
	return q.x > float(_corpo.ficha()["bau"][1]) - 0.1 and q.x < _corpo.medida().x / 2.0 + 1.6 and absf(q.z) < 2.6


## O jogador assume o volante: o carro parado dá lugar ao que anda, com a mesma carga.
func dirigir(j: Jogador) -> void:
	caminhao = CaminhaoJogador.criar(loja, _corpo.modelo)
	loja.add_child(caminhao)
	caminhao.global_transform = Transform3D(Basis(Vector3.UP, -PI / 2.0), global_position)
	caminhao.assentar()
	estado = "dirigida"
	visible = false
	_forma.set_deferred("disabled", true)
	loja.entrega_local.comecar(caminhao, arrumada)
	caminhao.largou.connect(_largou)
	caminhao.subir(j)


## Largou o caminhão perto da vaga: ele volta a ser o carro da firma, com o que sobrou dentro.
func _largou() -> void:
	if not is_instance_valid(caminhao) or caminhao.global_position.distance_to(Vector3(VAGA.x, caminhao.global_position.y, VAGA.z)) > 6.5:
		return
	var nota := arrumada
	var c := caminhao
	caminhao = null
	c.queue_free()
	novo_dia()
	arrumada = nota if Correio.na_van() > 0 else ""
	loja.entrega_local.refazer()
	Eventos.avisar(Dados.t("vol_guardou"), "bom")


## Põe na van o que veio na mão (de quem for).
func carregar(item: Dictionary) -> void:
	arrumada = ""
	if str(item["tipo"]) == "volume":
		var p := Correio.pacote(item["id"])
		p.erase("casa")
		loja.entrega_local.enderecar(p)
		Correio.por(p, "van", str(p["selo"]))
		Visuais.tocar_em("caixa_batendo", global_position, 0.0, 0.55)
	elif str(item["tipo"]) == "pacote":
		var p := Correio.pacote(item["id"])
		Correio.por(p, "van", str(p["selo"]))
	else:
		for id in item["ids"]:
			var p := Correio.pacote(id)
			if p.is_empty():
				continue
			if Correio.ha_lugar(p):
				Correio.por(p, "van", str(item["destino"]))
			else:
				Correio.por(p, "gaiola", str(item["destino"]))
	Visuais.tocar_em("caixa_batendo", global_position, -4.0, 0.9)
	Efeitos.pulinho(_corpo, 0.04)
	_atualizar()


func sair() -> int:
	if not parada() or Correio.na_van() == 0:
		return 0
	var n := Correio.despachar(arrumada == "perfeito")
	loja.van_saiu(n)
	estado = "saindo"
	_t = 0.0
	_corpo.mostrar([])
	_corpo.abrir(0.0)
	_placa.text = ""
	_forma.set_deferred("disabled", true)
	_motor.play()
	Visuais.tocar_em("buzina", global_position, -10.0, 1.2)
	return n


## Vassourada: sobe, vira estrelinha e volta de paraquedas pra vaga. A carga vai junto e chega inteira (ninguém sabe explicar).
func voar(f: Vector3, l: Dictionary) -> void:
	_placa.visible = false
	_forma.set_deferred("disabled", true)
	VooVeiculo.e_volta(loja, self, _visual, f, l, func():
		_placa.visible = true
		_forma.set_deferred("disabled", false))


func aceita_arremesso(item: Dictionary) -> bool:
	if not parada() or item.get("tipo") != "pacote":
		return false
	var p := Correio.pacote(item.get("id", 0))
	return p.get("etapa") == "pronto" and Correio.ha_lugar(p)


func ponto_de_encaixe(_item: Dictionary) -> Vector3:
	return to_global(Vector3(-1.3, 0.9, 0))


func receber_arremesso(item: Dictionary, _quem: Node) -> bool:
	if not aceita_arremesso(item):
		return false
	carregar(item)
	return true
