class_name ColetaPraia
extends StaticBody3D
## O contêiner da prefeitura, do lado de trás do quiosque: é pra cá que vai o saco cheio (da cozinha e da areia). O caminhão
## passa de madrugada e leva tudo. O saco também entra arremessado.

const LUGAR := Vector3(-6.5, 0, -3.0)
const TAM := Vector3(1.25, 0.95, 0.8)
const DE_ONDE := Vector3(-5.1, 0, -2.1)  # até onde a equipe vem; daqui ela arremessa

var loja: LojaQuiosque
var _tampa: Node3D
var _sacos: Array[Node3D] = []


func _init() -> void:
	name = "ColetaPraia"
	collision_layer = 1 | 2
	collision_mask = 0
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = TAM
	cs.shape = b
	cs.position.y = TAM.y / 2.0
	add_child(cs)
	add_to_group(Arremessaveis.ALVO)


func _ready() -> void:
	add_child(ModelosPraia.peca("coleta_praia"))
	_tampa = ModelosPraia.peca("coleta_tampa")
	_tampa.position = Vector3(0, TAM.y - 0.02, -TAM.z / 2.0)
	add_child(_tampa)


func acao(j: Jogador) -> String:
	return Dados.t("acao_jogar_na_coleta") if j.segura("saco_lixo") else ""


func interagir(j: Jogador) -> void:
	if not j.segura("saco_lixo"):
		return
	get_tree().create_timer(j.usar_ferramenta()).timeout.connect(func():
		if j.segura("saco_lixo"):
			j.esvaziar_mao()
			receber_arremesso({"tipo": "saco_lixo"}, j))


func aceita_arremesso(item: Dictionary) -> bool:
	return str(item.get("tipo", "")) == "saco_lixo"


func ponto_de_encaixe(_item: Dictionary) -> Vector3:
	return to_global(Vector3(0, TAM.y + 0.05, 0))


func receber_arremesso(_item: Dictionary, quem: Node) -> bool:
	if quem is Jogador:
		Progressao.ganhar("lixo")
		Eventos.avisar(Dados.t("aviso_saco_na_coleta"), "bom")
	Visuais.tocar_em("lixo", global_position, 1.0)
	if _sacos.size() < 4:
		var s := ModelosPraia.peca("saco_praia")
		s.position = Vector3(-0.36 + 0.24 * _sacos.size(), 0.38 + 0.05 * (_sacos.size() % 2), 0.02)
		add_child(s)
		_sacos.append(s)
	var tw := create_tween()
	tw.tween_property(_tampa, "rotation:x", -1.9, 0.12)
	tw.tween_interval(0.3)
	tw.tween_property(_tampa, "rotation:x", 0.0, 0.3).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	return true


## De madrugada o caminhão levou.
func esvaziar() -> void:
	for s in _sacos:
		s.queue_free()
	_sacos.clear()


## O saco voando da mão de quem limpa até aqui.
func arremesso_da_equipe(de: Vector3) -> void:
	var s := ModelosPraia.peca("saco_praia")
	loja.add_child(s)
	var ate := ponto_de_encaixe({})
	PraiaLimpa.voar(s, de, ate, 0.7, 1.1, func(): receber_arremesso({"tipo": "saco_lixo"}, null))
	Visuais.tocar_em("whoosh", de, -4.0)
