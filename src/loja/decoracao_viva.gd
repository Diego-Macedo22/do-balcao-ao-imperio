class_name DecoracaoViva
extends ObjetoLoja
## Decoração que mexe: TV de parede com canais animados (mira e troca de canal), jukebox com a faixa de
## LED trocando de cor e aquário com os peixinhos nadando. Modelos da Marin com os nomes das partes
## ("cru" no catálogo): tela, led_*, peixe*.

const CANAIS := ["futebol", "novela", "jornal"]
const QUADROS := 8  # quadros lado a lado em assets/texturas/tv_<canal>_quadros.png
const TEMPO_QUADRO := 0.22

var canal := 0
var _tipo := ""
var _tempo := 0.0
var _tela: MeshInstance3D
var _mat_tela: StandardMaterial3D
var _leds: Array = []  # [MeshInstance3D, StandardMaterial3D]
var _peixes: Array = []  # [Node3D, posição inicial, fase]


func preparar() -> void:
	_tipo = id_peca
	if visual == null:
		return
	match _tipo:
		"tv_parede":
			_tela = _achar(visual, "tela") as MeshInstance3D
			if _tela != null:
				_mat_tela = StandardMaterial3D.new()
				_mat_tela.uv1_scale = Vector3(1.0 / QUADROS, 1, 1)
				_mat_tela.emission_enabled = true
				_mat_tela.emission_energy_multiplier = 0.55
				_mat_tela.roughness = 0.35
				_tela.material_override = _mat_tela
				_por_canal(int(get_meta("dados", {}).get("canal", 0)) if has_meta("dados") else 0)
		"jukebox":
			for m in visual.find_children("led*", "MeshInstance3D", true, false):
				var mat := StandardMaterial3D.new()
				mat.emission_enabled = true
				mat.emission_energy_multiplier = 1.6
				(m as MeshInstance3D).material_override = mat
				_leds.append([m, mat])
		"aquario":
			var i := 0
			for p in visual.find_children("peixe*", "Node3D", true, false):
				_peixes.append([p, (p as Node3D).position, i * 2.1])
				i += 1
	set_process(_tela != null or not _leds.is_empty() or not _peixes.is_empty())


func _achar(raiz: Node, nome: String) -> Node:
	for n in raiz.find_children("*", "MeshInstance3D", true, false):
		if n.name == nome or n.get_parent().name == nome:
			return n
	return null


func _por_canal(c: int) -> void:
	canal = posmod(c, CANAIS.size())
	if has_meta("dados"):
		(get_meta("dados") as Dictionary)["canal"] = canal  # o canal fica salvo com a peça
	if _mat_tela == null:
		return
	var tex: Texture2D = load("res://assets/texturas/tv_%s_quadros.png" % CANAIS[canal])
	_mat_tela.albedo_texture = tex
	_mat_tela.emission_texture = tex
	_tempo = 0.0
	_mat_tela.uv1_offset.x = 0.0


func _process(delta: float) -> void:
	_tempo += delta
	if _mat_tela != null:
		_mat_tela.uv1_offset.x = float(int(_tempo / TEMPO_QUADRO) % QUADROS) / QUADROS
	for i in _leds.size():
		var mat: StandardMaterial3D = _leds[i][1]
		var cor := Color.from_hsv(fposmod(_tempo * 0.18 + i * 0.07, 1.0), 0.75, 1.0)
		mat.albedo_color = cor
		mat.emission = cor
	for p in _peixes:
		var no: Node3D = p[0]
		if not is_instance_valid(no):
			continue
		var base: Vector3 = p[1]
		var t: float = _tempo * 0.6 + float(p[2])
		var dx := sin(t) * tamanho.x * 0.22
		no.position = base + Vector3(dx, sin(t * 2.3) * 0.02, 0)
		no.rotation.y = 0.0 if cos(t) >= 0.0 else PI  # vira pro lado que está nadando


func acao(j: Jogador) -> String:
	if _tipo == "tv_parede" and _tela != null:
		return Dados.t("acao_trocar_canal", {"canal": Dados.t("canal_" + CANAIS[canal])})
	return super.acao(j)


func interagir(j: Jogador) -> void:
	if _tipo == "tv_parede" and _tela != null:
		_por_canal(canal + 1)
		Visuais.tocar("pegar")
		Eventos.avisar(Dados.t("aviso_canal", {"canal": Dados.t("canal_" + CANAIS[canal])}))
		return
	super.interagir(j)
