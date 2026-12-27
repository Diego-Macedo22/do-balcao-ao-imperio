class_name EstanteRetirada
extends ObjetoLoja
## As encomendas que chegaram e esperam o dono, cada uma no seu vão com o código à mostra. Quem vem buscar diz o código; achar é
## olhar as etiquetas. O vão é o que está na mira.

const COLUNAS := 4
const ALTURAS := [0.10, 0.60, 1.10]

var _coisas: MeshInstance3D
var _codigos: Array = []
var _viu := "?"
var _t := 0.0
var _mira := -1


func preparar() -> void:
	_coisas = MeshInstance3D.new()
	add_child(_coisas)
	for i in COLUNAS * ALTURAS.size():
		var l := MiniJogo.letreiro("", 40)
		l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		l.no_depth_test = false
		l.pixel_size = 0.0021
		l.position = _vao(i) + Vector3(0, -0.034, 0.255)
		l.visibility_range_end = 6.0
		add_child(l)
		_codigos.append(l)
	add_to_group(Arremessaveis.ALVO)
	atualizar()


func _vao(i: int) -> Vector3:
	return Vector3((i % COLUNAS - 1.5) * 0.465, float(ALTURAS[i / COLUNAS]), 0)


## Qual das estantes é esta: cada uma guarda os vãos dela em `lugar` ("0:7").
func _numero() -> int:
	return maxi(loja.com_papel("retirada").find(self), 0)


func no_vao(i: int) -> Dictionary:
	for p: Dictionary in Correio.em("estante", "%d:%d" % [_numero(), i]):
		return p
	return {}


func livre() -> int:
	for i in COLUNAS * ALTURAS.size():
		if no_vao(i).is_empty():
			return i
	return -1


func _process(delta: float) -> void:
	_t -= delta
	if _t <= 0.0:
		_t = 0.4
		atualizar()


func atualizar() -> void:
	if _numero() == 0:  # quem ficou sem vão (veio da equipe, ou a estante foi vendida) acha um
		for p: Dictionary in Correio.em("estante"):
			if not p["lugar"].contains(":") or int(p["lugar"].get_slice(":", 0)) >= loja.com_papel("retirada").size():
				for e: EstanteRetirada in loja.com_papel("retirada"):
					if e.livre() >= 0:
						Correio.por(p, "estante", "%d:%d" % [e._numero(), e.livre()])
						break
	var lista := []
	var lugares := []
	var sinal := ""
	for i in COLUNAS * ALTURAS.size():
		var p := no_vao(i)
		sinal += "%d," % int(p.get("id", 0))
		if not p.is_empty():
			lista.append(p)
			lugares.append(Transform3D(Basis(Vector3.UP, 0.1 * sin(i * 2.1)).scaled(Vector3.ONE * 0.92), _vao(i)))
	if sinal == _viu:
		return
	_viu = sinal
	_coisas.mesh = Correio.juntar(lista, lugares)
	for i in _codigos.size():
		var p := no_vao(i)
		_codigos[i].text = Correio.codigo(p) if not p.is_empty() else ""


## O vão na mira do jogador (na vista de cima, o primeiro que sirva).
func vao_mirado(j: Jogador) -> int:
	if j.de_cima() or j.camera == null:
		return -1
	var o := to_local(j.camera.global_position)
	var d := global_basis.inverse() * (-j.camera.global_basis.z)
	if absf(d.z) < 0.01:
		return -1
	var k := (tamanho.z / 2.0 - o.z) / d.z
	var p := o + d * k
	if k < 0.0 or absf(p.x) > 1.0:
		return -1
	var linha := 0
	for a in ALTURAS.size():
		if p.y > float(ALTURAS[a]) - 0.06:
			linha = a
	return clampi(int(floorf(p.x / 0.465 + 2.0)), 0, 3) + linha * COLUNAS


func acao(j: Jogador) -> String:
	if j.segura("pacote"):
		var p := Correio.pacote(j.segurando["id"])
		if str(p.get("etapa", "")) != "chegada":
			return "!" + Dados.t("cor_so_chegada")
		return Dados.t("cor_acao_guardar", {"c": Correio.codigo(p)}) if livre() >= 0 else "!" + Dados.t("cor_estante_cheia")
	if not j.mao_vazia():
		return ""
	var i := vao_mirado(j)
	var p := no_vao(i) if i >= 0 else _procurado()
	return Dados.t("cor_acao_pegar", {"o": Correio.resumo(p)}) if not p.is_empty() else ""


## De cima não dá pra mirar um vão: vale o que o freguês do balcão pediu.
func _procurado() -> Dictionary:
	for c in loja.clientes:
		if is_instance_valid(c) and c is ClienteCorreios and c.motivo == "retirar" and c.estado == "caixa" and str(c.pacote.get("onde", "")) == "estante":
			return c.pacote
	return {}


func interagir(j: Jogador) -> void:
	var a := acao(j)
	if a == "" or a.begins_with("!"):
		return
	if j.segura("pacote"):
		var p := Correio.pacote(j.segurando["id"])
		var i := vao_mirado(j)
		guardar(p, i if i >= 0 and no_vao(i).is_empty() else livre())
		j.esvaziar_mao()
		return
	var i := vao_mirado(j)
	loja.pegar_pacote(j, no_vao(i) if i >= 0 else _procurado())


func guardar(p: Dictionary, i := -1) -> bool:
	i = livre() if i < 0 else i
	if i < 0:
		return false
	Correio.por(p, "estante", "%d:%d" % [_numero(), i])
	Visuais.tocar_em("repor", global_position, -6.0)
	atualizar()
	return true


func aceita_arremesso(item: Dictionary) -> bool:
	return str(item.get("tipo", "")) == "pacote" and str(Correio.pacote(item.get("id", 0)).get("etapa", "")) == "chegada" and livre() >= 0


func ponto_de_encaixe(_item: Dictionary) -> Vector3:
	return to_global(_vao(maxi(livre(), 0)) + Vector3(0, 0.14, 0.1))


func receber_arremesso(item: Dictionary, _quem: Node) -> bool:
	return aceita_arremesso(item) and guardar(Correio.pacote(item["id"]))
