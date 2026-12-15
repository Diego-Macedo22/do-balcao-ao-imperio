class_name EstacaoPreparo
extends VitrineExtras
## Estação onde os pratos das cozinhas são feitos de verdade (balcão de panelas, forno de pizza, fogão de
## massas). Com a mão vazia abre a montagem de perto (TelaPreparo): escolhe o prato e o recipiente aparece
## no tampo (prato, panela de barro, travessa, massa de pizza, panela); cada camada da receita é solta
## pelo soltador, igual ao lanche. Prato que vai ao fogo (pizza, lasanha, moqueca, massas) entra num dos
## lugares do forno/fogo: tem o tempo dele, fica no ponto por um tempo e depois queima, como a chapa.
## O prato pronto vai pra mão como {"tipo": "extra", "item", "ponto", "capricho", "erros"}.
## Estende VitrineExtras pra loja achar a estação do prato do mesmo jeito (estacao_do_extra).
## Receitas em data/cozinhas.json → itens.<prato>.preparo; placeholder das camadas em componentes.

const LUGARES := 2
const MARGEM := 0.6  # depois do tempo, ainda está no ponto por 60% dele; passou disso, queimou
const TOLERANCIA := 0.05  # desvio (m) a partir do qual a camada conta como toda torta

var montando := ""  # prato sendo montado no tampo ("" = nada)
var camadas: Array = []  # componentes já soltos, na ordem
var desvios: Array = []  # onde cada um caiu (no referencial do recipiente, já descontado o giro)
var lugares: Array = []  # {"item", "t", "tempo", "dono", "capricho", "erros", "no", "etiqueta"} (null = vazio)
var _mesa: Node3D  # o que está sendo montado


func preparar() -> void:
	lugares.resize(LUGARES)
	lugares.fill(null)
	_montar_itens()
	_placeholder_forno()


## Sem alvos de pegar: os pratos não ficam expostos, são feitos na hora.
func _montar_itens() -> void:
	itens = Extras.da_estacao(id_peca)


func atualizar_itens() -> void:
	_montar_itens()


## Onde o recipiente fica no tampo (lado esquerdo; o forno/fogo fica à direita).
func foco() -> Vector3:
	return Vector3(-tamanho.x * 0.22, tamanho.y + 0.005, 0.08)


func _pos_lugar(i: int) -> Vector3:
	return Vector3(tamanho.x * (0.12 + 0.24 * i), tamanho.y + 0.005, -0.04)


## Os lugares do forno/fogo (placeholder até a Marin mandar as estações: pedra escura redonda em cada um).
func _placeholder_forno() -> void:
	for i in LUGARES:
		var m := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.13
		c.bottom_radius = 0.13
		c.height = 0.01
		m.mesh = c
		m.material_override = Visuais.material(Color("#3A3330"))
		m.position = _pos_lugar(i) - Vector3(0, 0.002, 0)
		visual.add_child(m)


# --- Receita ----------------------------------------------------------------------------------

static func receita(prato: String) -> Dictionary:
	return Extras.item(prato).get("preparo", {})


static func precisa_fogo(prato: String) -> bool:
	return float(receita(prato).get("fogo", 0.0)) > 0.0


static func tempo_fogo(prato: String) -> float:
	return float(receita(prato).get("fogo", 0.0))


## Todos os componentes que essa estação usa (as caixinhas da tela), na ordem das receitas.
func componentes() -> Array:
	var lista: Array = []
	for id in itens:
		for c in receita(id).get("camadas", []):
			if not lista.has(c):
				lista.append(c)
	return lista


static func dados_componente(c: String) -> Dictionary:
	return Dados.cozinhas.get("componentes", {}).get(c, {})


## Quantas camadas faltam ou sobram em relação à receita (a ordem não conta).
static func contar_erros(prato: String, feitas: Array) -> int:
	var falta: Array = (receita(prato).get("camadas", []) as Array).duplicate()
	var erros := 0
	for c in feitas:
		if falta.has(c):
			falta.erase(c)
		else:
			erros += 1
	return erros + falta.size()


func capricho() -> float:
	if desvios.is_empty():
		return 1.0
	var soma := 0.0
	for d in desvios:
		soma += clampf(1.0 - (d as Vector2).length() / TOLERANCIA, 0.0, 1.0)
	return soma / desvios.size()


# --- Montagem (tela de perto, jogador e testes) -----------------------------------------------

func comecar(prato: String) -> bool:
	if montando != "" or not itens.has(prato):
		return false
	montando = prato
	camadas.clear()
	desvios.clear()
	_atualizar_mesa()
	Visuais.tocar("repor")
	return true


## Giro atual do recipiente (a pizza gira 90° a cada cobertura, pra espalhar).
func giro() -> float:
	return camadas.size() * PI / 2.0 if bool(receita(montando).get("girar", false)) else 0.0


## Solta uma camada; desvio = onde caiu em relação ao centro (no tampo).
func soltar_camada(c: String, desvio := Vector2.ZERO) -> void:
	if montando == "":
		return
	var g := giro()
	desvios.append(desvio.rotated(-g))  # o recipiente está girado: guarda no referencial dele
	camadas.append(c)
	_atualizar_mesa(true)
	if g != giro() and _mesa != null:
		_mesa.rotation.y = -g
		create_tween().tween_property(_mesa, "rotation:y", -giro(), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Altura (no espaço da estação) do topo do que está montado.
func altura_topo() -> float:
	return foco().y + PratoMontagem.altura(receita(montando).get("recipiente", "prato"), camadas)


func descartar_montagem() -> void:
	montando = ""
	camadas.clear()
	desvios.clear()
	_atualizar_mesa()


func lugar_livre() -> int:
	return lugares.find(null)


## Terminou de montar. Sem fogo: devolve o prato (pra mão). Com fogo: vai pro forno e devolve {}
## (ou {} sem fazer nada se o forno estiver cheio: veja lugar_livre()).
func terminar() -> Dictionary:
	if montando == "":
		return {}
	var prato := montando
	var cap := capricho()
	var erros := contar_erros(prato, camadas)
	if not precisa_fogo(prato):
		var item := {"tipo": "extra", "item": prato, "ponto": "ponto", "capricho": cap, "erros": erros}
		descartar_montagem()
		Visuais.tocar("pegar")
		return item
	var i := lugar_livre()
	if i < 0:
		return {}
	var no := _mesa
	_mesa = null
	_por_no_lugar(i, prato, null, cap, erros, no)
	montando = ""
	camadas.clear()
	desvios.clear()
	return {}


func _por_no_lugar(i: int, prato: String, dono: Node, cap: float, erros: int, no: Node3D = null) -> void:
	if no == null:
		var r := receita(prato)
		no = PratoMontagem.criar(str(r.get("recipiente", "prato")), r.get("camadas", []), [], 0.0)
		no.position = foco()
		add_child(no)
	var etiqueta := Label3D.new()
	etiqueta.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	etiqueta.no_depth_test = true
	etiqueta.pixel_size = 0.0012
	etiqueta.font_size = 32
	etiqueta.outline_size = 8
	etiqueta.position = _pos_lugar(i) + Vector3(0, 0.22, 0)
	add_child(etiqueta)
	lugares[i] = {"item": prato, "t": 0.0, "tempo": tempo_fogo(prato), "dono": dono, "capricho": cap,
		"erros": erros, "no": no, "etiqueta": etiqueta}
	# desliza do tampo pro forno
	if is_inside_tree():
		var tw := create_tween()
		tw.tween_property(no, "position", _pos_lugar(i) + Vector3(0, 0.06, 0), 0.18).set_trans(Tween.TRANS_SINE)
		tw.tween_property(no, "position", _pos_lugar(i), 0.12).set_ease(Tween.EASE_IN)
	else:
		no.position = _pos_lugar(i)
	Visuais.tocar("chapa_chiando")
	_atualizar_etiqueta(i)


## "cru" (ainda no fogo), "ponto" ou "queimado".
func ponto(i: int) -> String:
	var l = lugares[i]
	if l == null:
		return ""
	var t := float(l["t"])
	var tempo := float(l["tempo"])
	if t < tempo:
		return "cru"
	if t <= tempo * (1.0 + MARGEM):
		return "ponto"
	return "queimado"


func _process(delta: float) -> void:
	for i in lugares.size():
		var l = lugares[i]
		if l == null:
			continue
		var antes := ponto(i)
		l["t"] = float(l["t"]) + delta
		var agora := ponto(i)
		if agora != antes:
			if agora == "ponto":
				Visuais.tocar("brilho")
			elif agora == "queimado":
				_queimar_visual(l["no"], str(l["item"]))
				if l["dono"] == null:
					Eventos.avisar(Dados.t("aviso_prato_queimou", {"prato": Extras.nome(str(l["item"]))}), "ruim")
		_atualizar_etiqueta(i)


func _atualizar_etiqueta(i: int) -> void:
	var l = lugares[i]
	if l == null:
		return
	var e: Label3D = l["etiqueta"]
	match ponto(i):
		"cru":
			e.text = Dados.t("preparo_no_fogo", {"s": ceili(float(l["tempo"]) - float(l["t"]))})
			e.modulate = Tema.TEXTO_CLARO
		"ponto":
			e.text = Dados.t("preparo_pronto")
			e.modulate = Tema.SUCESSO
		_:
			e.text = Dados.t("preparo_queimou")
			e.modulate = Tema.ALERTA


## Queimou: uma tampa preta por cima de tudo.
func _queimar_visual(no: Node3D, prato: String) -> void:
	if no == null or not is_instance_valid(no):
		return
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	var r := receita(prato)
	var rec := str(r.get("recipiente", "prato"))
	c.top_radius = float(PratoMontagem.RAIO.get(rec, 0.1)) * 0.95
	c.bottom_radius = c.top_radius
	c.height = 0.006
	m.mesh = c
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.12, 0.09, 0.07, 0.85)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.material_override = mat
	m.position.y = PratoMontagem.altura(rec, r.get("camadas", [])) + 0.004
	no.add_child(m)


## Tira do forno: o prato pra mão.
func tirar_lugar(i: int) -> Dictionary:
	if i < 0 or i >= lugares.size() or lugares[i] == null:
		return {}
	var l: Dictionary = lugares[i]
	var p := ponto(i)
	(l["no"] as Node).queue_free()
	(l["etiqueta"] as Node).queue_free()
	lugares[i] = null
	Visuais.tocar("pegar")
	return {"tipo": "extra", "item": l["item"], "ponto": p, "capricho": l["capricho"], "erros": l["erros"]}


## O primeiro prato do jogador que já saiu do cru (-1 se nenhum).
func lugar_pronto(dono: Node = null) -> int:
	for i in lugares.size():
		if lugares[i] != null and lugares[i]["dono"] == dono and ponto(i) != "cru":
			return i
	return -1


# --- Funcionário ------------------------------------------------------------------------------

## O cozinheiro monta sem caprichar nem errar e põe no forno. false = forno cheio.
func colocar_auto(prato: String, dono: Node) -> bool:
	var i := lugar_livre()
	if i < 0:
		return false
	_por_no_lugar(i, prato, dono, 1.0, 0)
	return true


## Saiu (demitido): o que era dele no forno passa a ser do jogador.
func abandonar(dono: Node) -> void:
	for l in lugares:
		if l != null and l["dono"] == dono:
			l["dono"] = null


## Prato sem fogo que o cozinheiro pega já montado (e quem chama a estação como vitrine).
func tirar(id: String) -> Dictionary:
	Visuais.tocar("pegar")
	return {"tipo": "extra", "item": id, "ponto": "ponto", "capricho": 1.0, "erros": 0}


# --- Jogador ----------------------------------------------------------------------------------

func acao(j: Jogador) -> String:
	if not j.mao_vazia():
		return ""
	var i := lugar_pronto()
	if i >= 0:
		var nome := Extras.nome(str(lugares[i]["item"])).to_lower()
		return Dados.t("acao_tirar_prato_queimado" if ponto(i) == "queimado" else "acao_tirar_prato", {"prato": nome})
	return Dados.t("acao_preparar_prato")


func interagir(j: Jogador) -> void:
	if not j.mao_vazia():
		return
	var i := lugar_pronto()
	if i >= 0:
		j.segurar(tirar_lugar(i))
		return
	loja.abrir_preparo(self)


func _atualizar_mesa(caiu := false) -> void:
	if _mesa != null and is_instance_valid(_mesa):
		_mesa.queue_free()
	_mesa = null
	if montando == "":
		return
	_mesa = PratoMontagem.criar(str(receita(montando).get("recipiente", "prato")), camadas, desvios, -giro())
	_mesa.position = foco()
	add_child(_mesa)
	if caiu and _mesa.get_child_count() > 1 and is_inside_tree():
		var nova := _mesa.get_child(_mesa.get_child_count() - 1) as Node3D
		var esc := nova.scale
		var tw := create_tween()
		tw.tween_property(nova, "scale", esc * Vector3(1.18, 0.6, 1.18), 0.05)
		tw.tween_property(nova, "scale", esc, 0.22).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
