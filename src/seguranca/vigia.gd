class_name Vigia
extends Ajudante
## O vigia da loja: ronda, repara em quem não está comprando, encosta do lado (muita gente desiste só com isso) e, se alguém corre
## com alguma coisa, corre atrás. Vigilância = até onde repara; velocidade = se alcança; atendimento = se resolve na conversa.

var _alvo: Intruso = null
var _acelera := 1.0
var _refaz := 0.0
var _passeia := 0.0


func preparar(p_loja: Node, p_dados: Dictionary) -> void:
	super(p_loja, p_dados)
	var bone := _corpo.find_child("bone", true, false) as MeshInstance3D
	if bone != null and bone.material_override is StandardMaterial3D:  # farda: boné escuro, não a cor sorteada
		(bone.material_override as StandardMaterial3D).albedo_color = Color("#2B3040")


func enxerga(l: Node3D) -> bool:
	if estado == "dormindo" or not is_inside_tree():
		return false
	var c: Dictionary = Seguranca.cfg()["vigia"]
	var longe := float(c["ve"]) + float(c["ve_por_ponto"]) * Carreira.atributo(dados, "vigilancia")
	return loja.seguranca._ve(global_position, -global_basis.z, l.global_position, longe, -0.1)


func posto() -> Vector3:
	var p: Vector3 = loja.porta_entrada
	return loja.ponto_livre_perto(Vector3(p.x + 1.3, loja.chao_em(p), p.z - 1.0))


func _andar(delta: float) -> void:
	super(delta * _acelera)


func _rotina(andando: bool) -> void:
	_refaz -= get_process_delta_time()
	if is_instance_valid(_alvo) and not _alvo._acabou:
		_cuidar()
		return
	_alvo = null
	_acelera = 1.0
	estado = "livre"
	_rotulo.text = _titulo()
	if _refaz <= 0.0:
		_refaz = 0.3
		_reparar()
	if _alvo != null or andando:
		return
	_passeia -= get_process_delta_time() + 0.0
	if Jogo.fase in ["aberta", "fechando"] and _passeia <= 0.0:
		_passeia = _rng.randf_range(3.0, 6.0)
		var ponto: Vector3 = loja.ponto_pedido + loja.frente_balcao * _rng.randf_range(1.5, 5.0) + Vector3(_rng.randf_range(-3.0, 3.0), 0, 0)
		_ir(posto() if _rng.randf() < 0.4 else loja.ponto_livre_perto(Vector3(ponto.x, loja.chao_em(ponto), ponto.z)), Callable())
	elif Jogo.fase == "fechada" and global_position.distance_to(posto()) > 0.4:
		_ir(posto(), Callable(), true)


func _reparar() -> void:
	for g in loja.seguranca.gente:
		if not is_instance_valid(g) or g._acabou:
			continue
		if g is Ladrao:
			var corre: bool = g.descoberto and not g.saque.is_empty() and global_position.distance_to(g.global_position) < 14.0
			if corre or (g.estado in ["espiando", "pegando", "de_fininho", "indo_pegar"] and enxerga(g)):
				_alvo = g
		elif g is Arruaceiro and not g._espantado and g.estado in ["indo", "aprontando"]:
			_alvo = g
		elif g is Bigode and g.descoberto and not g.estado == "saindo":
			_alvo = g
		if _alvo != null:
			estado = "ocupado"
			_ao_chegar = Callable()
			return


func _cuidar() -> void:
	var c: Dictionary = Seguranca.cfg()["vigia"]
	var correndo: bool = _alvo.correndo
	var ve := float(c["corre"]) + float(c["corre_por_ponto"]) * Carreira.atributo(dados, "velocidade")
	_acelera = (ve if correndo else 2.6) * _mult_tempo() / VELOCIDADE
	_rotulo.text = _titulo() + "\n" + Dados.t("seg_vigia_atras" if correndo else "seg_vigia_olho")
	var d := global_position.distance_to(_alvo.global_position)
	if _alvo.estado == "saindo":
		_alvo = null
		_rota.clear()
		return
	if _refaz <= 0.0:
		_refaz = 0.3
		var fora: bool = not loja.retangulo_lote().has_point(Vector2(_alvo.global_position.x, _alvo.global_position.z))
		var eu_fora: bool = not loja.retangulo_lote().has_point(Vector2(global_position.x, global_position.z))
		_rota = [_alvo.global_position] as Array[Vector3] if fora and eu_fora else loja.caminho(global_position, _alvo.global_position)
	if d > 1.25:
		return
	_rota.clear()
	var quem := _alvo
	_alvo = null
	_acelera = 1.0
	if quem is Ladrao:
		if not quem.saque.is_empty():
			quem.descobrir()
			quem.segurado("vigia")
			Carreira.fez(dados, "vigiar")
		elif quem.tonto <= 0.0 and quem.estado != "fugindo":
			quem.suspeita = 1.0
			quem._desistir()
			loja.seguranca.espantado(quem, "vigia")
			Carreira.fez(dados, "vigiar")
	elif quem is Arruaceiro:
		if _rng.randf() < 0.45 + Carreira.atributo(dados, "atendimento") * 0.006:
			quem.espantar("vigia")
			Carreira.fez(dados, "vigiar")
		else:
			_refaz = 1.5  # ele não deu bola: insiste daqui a pouco
	elif quem is Bigode:
		quem.segurado("vigia")
		Carreira.fez(dados, "vigiar")
