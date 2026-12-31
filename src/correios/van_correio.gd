class_name VanCorreio
extends StaticBody3D
## O carro da firma na beira da calçada. Recebe pacote solto (vai pela rota do carimbo) e malote (vai pela rota da gaiola), na mão ou
## arremessado. "Despachar" manda ele rodar as rotas: some na esquina e volta vazio.

const VAGA := Vector3(5.6, 0, 13.95)
const VAI := 34.0
const VEM := -30.0
const VEL := 8.5

var loja: Node
var arrumada := ""  # nota da carga arrumada à mão ("" = foi jogada lá dentro)
var estado := "parada"  # parada, saindo, fora, voltando
var _modelo := ""
var _visual: Node3D  # corpo, rodas e carga: o que voa quando leva uma vassourada
var _corpo: Node3D
var _rodas: Array = []
var _carga: MeshInstance3D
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
	_carga = MeshInstance3D.new()
	_visual.add_child(_carga)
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
	var v := Correio.veiculo()
	_modelo = str(v["id"])
	if is_instance_valid(_corpo):
		_corpo.queue_free()
	for r in _rodas:
		r.queue_free()
	_rodas = []
	var grande := _modelo == "furgao"
	var c := Visuais.caminho("loja", "furgao_postal" if grande else "van_postal")
	if not ResourceLoader.exists(c):
		c = "res://assets/modelos/loja/correios/%s.glb" % ("furgao_postal" if grande else "van_postal")
	var cru: Node3D = (load(c) as PackedScene).instantiate()
	Visuais.aplicar_vidros(cru)
	for r: Node3D in cru.find_children("roda*", "Node3D", true, false):
		var xf := Visuais._transform_ate(r, cru)
		r.get_parent().remove_child(r)
		r.owner = null
		_visual.add_child(r)
		r.transform = xf
		_rodas.append(r)
	_corpo = MeshInstance3D.new()
	(_corpo as MeshInstance3D).mesh = Visuais._mesclar(cru)["mesh"]
	cru.free()
	_visual.add_child(_corpo)
	var t := Vector3(4.1, 1.5, 1.35) if grande else Vector3(3.3, 1.2, 1.2)
	(_forma.shape as BoxShape3D).size = t
	_forma.position.y = t.y / 2.0 + 0.08
	_placa.position = Vector3(-0.3, t.y + 0.75, 0)
	_viu = "?"


func parada() -> bool:
	return estado == "parada" and not has_meta("voando")


func novo_dia() -> void:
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
	for r in _rodas:
		r.rotate_object_local(Vector3.FORWARD, v * delta / 0.27)


func _atualizar() -> void:
	if str(Correio.estado()["veiculo"]) != _modelo:
		_montar()
	var lista := Correio.em("van")
	var sinal := str(lista.size()) + _modelo
	if sinal == _viu:
		return
	_viu = sinal
	_placa.text = "📦 %d/%d" % [lista.size(), int(Correio.veiculo()["cabe"])] + ("  ·  %d/%d kg" % [roundi(Correio.peso_na_van()), int(Correio.veiculo().get("kg", 60))] if not lista.is_empty() else "")
	var lugares := []
	var recuo := -1.75 if _modelo == "furgao" else -1.38
	for i in mini(lista.size(), 12):
		lugares.append(Transform3D(Basis(Vector3.UP, PI / 2.0 + 0.2 * sin(i * 3.1)).scaled(Vector3.ONE * 0.72),
			Vector3(recuo + (i / 6) * 0.42, 0.55 + (i % 6) / 3 * 0.26, -0.3 + (i % 3) * 0.3)))
	_carga.mesh = Correio.juntar(lista.slice(0, 12), lugares)


# --- Na mão ---------------------------------------------------------------------------------------

func acao(j: Jogador) -> String:
	if not parada():
		return ""
	if j.segura("pacote"):
		if str(Correio.pacote(j.segurando["id"]).get("etapa", "")) != "pronto":
			return "!" + Dados.t("cor_nao_pronto")
		return Dados.t("cor_acao_carregar") if Correio.cabe_na_van() > 0 else "!" + Dados.t("cor_van_cheia")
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
	if j.segura("pacote") or j.segura("malote"):
		carregar(j.esvaziar_mao())
	elif Correio.na_van() >= 4 and Correio.liberado("carga"):  # carga de verdade: dá pra escolher o que vai e arrumar antes
		loja.preparar_despacho(self)
	else:
		sair()


## Põe na van o que veio na mão (de quem for).
func carregar(item: Dictionary) -> void:
	arrumada = ""
	if str(item["tipo"]) == "pacote":
		var p := Correio.pacote(item["id"])
		Correio.por(p, "van", str(p["selo"]))
	else:
		for id in item["ids"]:
			var p := Correio.pacote(id)
			if p.is_empty():
				continue
			if Correio.cabe_na_van() > 0:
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
	_carga.mesh = null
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
	return parada() and Correio.cabe_na_van() > 0 and str(item.get("tipo", "")) == "pacote" and str(Correio.pacote(item.get("id", 0)).get("etapa", "")) == "pronto"


func ponto_de_encaixe(_item: Dictionary) -> Vector3:
	return to_global(Vector3(-1.3, 0.9, 0))


func receber_arremesso(item: Dictionary, _quem: Node) -> bool:
	if not aceita_arremesso(item):
		return false
	carregar(item)
	return true
