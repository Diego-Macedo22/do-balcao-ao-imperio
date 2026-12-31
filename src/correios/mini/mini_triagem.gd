class_name MiniTriagem
extends MiniCorreio
## A mesa de triagem ao vivo: os pacotes são os que a esteira trouxe de verdade, um de cada vez. Arrastar (ou só empurrar) pra saída do
## destino; o que tem carimbo de um lugar e CEP de outro vai pra bandeja de conferir. Sequência boa apressa a linha; saída errada manda
## o pacote pro lugar errado mesmo, e um dia ele volta.
##
## A câmera olha da entrada (-X) pra frente (+X): na tela, em frente é pra cima, a esquerda é a saída do -Z e a direita, a do +Z.

const TAMPO := 0.63
const PLACAS := [Vector3.ZERO, Vector3(0.78, 0.74, 0), Vector3(0.10, 0.74, -0.86), Vector3(0.10, 0.74, 0.86)]  # por saída
const BANDEJA := Vector3(-0.42, 0.64, -0.80)
const DEITA := -0.9  # rad: o quanto plaquinha e etiqueta deitam pra ficar de frente pra câmera
const PACIENCIA := 4.0  # s sem nada chegando pra acabar sozinho

var rede: RedeEsteiras
var certos := 0
var errados := 0
var seguidos := 0
var melhor := 0
var _it: RedeEsteiras.Item
var _no: Node3D
var _pegou := false
var _de := Vector3.ZERO  # onde o dedo encostou
var _relogio := 0.0
var _vazio := 0.0
var _solta_tecla := true
var _placas: Array = []


func tapete() -> void:
	pass


func plano() -> float:
	return TAMPO + 0.06


func centro() -> Vector3:
	return Vector3(0, TAMPO, 0)


func vista() -> Array:
	return [Vector3(-1.04, 2.1, 0), Vector3(0.09, TAMPO, 0), 50.0]


func limites() -> Rect2:
	return Rect2(-0.8, -0.95, 1.75, 1.9)


func largura() -> float:
	return 2.35


## Quanto mais pacotes já passaram pela mão do jogador, menos a etiqueta entrega de bandeja.
static func pratica() -> float:
	return clampf(float(Correio.estado().get("triados", 0)) / 90.0, 0.0, 1.0)


func comecar() -> void:
	arrasta = true
	for v in [1, 2, 3]:
		_placas.append(_placa_da_saida(v))
	_placa(BANDEJA, Color("#E9E1CF"), Dados.t("cor_triagem_conferir"), "?", Color("#4A3428"), 0.42)


func _placa_da_saida(v: int) -> Array:
	var a: Array = rede.alcance(movel, v)
	var pos: Vector3 = PLACAS[v]
	if a.is_empty():
		_placa(pos, Color("#7C8288"), Dados.t("cor_triagem_sem_linha"), "", Color("#E8E8E8"), 0.42)
		return []
	var altura := 0.0
	var passo_z := 0.225
	for i in mini(a.size(), 4):
		var cep_ := Dados.t("cor_triagem_cep", {"n": "%dxxxx" % int(Correio.destino(a[i])["cep"])}) if not a[i] in ["mesa", "estante"] else ""
		_placa(pos + Vector3((float(mini(a.size(), 4) - 1) / 2.0 - i) * passo_z, altura, 0), RedeEsteiras.cor_do_rumo(a[i]), RedeEsteiras.nome_do_rumo(a[i]), cep_, Color.WHITE, 0.5)
	return a


## Uma plaquinha deitada, virada pra câmera (que olha do -X).
func _placa(pos: Vector3, cor: Color, nome_: String, embaixo: String, tinta: Color, larga: float) -> void:
	var raiz := Node3D.new()
	raiz.position = pos
	raiz.rotation = Vector3(0, -PI / 2.0, 0)  # o +X dela aponta pra direita da tela
	add_child(raiz)
	var face := Node3D.new()
	face.rotation.x = PI / 2.0 + DEITA
	raiz.add_child(face)
	face.add_child(_chapa(Vector3(larga, 0.012, 0.165), cor, Vector3.ZERO, 1))
	var l := letreiro(nome_ + ("\n" + embaixo if embaixo != "" else ""), 58 if embaixo == "" else 46)
	l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	l.rotation.x = -PI / 2.0
	l.modulate = tinta
	l.outline_modulate = cor.darkened(0.55) if tinta.get_luminance() > 0.5 else Color("#FFF8EE")
	l.pixel_size = 0.00125
	l.line_spacing = -12.0
	l.width = larga / l.pixel_size
	l.position = Vector3(0, 0.02, 0)
	face.add_child(l)


## Chapa sem luz, sempre por cima: letreiro na sombra da luminária não se lê.
static func _chapa(tam: Vector3, cor: Color, pos: Vector3, prioridade: int) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = tam
	var m := marca(b, cor, prioridade)
	m.position = pos
	return m


func titulo() -> String:
	return texto() + ("  ×%d" % seguidos if seguidos > 1 else "")


func progresso() -> float:
	return clampf(_relogio / _tempo(), 0.0, 1.0) if _it != null else 0.0


func _tempo() -> float:
	return lerpf(9.0, 4.5, pratica())


func texto_confirmar() -> String:
	return Dados.t("cor_triagem_fim")


func confirmar() -> void:
	_acabar()


## Pega o próximo que parou no meio da mesa.
func _chamar() -> void:
	_it = rede.na_vez(movel)
	if _it == null:
		return
	_it.some = true
	rede.redesenhar(_it)
	_no = Node3D.new()
	_no.add_child(Correio.visual(_it.p))
	_no.position = centro()
	_no.rotation.y = -PI / 2.0
	add_child(_no)
	_no.add_child(_etiqueta(_it.p))
	_relogio = _tempo()
	_vazio = 0.0
	Efeitos.pulinho(_no, 0.03)


## A etiqueta colada na caixa, virada pra quem tria (vai junto quando se arrasta): no começo traz a cor e o nome da rota; com a prática,
## só o CEP.
func _etiqueta(p: Dictionary) -> Node3D:
	var r := Node3D.new()
	var rumo := Correio.rumo(p)
	var pr := pratica()
	var escrita := Correio.etiqueta(p)
	var com_nome := pr < 0.7 or str(p.get("erro", "")) == "cidade" or int(p["id"]) % 3 == 0
	var nome_ := RedeEsteiras.nome_do_rumo(rumo) if rumo in ["mesa", "estante"] else (Correio.nome_destino(str(escrita["cidade"])) if com_nome else "")
	var cep_ := "" if rumo in ["mesa", "estante"] else Dados.t("cor_triagem_cep", {"n": escrita["cep"]})
	var cor := RedeEsteiras.cor_do_rumo(rumo if rumo in ["mesa", "estante"] else str(p["destino"])) if pr < 0.35 or cep_ == "" else Color("#B9B2A6")
	r.add_child(_chapa(Vector3(0.37, 0.19, 0.006), Color("#FFFDF4"), Vector3.ZERO, 3))
	r.add_child(_chapa(Vector3(0.37, 0.034, 0.008), cor, Vector3(0, 0.078, 0), 4))
	var alto := 0.03
	for x: Array in [[nome_, 62], [cep_, 62 if nome_ == "" else 50], [Correio.conteudo(p), 30]]:
		if x[0] == "":
			continue
		var l := letreiro(x[0], x[1])
		l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		l.modulate = Color("#3A2A20") if x[1] > 30 else Color("#8A7A6A")
		l.outline_modulate = Color("#FFFDF4")
		l.outline_size = 6
		l.position = Vector3(0, alto, 0.008)
		r.add_child(l)
		alto -= 0.054 if x[1] > 30 else 0.04
	r.rotation.x = DEITA
	r.position = Vector3(0, Correio.medida(p).y + 0.10, 0.02)
	return r


func apertar() -> void:
	if _it == null:
		return
	_de = ponta
	_pegou = Vector2(ponta.x, ponta.z).length() < 0.34
	if _pegou:
		Visuais.tocar("pegar", -10.0)
		return
	var v := _saida_em(ponta)  # um toque na plaquinha também manda
	if v >= 0:
		_escolher(v)


func soltar() -> void:
	if not _pegou or _it == null:
		_pegou = false
		return
	_pegou = false
	var v := _saida_em(ponta)
	if v < 0:  # empurrãozinho: vale a direção
		var d := Vector2(ponta.x - _de.x, ponta.z - _de.z)
		if d.length() > 0.1:
			v = _pra_onde(d)
	if v < 0:
		_voltar_pro_meio()
	else:
		_escolher(v)


## 1 em frente, 2 à esquerda, 3 à direita, 0 bandeja; -1 = em lugar nenhum.
func _saida_em(q: Vector3) -> int:
	if Vector2(q.x - BANDEJA.x, q.z - BANDEJA.z).length() < 0.27:
		return 0
	for v in [1, 2, 3]:
		var c: Vector3 = PLACAS[v]
		if absf(q.x - c.x) < (0.3 if v == 1 else 0.42) and absf(q.z - c.z) < (0.5 if v == 1 else 0.4):
			return v
	return -1


func _pra_onde(d: Vector2) -> int:
	if absf(d.x) >= absf(d.y):
		return 1 if d.x > 0.0 else 0
	return 2 if d.y < 0.0 else 3


func teclas(v: Vector2, _delta: float) -> bool:
	if v.length() < 0.5:
		_solta_tecla = true
	elif _solta_tecla and _it != null:
		_solta_tecla = false
		_escolher(_pra_onde(Vector2(-v.y, v.x)))
	return true


func _voltar_pro_meio() -> void:
	_no.create_tween().tween_property(_no, "position", centro(), 0.12)


func _escolher(v: int) -> void:
	var p := _it.p
	var certas := rede.saidas_certas(movel, p)
	if v == 0:
		if not certas.is_empty():
			_sequencia(false)
			recado(Dados.t("cor_triagem_estava_certo"), centro() + Vector3(0, 0.35, 0), cor_nota("torto"), 46, 1.2)
			_voltar_pro_meio()
			return
		_acertou(BANDEJA, Dados.t("cor_triagem_boa") if Correio.nao_bate(p) else "✔")
		if Correio.nao_bate(p):
			Correio.refazer(p)
		_largar_no()
		var it := _it
		_it = null
		it.some = false
		rede.apartar(movel, it)
		return
	var de := _no.global_position
	if not rede.mandar(movel, _it, v, de):
		recado(Dados.t("cor_triagem_sem_linha" if rede.alcance(movel, v).is_empty() else "cor_triagem_sem_vez"), PLACAS[v] + Vector3(0, 0.12, 0), cor_nota("torto"), 46)
		Visuais.tocar("encaixe_torto", -6.0)
		_voltar_pro_meio()
		return
	if certas.has(v):
		_acertou(PLACAS[v], "✔")
		p["nota"] = clampf(float(p["nota"]) + 0.1, 1.0, 5.0) if float(p["nota"]) > 0.0 else 0.0
	else:
		errados += 1
		_sequencia(false)
		Visuais.tocar("encaixe_torto", -3.0)
		var ta := Correio.nao_bate(p)
		recado(Dados.t("cor_triagem_conferir") + "!" if ta else Dados.t("cor_triagem_era", {"d": RedeEsteiras.nome_do_rumo(Correio.rumo(p))}), PLACAS[v] + Vector3(-0.1, 0.14, 0), cor_nota("torto"), 50, 1.3)
	_largar_no()
	_it = null


func _acertou(onde: Vector3, texto_: String) -> void:
	certos += 1
	_sequencia(true)
	Correio.hoje("triados", 1)
	Correio.estado()["triados"] = int(Correio.estado().get("triados", 0)) + 1
	Progressao.ganhar("triar", 1, "", 4.0 + minf(floorf(seguidos / 5.0) * 2.0, 6.0))
	Visuais.tocar("medalha" if seguidos % 5 == 0 else "encaixe_bom", -8.0, 1.0 + minf(seguidos, 12) * 0.04)
	recado(texto_ + ("  ×%d" % seguidos if seguidos > 2 else ""), onde + Vector3(-0.05, 0.12, 0), cor_nota("perfeito"), 54 if seguidos % 5 != 0 else 72, 0.7)


func _sequencia(boa: bool) -> void:
	seguidos = seguidos + 1 if boa else 0
	melhor = maxi(melhor, seguidos)
	rede.pressa = 1.5 + minf(seguidos, 12) * 0.08


func _largar_no() -> void:
	_no.queue_free()
	_no = null


func andar(delta: float) -> void:
	if terminou:
		return
	if _it != null and (Correio.pacote(_it.id).is_empty() or _it.p["onde"] != "esteira"):  # sumiu da linha por fora
		_largar_no()
		_it = null
	if _it == null:
		_chamar()
		if _it == null:
			_vazio = 0.0 if rede.fila_da(movel) > 0 else _vazio + delta
			if _vazio > PACIENCIA:
				_acabar()
		return
	if _pegou:
		_no.position = _no.position.lerp(Vector3(ponta.x, TAMPO + 0.1, ponta.z), minf(delta * 22.0, 1.0))
	if _relogio > 0.0:
		_relogio -= delta
		if _relogio <= 0.0 and seguidos > 0:  # demorou: não erra nada, só perde o embalo
			_sequencia(false)
			recado(Dados.t("of_demorou"), centro() + Vector3(0, 0.3, 0), cor_nota("bom"), 44)


func _acabar() -> void:
	if terminou:
		return
	fez["certos"] = certos
	fez["errados"] = errados
	fez["melhor"] = melhor
	if certos + errados > 0:
		recado(Dados.t("cor_triagem_resumo", {"c": certos, "e": errados, "s": melhor}), centro() + Vector3(0, 0.3, 0), Color("#FFE27A"), 52, 1.6)
		fim("perfeito" if errados == 0 else ("bom" if certos > errados * 3 else "torto"), 1.5)
	else:
		fim("", 0.05)


## Saiu no meio: o pacote da vez volta a aparecer na mesa.
func largar() -> void:
	rede.pressa = 1.0
	if _it != null:
		_it.some = false
		rede.redesenhar(_it)
		_it = null


func demo() -> Array:
	if _it == null or certos + errados > 0:
		return []
	var c := rede.saidas_certas(movel, _it.p)
	return demo_arrastar(centro() + Vector3(0, 0.05, 0), PLACAS[c[0]] if not c.is_empty() else BANDEJA, 0.8)
