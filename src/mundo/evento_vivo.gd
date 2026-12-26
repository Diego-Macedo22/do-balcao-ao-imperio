class_name EventoVivo
extends Node3D
## Um acontecimento curto na loja: objetivo, tempo e prêmio, sem castigo pra quem não consegue. Cada um é um arquivo em
## src/mundo/eventos/; o que ele põe no mundo é filho dele (some junto) e o que ele muda na loja volta em `desfazer`.

var id := ""
var mundo: MundoVivo
var loja: Loja
var cfg: Dictionary
var tempo := 60.0
var resta := 60.0
var n := 0.0
var meta := 1
var avisa_fim := true
var _acabou := false


func preparar(p_id: String, p_mundo: MundoVivo) -> void:
	id = p_id
	name = "Evento_" + id
	mundo = p_mundo
	loja = mundo.loja
	cfg = Missoes.dados()["eventos"][id]
	tempo = float(cfg["tempo"])
	resta = tempo
	meta = Missoes._meta_do_nivel(cfg["meta"])


## Põe as coisas no lugar.
func comecar() -> void:
	pass


## A cada 0,25 s.
func passo(_dt: float) -> void:
	pass


## Alguma coisa aconteceu na loja (Missoes.contar).
func contou(_tipo: String, _d: Dictionary) -> void:
	pass


## Devolve a loja como estava.
func desfazer() -> void:
	pass


## Pra onde a seta aponta (null = pra lugar nenhum).
func alvo() -> Variant:
	return null


func texto() -> String:
	return Dados.t("mv_ev_%s_obj" % id, {"n": mini(int(n), meta), "m": meta})


func andar(dt: float) -> void:
	resta -= dt
	if resta <= 0.0:
		mundo.terminar_evento(false)
	else:
		passo(dt)


func somar(k := 1.0) -> void:
	if _acabou:
		return
	n += k
	mundo.cartao.pulsar()
	if n >= meta:
		mundo.terminar_evento(true)


func encerrar() -> void:
	if not _acabou:
		_acabou = true
		desfazer()


# --- Lugares --------------------------------------------------------------------------------------

## Cantos do salão onde se anda (o lado do freguês), espalhados.
func pontos_do_salao(quantos: int, folga := 1.0) -> Array[Vector3]:
	var livres: Array[Vector3] = loja._area_sujeira.duplicate()
	if livres.is_empty():
		livres = loja.nav.celulas_livres_em(loja.retangulo_lote().grow(-0.6))
	livres = livres.filter(func(p): return loja.nav.ligado(loja.porta_entrada, p))
	livres.shuffle()
	var r: Array[Vector3] = []
	for f in [folga, folga * 0.5, 0.0]:
		for p in livres:
			if r.size() < quantos and not r.has(p) and r.all(func(q): return q.distance_to(p) >= f):
				r.append(p)
	return r


## Um lugar na calçada da frente, do lado da porta, sem nada em cima.
func ponto_da_calcada(largo: float, fundo: float) -> Vector3:
	var z := loja.retangulo_lote().end.y
	var forma := BoxShape3D.new()
	forma.size = Vector3(largo, 1.2, fundo)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = forma
	q.collision_mask = 1
	for x in [4.6, -4.6, 5.8, -5.8, 3.4, -3.4, 7.2, -7.2]:
		for dz in [2.2, 1.6, 3.0]:
			var p := Vector3(x, loja.altura_do_chao(Vector3(x, 0, z + dz)), z + dz)
			q.transform = Transform3D(Basis(), p + Vector3(0, 0.85, 0))
			if get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
				return p
	return Vector3(4.6, 0, z + 2.2)


func pino(icone: String, onde: Vector3, pai: Node3D = self) -> Sprite3D:
	var s := Sprite3D.new()
	s.texture = Visuais.icone(icone)
	s.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	s.pixel_size = 0.0022
	s.offset = Vector2(0, 124)  # `onde` é a ponta
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	s.position = onde
	pai.add_child(s)
	return s
