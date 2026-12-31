class_name Construcao
extends Node3D
## Mover e colocar móveis, livre (sem grade), com a loja aberta ou fechada.
## O jogador "levanta" um móvel (ou tira um da caixa de entrega) e um fantasma aparece no chão
## onde ele mira. O móvel gira 360° junto com o jogador (vem virado pra ele) e "puxa" pra:
## os eixos da loja, a parede, e o lado de outro móvel igual (alinhar balcões, mesas...).
## Verde = pode colocar; vermelho = não pode, e a ação diz o motivo.
## Ver SANDBOX.md.

const CAMADA_MOVEL := 4  # camada de colisão das peças que dá pra mover (o jogador mira com outro raio)
const PUXAR_GIRO := deg_to_rad(12.0)  # perto disso de um eixo/de um vizinho igual, encaixa
const PUXAR_POSICAO := 0.4  # perto disso do lado de um vizinho igual, encaixa
const PUXAR_PAREDE := 0.3  # perto disso da parede, encosta
const FOLGA_SOBREPOR := 0.02  # encostar não é sobrepor
const RAIO_PESSOA := 0.3
const OCUPADO := 0.8  # cliente a menos disso da peça = está usando (não dá pra levantar)
const DIST_MIN := 0.9  # o fantasma fica pelo menos isso à frente do jogador (+ metade do móvel)
const DIST_MAX := 3.2
const INTERVALO_VALIDAR := 0.1
const REVALIDAR_PARADO := 0.25  # mesmo com a mira parada: um cliente pode entrar na frente

var loja: Loja
var id := ""  # o que está na mão ("" = nada)
var objeto: ObjetoLoja = null  # a peça levantada (null = móvel novo, saindo da caixa)
var apoiados: Array = []  # o que está em cima dela (ex.: a caixa registradora no balcão)
var transform_alvo := Transform3D()  # onde vai ficar se colocar agora
var motivo := ""  # "" = pode colocar; senão chave de texto do porquê não
var sem_jogador := false  # modo obra (visto de cima): não confere onde o jogador está
var em_plano := false  # um pedaço de um plano de paredes: quem confere a passagem é o plano inteiro (RegrasObra.fecha_com)
var tamanho := Vector3.ONE
var culpado: ObjetoLoja = null  # a peça que está no caminho, quando o motivo é uma delas
var encaixe := {}  # porta: o lugar na parede (Paredes.encaixar) da última pose
var _de_onde := {}  # porta levantada: o trecho que ela ocupava (volta a ser parede quando ela muda)

var _fantasma: Node3D
var _mat_ok: StandardMaterial3D
var _mat_ruim: StandardMaterial3D
var _relogio := 0.0
var _ultimo_validado := Transform3D()

## Enfeite pequeno (em_cima): vai em cima de mesa/balcão/bancada, na grade da Superficie.
var superficie_alvo: ObjetoLoja = null
var _encaixe := {}  # {ok, i, j, tam, pos} do último encaixe
var _grade: Node3D  # os quadradinhos do tampo mirado, com o lugar do item pintado
var _grade_de: ObjetoLoja = null
var _mat_celula: StandardMaterial3D
var _mat_celula_ocupada: StandardMaterial3D


func _ready() -> void:
	_mat_ok = _material(Color.WHITE)
	_mat_ruim = _material(Color.WHITE)
	_cores_do_encaixe()
	Acesso.mudou.connect(func(_k): _cores_do_encaixe())
	_mat_celula = _material(Color(1.0, 1.0, 1.0, 0.28))
	_mat_celula_ocupada = _material(Color(0.25, 0.25, 0.3, 0.3))


## Verde cabe, vermelho não (azul e laranja com as cores para daltônicos).
func _cores_do_encaixe() -> void:
	_mat_ok.albedo_color = Color(0.2, 0.55, 1.0, 0.58) if Acesso.cores else Color(0.3, 1.0, 0.4, 0.58)
	_mat_ruim.albedo_color = Color(1.0, 0.45, 0.0, 0.58) if Acesso.cores else Color(1.0, 0.22, 0.18, 0.58)


func carregando() -> bool:
	return id != ""


func nome_peca(p_id: String) -> String:
	return Dados.t("peca_" + p_id)


## Texto da ação de levantar quando o jogador mira numa peça móvel ("" se não dá pra mover).
func acao_levantar(obj: ObjetoLoja) -> String:
	if obj == null or not Dados.peca(obj.id_peca).get("movel", false):
		return ""
	if _ocupada(obj) or RegrasObra.motivo_uso(loja, obj) != "":
		return "!" + Dados.t("acao_movel_ocupado", {"nome": nome_peca(obj.id_peca)})
	return Dados.t("acao_mover", {"nome": nome_peca(obj.id_peca)})


func levantar(obj: ObjetoLoja, j: Jogador) -> bool:
	if carregando() or not j.mao_vazia() or acao_levantar(obj).begins_with("!") or acao_levantar(obj) == "":
		return false
	objeto = obj
	id = obj.id_peca
	tamanho = obj.tamanho
	_de_onde = Paredes.trecho(obj) if Paredes.eh_abertura(id) else {}
	apoiados = [] if Paredes.eh(obj) else _em_cima_de(obj)
	for o in [obj] + apoiados:
		o.visible = false
		o.set_meta("camada", o.collision_layer)
		o.collision_layer = 0
	_criar_fantasma()
	j.segurar({"tipo": "movel", "id": id})
	atualizar(j, 0.0, true)
	return true


## Pega um móvel novo (da caixa de entrega) pra colocar.
func pegar_novo(p_id: String, j: Jogador) -> bool:
	if carregando() or not j.mao_vazia() or Dados.peca(p_id).is_empty():
		return false
	objeto = null
	id = p_id
	var t: Array = Dados.peca(p_id)["tamanho"]
	tamanho = Vector3(t[0], t[1], t[2])
	apoiados = []
	_criar_fantasma()
	j.segurar({"tipo": "movel", "id": id, "novo": true})
	atualizar(j, 0.0, true)
	return true


## Chamado todo frame pelo jogador enquanto segura um móvel: posiciona o fantasma e valida.
func atualizar(j: Jogador, delta: float, forcar := false) -> void:
	if not carregando():
		return
	transform_alvo = _pose_desejada(j)
	transform_alvo.origin.y += loja.chao_em(j.global_position)  # no 2º andar a peça vai pra laje
	if id == "escada" or id == "elevador":
		transform_alvo = loja.encaixar_escada(transform_alvo, id)
	_fantasma.global_transform = transform_alvo
	_relogio += delta
	var mudou := not transform_alvo.is_equal_approx(_ultimo_validado)
	if forcar or (mudou and _relogio >= INTERVALO_VALIDAR) or _relogio >= REVALIDAR_PARADO:
		_relogio = 0.0
		_ultimo_validado = transform_alvo
		motivo = validar(transform_alvo)
		_pintar(motivo == "")


func acao_colocar() -> String:
	if motivo != "":
		return "!" + Dados.t(motivo)
	return Dados.t("acao_colocar", {"nome": nome_peca(id)}) + _dica_decoracao()


## Enfeite na mão: diz o que ele faz onde vai ficar (perto da mesa, gorjeta; do balcão, paciência).
func _dica_decoracao() -> String:
	if Charme.da_peca(id) <= 0.0 or loja == null:
		return ""
	var p := transform_alvo.origin
	if Vector2(p.x - loja.ponto_pedido.x, p.z - loja.ponto_pedido.z).length() <= float(Dados.construcao.get("charme", {}).get("raio_balcao", 2.5)):
		return "  ·  " + Dados.t("dica_enfeite_balcao")
	for mesa in loja.pecas:
		if is_instance_valid(mesa) and loja.eh_mesa(mesa) \
				and Vector2(p.x - mesa.global_position.x, p.z - mesa.global_position.z).length() <= float(Dados.construcao.get("charme", {}).get("raio_mesa", 2.0)):
			return "  ·  " + Dados.t("dica_enfeite_mesa")
	return ""


## Põe o móvel onde o fantasma está. Devolve true se colocou.
func colocar(j: Jogador) -> bool:
	if not carregando():
		return false
	motivo = validar(transform_alvo)  # valida de novo: alguém pode ter entrado na frente
	if motivo != "":
		_pintar(false)
		return false
	var pos := transform_alvo.origin
	var giro := transform_alvo.basis.get_euler().y
	var dados: Dictionary
	var colocado: ObjetoLoja = objeto
	var cor := {}
	if Paredes.eh_abertura(id):  # a parede abre no lugar novo e fecha no antigo
		cor = instalar_abertura(encaixe)
	if objeto != null:
		var antes := objeto.global_transform
		objeto.global_position = pos
		objeto.rotation.y = giro
		for o in apoiados:  # o que estava em cima vai junto, no mesmo lugar relativo
			var rel: Transform3D = antes.affine_inverse() * o.global_transform
			o.global_transform = objeto.global_transform * rel
			_atualizar_entrada(o)
		for o in [objeto] + apoiados:
			o.visible = true
			o.collision_layer = int(o.get_meta("camada", 1))
		_atualizar_entrada(objeto)
		if Paredes.eh_abertura(id):
			Paredes.vestir(loja, objeto, cor)
	else:
		loja.entregas.montada(id)
		dados = {"id": id, "pos": [snappedf(pos.x, 0.01), snappedf(pos.y, 0.001), snappedf(pos.z, 0.01)],
			"giro": snappedf(rad_to_deg(giro), 0.1)}
		if not cor.is_empty():
			dados.merge(Paredes.tintas_da_entrada(cor, dados["giro"]))
			dados.erase("gratis")
		loja.layout["pecas"].append(dados)
		colocado = loja.colocar_peca(dados)
	Efeitos.poeira(loja, pos)
	if colocado != null and colocado.visual != null:
		Efeitos.pulinho(colocado.visual, 0.1)
	_limpar()
	j.esvaziar_mao()
	loja.layout_mudou()
	return true


## Prepara a parede pra porta em `enc`: abre o lugar novo e, se ela veio de outro (`_de_onde`), fecha o antigo com parede.
## Devolve as cores da parede onde ela entrou.
func instalar_abertura(enc: Dictionary) -> Dictionary:
	if not _de_onde.is_empty():
		Paredes.fechar_lugar(loja, _de_onde, Paredes.tintas(objeto))
		_de_onde = {}
	return Paredes.abrir_lugar(loja, enc, objeto)


## Por que o móvel na mão não pode ser vendido ("" = pode). Sem o principal de cada função a loja para.
func motivo_nao_vender() -> String:
	if not carregando():
		return "venda_nada"
	if objeto == null:
		return ""  # móvel novo, ainda na caixa: pode
	if not apoiados.is_empty():
		return "venda_tem_coisa_em_cima"
	if (objeto.get_meta("dados", {}) as Dictionary).get("gratis", false):
		return "venda_aula"  # parede ou porta feita com o material grátis das aulas
	if loja.essencial(objeto):
		return "venda_essencial"
	var iguais := 0
	for o in loja.pecas:
		if is_instance_valid(o) and o.id_peca == objeto.id_peca:
			iguais += 1
	if iguais <= 1 and str(Dados.peca(id).get("script", "")) in ["geladeira", "computador"]:
		return "venda_essencial"
	return ""


func preco_compra() -> float:
	return float(Dados.peca(id).get("preco", 0))


## Vende o móvel na mão por `valor`: some da loja (ou da encomenda), dinheiro entra, todo mundo recalcula.
func vender(j: Jogador, valor: float) -> bool:
	if motivo_nao_vender() != "":
		return false
	if objeto != null:
		if not _de_onde.is_empty():
			Paredes.fechar_lugar(loja, _de_onde, Paredes.tintas(objeto))  # vendeu a porta: a parede fecha
		loja.pecas.erase(objeto)
		if objeto is Expositor:  # a mercadoria não vai junto
			Mercadoria.esvaziar(objeto.get_meta("dados"))
		loja.layout["pecas"].erase(objeto.get_meta("dados", {}))
		objeto.queue_free()
	else:
		loja.entregas.montada(id)  # tirou da caixa e vendeu: sai das encomendas
	Jogo.receber(valor, "moveis")
	Eventos.avisar(Dados.t("venda_feita", {"nome": nome_peca(id), "valor": Dados.reais(valor)}), "bom")
	objeto = null
	_limpar()
	j.esvaziar_mao()
	loja.layout_mudou()
	return true


## Soltar/cancelar: a peça volta pro lugar (ou o móvel novo volta pra caixa).
func cancelar() -> void:
	if objeto != null:
		for o in [objeto] + apoiados:
			o.visible = true
			o.collision_layer = int(o.get_meta("camada", 1))
	elif id != "":
		loja.entregas.devolver(id)  # móvel novo volta pra caixa
	_limpar()


# --- Validação --------------------------------------------------------------------

## "" se dá pra colocar a peça em `xf`; senão a chave do texto do motivo.
func validar(xf: Transform3D) -> String:
	culpado = null
	if Paredes.eh_abertura(id):
		return _validar_abertura(xf)
	if Construcao.vai_em_cima(id):
		return _validar_em_cima(xf)
	var centro := xf.origin
	var giro := xf.basis.get_euler().y
	var meia := Vector2(tamanho.x, tamanho.z) / 2.0
	var area: Array = Dados.peca(id).get("area_obra", [])
	if not area.is_empty():  # o que aparece é maior que a colisão (canto da limpeza): vale o que aparece
		meia = Vector2(float(area[0]), float(area[2])) / 2.0
	if Dados.peca(id).get("na_parede", false):
		var m := _validar_na_parede(xf)
		if m != "":
			return m
	# 1) dentro da loja (e perto do jogador: não dá pra montar lá de fora, pela parede). No modo obra
	# (visto de cima) não tem jogador no meio: vale a área construível toda (loja e, liberado, o pátio).
	if not sem_jogador:
		var jp := loja.jogador.global_position
		if not loja.retangulo_lote().has_point(Vector2(jp.x, jp.z)) and not loja.no_patio(Vector2(jp.x, jp.z)):
			return "motivo_entre"  # de fora, pela parede, não
		if Vector2(centro.x - jp.x, centro.z - jp.z).length() > DIST_MAX + maxf(tamanho.x, tamanho.z) / 2.0 + 0.5:
			return "motivo_fora"
	var dentro_lote := true
	var dentro_patio := loja.tem_patio()
	var r_lote := loja.retangulo_lote().grow(0.01)
	var r_patio: Rect2 = loja.retangulo_patio().grow(0.01)
	for canto in _cantos(centro, meia, giro):
		dentro_lote = dentro_lote and r_lote.has_point(canto)
		dentro_patio = dentro_patio and r_patio.has_point(canto)
	if not dentro_lote and not dentro_patio:
		return "motivo_fora"
	if dentro_patio and not dentro_lote and str(Dados.peca(id).get("grupo", "salao")) == "cozinha":
		return "motivo_patio_cozinha"
	# 2º andar: só em cima da laje (dentro do lote) e nunca tampando o vão de uma escada
	var no_alto := centro.y > 2.5
	if no_alto and (not loja.tem_andar2() or not dentro_lote):
		return "motivo_fora"
	if (id == "escada" and (not dentro_lote or loja.andar_de(centro.y) >= loja.andares())) or (id == "elevador" and (no_alto or not dentro_lote)):
		return "motivo_escada_terreo"
	if no_alto:
		for e in loja.passagens(loja.andar_de(centro.y)):
			if e != objeto and _sobrepoe(centro, meia, giro, e.global_position, Vector2(e.tamanho.x, e.tamanho.z) / 2.0, e.rotation.y):
				return "motivo_escada"
	if id == "elevador":  # a porta dele precisa de 1 m livre na frente
		centro += Vector3(sin(giro), 0, cos(giro)) * 0.5
		meia.y += 0.5
	# 2) em cima de outra peça, ou na frente da porta (tapete, quadro e luminária pendurada não ocupam
	# o chão: passam por cima/atrás de tudo)
	var ignorar: Array = [objeto] + apoiados
	for outra in ([] if Construcao.nao_ocupa_chao(id) else loja.pecas):
		if outra in ignorar or not is_instance_valid(outra) or not outra.visible:
			continue
		if Construcao.nao_ocupa_chao(outra.id_peca):
			continue
		if absf(outra.position.y - centro.y) > 0.3:
			continue  # está em cima de algo (caixa no balcão), letreiro, verga, ou em outro andar
		if id == "parede" and Paredes.eh(outra):  # parede encosta em parede: quina, T e cruz valem
			var m := Paredes.conflito(Paredes.trecho_de(centro, giro, tamanho.x), Paredes.trecho(outra), false, outra.id_peca != "parede")
			if m != "":
				culpado = outra
				return m
			continue
		if outra == loja.porta:
			var meia_porta := Vector2(outra.tamanho.x / 2.0 + 0.2, 1.3)
			if _sobrepoe(centro, meia, giro, outra.global_position, meia_porta, outra.rotation.y):
				return "motivo_porta"
			continue
		var m2 := Vector2(outra.tamanho.x, outra.tamanho.z) / 2.0 - Vector2.ONE * FOLGA_SOBREPOR
		if _sobrepoe(centro, meia - Vector2.ONE * FOLGA_SOBREPOR, giro, outra.global_position, m2, outra.rotation.y):
			culpado = outra
			return "motivo_ocupado"
	# 3) alguém em pé ali
	var pessoas: Array = ([] if sem_jogador and not RegrasObra.loja_viva(loja) else [loja.jogador]) + loja.clientes
	if objeto == null or objeto != loja.chapa:
		pessoas += loja.funcionarios_nos  # mexendo na chapa, o cozinheiro vai junto
	if Construcao.nao_ocupa_chao(id):
		pessoas = []
	for p in pessoas:
		if is_instance_valid(p) and absf(p.global_position.y - centro.y) < 1.5 \
				and _dentro(p.global_position, centro, meia + Vector2.ONE * RAIO_PESSOA, giro):
			return "motivo_pessoa"
	# 4) de portas fechadas o caminho NÃO trava a construção (pedido do Diego): quem anda se adapta à loja
	# (Navegacao.caminho acha o melhor caminho e, se a passagem fechar de vez, a pessoa se espreme). Com a loja
	# aberta tem gente andando agora: não pode fechar passagem nem ocupar o lugar de quem está chegando.
	return RegrasObra.motivo_lugar(loja, objeto, id, tamanho, xf, not em_plano)


## Quadro: com parede inteira atrás (nem no ar, nem em cima de uma janela) e sem outro quadro no mesmo lugar.
func _validar_na_parede(xf: Transform3D) -> String:
	var f := Paredes.face(loja, xf.origin, tamanho.x, tamanho.z, xf.origin.y, 0.3)
	var giro := xf.basis.get_euler().y
	if f.is_empty() or absf(angle_difference(float(f["giro"]), giro)) > 0.1:
		return "motivo_sem_parede"
	var cat := Dados.peca(id)
	var de := float(cat.get("elevar", 0.0))
	for o in loja.pecas:
		if o == objeto or not is_instance_valid(o) or not o.visible or not Dados.peca(o.id_peca).get("na_parede", false) \
				or absf(o.position.y - xf.origin.y) > 0.3 or absf(angle_difference(o.rotation.y, giro)) > 0.1:
			continue
		var de2 := float(Dados.peca(o.id_peca).get("elevar", 0.0))
		var rel: Vector3 = xf.affine_inverse() * o.global_position
		if absf(rel.z) < 0.3 and absf(rel.x) < (tamanho.x + o.tamanho.x) / 2.0 - 0.06 and de < de2 + o.tamanho.y - 0.05 and de2 < de + tamanho.y - 0.05:
			culpado = o
			return "motivo_ocupado"
	return ""


## Porta ou janela: só vale encaixada numa parede, com a passagem livre dos dois lados.
func _validar_abertura(xf: Transform3D) -> String:
	if not sem_jogador:
		var jp := loja.jogador.global_position
		if Vector2(xf.origin.x - jp.x, xf.origin.z - jp.z).length() > DIST_MAX + 1.5:
			return "motivo_fora"
	encaixe = Paredes.encaixar(loja, xf.origin, tamanho.x, xf.origin.y, objeto, _de_onde)
	if encaixe["motivo"] != "":
		return encaixe["motivo"]
	if Vector2(encaixe["pos"].x - xf.origin.x, encaixe["pos"].z - xf.origin.z).length() > 0.05:
		return "motivo_porta_sem_parede"
	if id == DriveThru.ID:
		if loja.drive.tem() and loja.drive.janela != objeto:
			return "dt_ja_tem"
		var m := loja.drive.motivo_lugar(encaixe)
		if m != "":
			return m
	if Paredes.eh_porta(id) or id == DriveThru.ID:
		culpado = Paredes.na_frente(loja, encaixe, [objeto])
		if culpado != null:
			return "motivo_porta_bloqueada"
	return ""


## A pose da porta na parede mais perto de `mira` (solta no ar se não tem parede perto). Guarda o encaixe.
func pose_abertura(mira: Vector3, giro: float, y: float) -> Transform3D:
	encaixe = Paredes.encaixar(loja, mira, tamanho.x, y, objeto, _de_onde)
	if encaixe["motivo"] != "":
		return Transform3D(Basis(Vector3.UP, roundf(giro / (PI / 2.0)) * PI / 2.0), Vector3(mira.x, y, mira.z))
	# mantém o lado pra onde ela já estava virada
	var g := float(encaixe["giro"])
	if cos(giro - g) < -0.1:
		g += PI
	return Transform3D(Basis(Vector3.UP, g), encaixe["pos"])


## Ponto de uma peça, considerando que `objeto` (se for ela ou o suporte dela) iria pra `xf`.
func _ponto_simulado(obj: ObjetoLoja, nome: String, xf: Transform3D) -> Vector3:
	if obj == null:
		return Vector3.ZERO
	var p := loja.ponto_da_peca(obj, nome)
	if objeto != null and (obj == objeto or obj in apoiados):
		p = xf * (objeto.global_transform.affine_inverse() * p)
	p.y = 0.0
	return p


func _ocupada(obj: ObjetoLoja) -> bool:
	var meia := Vector2(obj.tamanho.x, obj.tamanho.z) / 2.0 + Vector2.ONE * OCUPADO
	for c in loja.clientes:
		if is_instance_valid(c) and c.estado != "saindo" \
				and _dentro(c.global_position, obj.global_position, meia, obj.rotation.y):
			return true
	return false


func _em_cima_de(obj: ObjetoLoja) -> Array:
	var res := []
	var meia := Vector2(obj.tamanho.x, obj.tamanho.z) / 2.0
	for o in loja.pecas:
		if o != obj and is_instance_valid(o) and o.position.y > 0.05 and o.position.y <= obj.tamanho.y + 0.05 \
				and _dentro(o.global_position, obj.global_position, meia, obj.rotation.y):
			res.append(o)
	return res


# --- Pose: mira, giro 360° e encaixes -----------------------------------------------

func _pose_desejada(j: Jogador) -> Transform3D:
	var frente := -j.global_transform.basis.z
	frente.y = 0.0
	frente = frente.normalized()
	var meia_prof := maxf(tamanho.x, tamanho.z) / 2.0
	var d_min := DIST_MIN + meia_prof * 0.6
	var d_max := DIST_MAX + meia_prof * 0.4
	var dist := d_max
	# onde a mira toca o chão
	var cam := j.camera.global_transform
	var raio := -cam.basis.z
	if raio.y < -0.05:
		var t := -(cam.origin.y - loja.chao_em(j.global_position)) / raio.y
		var toque := cam.origin + raio * t
		dist = Vector2(toque.x - j.global_position.x, toque.z - j.global_position.z).length()
	dist = clampf(dist, d_min, d_max)
	var pos := j.global_position + frente * dist
	pos.y = 0.0
	# vem virado pro jogador e acompanha o giro dele
	var giro := j.rotation.y
	if Construcao.vai_em_cima(id):
		return _pose_em_cima(j, pos)
	if Dados.peca(id).get("na_parede", false):
		return _na_parede(pos, j)
	if Paredes.eh_abertura(id):
		var y := loja.chao_em(j.global_position)
		var xf := pose_abertura(pos, giro, y)
		xf.origin.y -= y  # quem chamou soma a altura do andar
		return xf
	if Dados.peca(id).get("obra", false):
		return Paredes.pose(loja, pos, giro, tamanho.x, loja.chao_em(j.global_position), objeto)
	var emenda: Transform3D = loja.encaixe_da_peca(id, pos, giro, PI / 4.0)
	if emenda != Transform3D():
		return emenda
	var encaixou_vizinho := false
	var vizinho := _vizinho_igual(pos)
	if vizinho != null and _diferenca_mod(giro, vizinho.rotation.y, PI / 2.0) < PUXAR_GIRO:
		giro = _mais_perto_mod(giro, vizinho.rotation.y, PI / 2.0)
		# encosta do lado dele (girado 90°, a largura e a profundidade trocam)
		var minha := Vector2(tamanho.x, tamanho.z)
		if _diferenca_mod(giro, vizinho.rotation.y, PI) > 0.01:
			minha = Vector2(tamanho.z, tamanho.x)
		var vb := vizinho.global_transform.basis
		for lado in [vb.x * (vizinho.tamanho.x + minha.x) / 2.0, -vb.x * (vizinho.tamanho.x + minha.x) / 2.0,
				vb.z * (vizinho.tamanho.z + minha.y) / 2.0, -vb.z * (vizinho.tamanho.z + minha.y) / 2.0]:
			var cand: Vector3 = vizinho.global_position + lado
			cand.y = 0.0
			if cand.distance_to(pos) < PUXAR_POSICAO:
				pos = cand
				encaixou_vizinho = true
				break
	elif _diferenca_mod(giro, 0.0, PI / 2.0) < PUXAR_GIRO:
		giro = _mais_perto_mod(giro, 0.0, PI / 2.0)
	if not encaixou_vizinho:
		var xf := encostado(id, tamanho, pos, loja.chao_em(j.global_position), [objeto] + apoiados)
		if xf != Transform3D():
			return xf
		pos = _encostar_na_parede(pos, giro)
	return Transform3D(Basis(Vector3.UP, giro), pos)


## Vassoura, lixeira, estante de parede: perto de uma parede (original ou construída) encosta nela, de costas. Longe, fica solta
## onde o jogador quiser. Transform3D() = não é dessas peças ou não tem parede perto.
func encostado(p_id: String, tam: Vector3, pos: Vector3, y: float, fora: Array) -> Transform3D:
	var cat := Dados.peca(p_id)
	if not cat.get("encosta", false):
		return Transform3D()
	var area: Array = cat.get("area_obra", [tam.x, tam.y, tam.z])
	var f := Paredes.face(loja, pos, float(area[0]), float(area[2]), y, PUXAR_ENCOSTO, Vector3.INF, fora, true)
	if f.is_empty():
		return Transform3D()
	return Transform3D(Basis(Vector3.UP, f["giro"]), (f["pos"] as Vector3) * Vector3(1, 0, 1))


func _vizinho_igual(pos: Vector3) -> ObjetoLoja:
	var melhor: ObjetoLoja = null
	var melhor_d := maxf(tamanho.x, tamanho.z) + 1.0
	for o in loja.pecas:
		if o == objeto or not is_instance_valid(o) or o.id_peca != id or not o.visible:
			continue
		var d := Vector2(o.global_position.x - pos.x, o.global_position.z - pos.z).length()
		if d < melhor_d:
			melhor_d = d
			melhor = o
	return melhor


static func nao_ocupa_chao(p_id: String) -> bool:
	var cat := Dados.peca(p_id)
	return cat.get("livre", false) or cat.get("na_parede", false) or cat.get("em_cima", false)


static func vai_em_cima(p_id: String) -> bool:
	return bool(Dados.peca(p_id).get("em_cima", false))


## Quadro, TV, placa: vai pra parede que o jogador está olhando, original ou construída, de costas pra ela.
## (a frente dos modelos é +Z: giro 0 olha pra +Z, ou seja, de costas pra parede do fundo)
func _na_parede(pos: Vector3, j: Jogador) -> Transform3D:
	var y := loja.chao_em(j.global_position)
	var f := Paredes.face(loja, pos, tamanho.x, tamanho.z, y, INF, j.global_position)
	if not f.is_empty():
		return Transform3D(Basis(Vector3.UP, f["giro"]), (f["pos"] as Vector3) * Vector3(1, 0, 1))
	var r := loja.retangulo_lote()
	var meia := tamanho.z / 2.0
	var largura := tamanho.x / 2.0
	var opcoes := [
		[pos.z - r.position.y, 0.0, Vector3(clampf(pos.x, r.position.x + largura, r.end.x - largura), 0, r.position.y + meia)],
		[r.end.y - pos.z, PI, Vector3(clampf(pos.x, r.position.x + largura, r.end.x - largura), 0, r.end.y - meia)],
		[pos.x - r.position.x, PI / 2.0, Vector3(r.position.x + meia, 0, clampf(pos.z, r.position.y + largura, r.end.y - largura))],
		[r.end.x - pos.x, -PI / 2.0, Vector3(r.end.x - meia, 0, clampf(pos.z, r.position.y + largura, r.end.y - largura))],
	]
	opcoes.sort_custom(func(a, b): return a[0] < b[0])
	# ao longo da parede, anda de PASSO_PAREDE em PASSO_PAREDE (o lugarzinho não fica "em qualquer lugar")
	var p: Vector3 = opcoes[0][2]
	if absf(sin(float(opcoes[0][1]))) < 0.5:
		p.x = clampf(snappedf(p.x, PASSO_PAREDE), r.position.x + largura, r.end.x - largura)
	else:
		p.z = clampf(snappedf(p.z, PASSO_PAREDE), r.position.y + largura, r.end.y - largura)
	return Transform3D(Basis(Vector3.UP, opcoes[0][1]), p)


# --- Em cima de mesa, balcão e bancada (grade da Superficie) ------------------------------

const PASSO_PAREDE := 0.25
const PUXAR_ENCOSTO := 0.6  # a esta distância da parede, vassoura e lixeira encostam sozinhas
const ALCANCE_EM_CIMA := 2.6


## Mira no tampo: acha a superfície, encaixa o item nos quadradinhos (girado de 90 em 90° com o
## jogador) e devolve a pose. Sem tampo na mira, o fantasma fica no chão à frente (vermelho).
func _pose_em_cima(j: Jogador, no_chao: Vector3) -> Transform3D:
	superficie_alvo = null
	_encaixe = {}
	var ponto := Vector3.ZERO
	var cam := j.camera
	if cam != null and cam.is_inside_tree():
		var q := PhysicsRayQueryParameters3D.create(cam.global_position,
			cam.global_position - cam.global_basis.z * (ALCANCE_EM_CIMA + 0.8), 1 | CAMADA_MOVEL)
		var fora: Array[RID] = [j.get_rid()]
		for o in [objeto] + apoiados:
			if o != null and is_instance_valid(o):
				fora.append((o as CollisionObject3D).get_rid())
		q.exclude = fora
		var hit := cam.get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			ponto = hit["position"]
			var col: Object = hit["collider"]
			if Superficie.tem(col as Node) and loja.pecas.has(col):
				superficie_alvo = col as ObjetoLoja
			else:
				superficie_alvo = Superficie.embaixo_de(loja, ponto + Vector3(0, 0.02, 0), [objeto])
	if superficie_alvo == null:
		_mostrar_grade(null)
		return Transform3D(Basis(Vector3.UP, j.rotation.y), Vector3(no_chao.x, 0, no_chao.z))
	var s := superficie_alvo
	var quarto := posmod(roundi((j.rotation.y - s.global_rotation.y) / (PI / 2.0)), 4)
	_encaixe = Superficie.encaixar(s, ponto, Vector2(tamanho.x, tamanho.z), quarto)
	var giro := s.global_rotation.y + quarto * PI / 2.0
	return Transform3D(Basis(Vector3.UP, giro), _encaixe["pos"])


func _validar_em_cima(xf: Transform3D) -> String:
	var s := superficie_alvo
	if s == null or not is_instance_valid(s) or _encaixe.is_empty():
		_mostrar_grade(null)
		return "motivo_superficie"
	if s in apoiados:
		return "motivo_superficie"
	var jp := loja.jogador.global_position
	if Vector2(xf.origin.x - jp.x, xf.origin.z - jp.z).length() > ALCANCE_EM_CIMA:
		_mostrar_grade(s)
		return "motivo_fora"
	if not _encaixe["ok"]:
		_mostrar_grade(s)
		return "motivo_nao_cabe"
	var ocup := Superficie.ocupadas(loja, s, [objeto] + apoiados)
	var ok := Superficie.livre(ocup, _encaixe["i"], _encaixe["j"], _encaixe["tam"])
	_mostrar_grade(s, ocup, ok)
	return "" if ok else "motivo_ocupado"


## Os quadradinhos do tampo: brancos livres, escuros ocupados, e o lugar do item verde (ou vermelho).
func _mostrar_grade(s: ObjetoLoja, ocup: Dictionary = {}, ok := true) -> void:
	if s == null:
		if _grade != null:
			_grade.visible = false
		return
	if _grade == null:
		_grade = Node3D.new()
		_grade.name = "Grade"
		add_child(_grade)
	var g := Superficie.grade(s)
	if _grade_de != s or _grade.get_child_count() != int(g["nx"]) * int(g["nz"]):
		for c in _grade.get_children():
			c.queue_free()
		var quad := PlaneMesh.new()
		quad.size = Vector2.ONE * (Superficie.CELULA - 0.03)
		for i in int(g["nx"]):
			for jj in int(g["nz"]):
				var mi := MeshInstance3D.new()
				mi.mesh = quad
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mi.position = Superficie.centro_local(g, i, jj, Vector2i.ONE) + Vector3(0, 0.006, 0)
				mi.set_meta("celula", Vector2i(i, jj))
				_grade.add_child(mi)
		_grade_de = s
	_grade.global_transform = s.global_transform
	_grade.visible = true
	for mi in _grade.get_children():
		var c: Vector2i = mi.get_meta("celula", Vector2i.ZERO)
		var no_item := not _encaixe.is_empty() and c.x >= int(_encaixe["i"]) and c.y >= int(_encaixe["j"]) \
			and c.x < int(_encaixe["i"]) + (_encaixe["tam"] as Vector2i).x and c.y < int(_encaixe["j"]) + (_encaixe["tam"] as Vector2i).y
		var mat := _mat_celula
		if no_item and _encaixe.get("ok", false):
			mat = _mat_ok if ok else _mat_ruim
		elif ocup.has(c):
			mat = _mat_celula_ocupada
		(mi as MeshInstance3D).material_override = mat


## Mantém dentro da loja e, se estiver perto, encosta na parede.
func _encostar_na_parede(pos: Vector3, giro: float) -> Vector3:
	var c := absf(cos(giro))
	var s := absf(sin(giro))
	var hx := c * tamanho.x / 2.0 + s * tamanho.z / 2.0
	var hz := s * tamanho.x / 2.0 + c * tamanho.z / 2.0
	var r := loja.retangulo_lote()
	if pos.x - hx < r.position.x + PUXAR_PAREDE:
		pos.x = r.position.x + hx
	elif pos.x + hx > r.end.x - PUXAR_PAREDE:
		pos.x = r.end.x - hx
	if pos.z - hz < r.position.y + PUXAR_PAREDE:
		pos.z = r.position.y + hz
	elif pos.z + hz > r.end.y - PUXAR_PAREDE:
		pos.z = r.end.y - hz
	return pos


static func _diferenca_mod(a: float, b: float, passo: float) -> float:
	var d := fposmod(a - b, passo)
	return minf(d, passo - d)


static func _mais_perto_mod(a: float, b: float, passo: float) -> float:
	return b + roundf((a - b) / passo) * passo


# --- Geometria 2D (plano XZ) ----------------------------------------------------------

## Eixos locais de uma peça girada em Y, no plano (x, z).
static func _eixos(giro: float) -> Array[Vector2]:
	return [Vector2(cos(giro), -sin(giro)), Vector2(sin(giro), cos(giro))]


static func _cantos(centro: Vector3, meia: Vector2, giro: float) -> Array[Vector2]:
	var e := _eixos(giro)
	var c := Vector2(centro.x, centro.z)
	var res: Array[Vector2] = []
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			res.append(c + e[0] * meia.x * sx + e[1] * meia.y * sz)
	return res


static func _dentro(p: Vector3, centro: Vector3, meia: Vector2, giro: float) -> bool:
	var e := _eixos(giro)
	var rel := Vector2(p.x - centro.x, p.z - centro.z)
	return absf(rel.dot(e[0])) <= meia.x and absf(rel.dot(e[1])) <= meia.y


## Duas caixas giradas se sobrepõem? (teorema do eixo separador)
static func _sobrepoe(c1: Vector3, m1: Vector2, g1: float, c2: Vector3, m2: Vector2, g2: float) -> bool:
	var e1 := _eixos(g1)
	var e2 := _eixos(g2)
	var d := Vector2(c2.x - c1.x, c2.z - c1.z)
	for eixo in [e1[0], e1[1], e2[0], e2[1]]:
		var r1 := m1.x * absf(e1[0].dot(eixo)) + m1.y * absf(e1[1].dot(eixo))
		var r2 := m2.x * absf(e2[0].dot(eixo)) + m2.y * absf(e2[1].dot(eixo))
		if absf(d.dot(eixo)) >= r1 + r2:
			return false
	return true


# --- Fantasma ---------------------------------------------------------------------------

func _criar_fantasma() -> void:
	if _fantasma != null:
		_fantasma.queue_free()
	_fantasma = Node3D.new()
	_fantasma.name = "Fantasma"
	add_child(_fantasma)
	var cat := Dados.peca(id)
	var opcoes := loja.opcoes_peca(cat)
	var v := Visuais.modelo(str(cat.get("categoria", "loja")), loja.modelo_da_peca(id), Jogo.ramo, tamanho, opcoes) if not cat.has("porta") \
		else PortaParede.desenhar(id, opcoes, tamanho)
	if v.name != "Placeholder" and opcoes.has("escala"):
		v.scale = opcoes["escala"]
	v.position.y += float(opcoes.get("elevar", 0.0))
	_fantasma.add_child(v)
	# a "pegada" no chão, pra ver bem onde encosta
	var base := MeshInstance3D.new()
	var caixa := BoxMesh.new()
	caixa.size = Vector3(tamanho.x, 0.02, tamanho.z)
	base.mesh = caixa
	base.position.y = 0.012
	_fantasma.add_child(base)
	_pintar(true)


func _pintar(ok: bool) -> void:
	if _fantasma == null:
		return
	var mat := _mat_ok if ok else _mat_ruim
	for g in _fantasma.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).material_override = mat
		(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Uma peça de cada material do modo de montar, pra tela de carregamento preparar (Carregamento).
func amostra(pai: Node3D) -> void:
	for m in [_mat_ok, _mat_ruim]:
		var mi := MeshInstance3D.new()
		mi.mesh = BoxMesh.new()
		(mi.mesh as BoxMesh).size = Vector3.ONE * 0.1
		mi.material_override = m
		pai.add_child(mi)


func _material(cor: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.no_depth_test = false
	return m


func _limpar() -> void:
	if _fantasma != null:
		_fantasma.queue_free()
		_fantasma = null
	_mostrar_grade(null)
	superficie_alvo = null
	_encaixe = {}
	encaixe = {}
	_de_onde = {}
	id = ""
	objeto = null
	apoiados = []
	motivo = ""


func _atualizar_entrada(o: ObjetoLoja) -> void:
	if not o.has_meta("dados"):
		return
	var d: Dictionary = o.get_meta("dados")
	d["pos"] = [snappedf(o.global_position.x, 0.01), snappedf(o.global_position.y, 0.01), snappedf(o.global_position.z, 0.01)]
	d["giro"] = snappedf(rad_to_deg(o.rotation.y), 0.1)
	d.erase("rot")
