class_name Cambalhota
extends Node
## A vassourada em quem não tem corpo de verdade: gente e carro da rua (que são só um desenho no MultiMesh), carro do drive-thru e
## móvel pequeno. Quem apanhou guarda a cambalhota e aplica por cima do próprio lugar (`aplicar`), então o trânsito, a rota e a
## planta nunca saem do lugar: o absurdo é só o que se vê, e sempre termina onde começou.

const DUROU := {"carro": 1.55, "pessoa": 3.1, "movel": 0.8}

var tipo := "carro"
var alvo: Object = null  # Carro, Pessoa ou Node3D
var chave: Variant = null  # carro parado no meio-fio (vida.petelecos)
var vida: VidaCidade
var _dir := Vector3.FORWARD  # no espaço de quem apanhou
var _t := 0.0
var _voltas := 1.0
var _lado := 1.0
var _longe := 3.0
var _altura := 1.0
var _antes := Transform3D()  # Node3D: o lugar dele sem a cambalhota
var _posto := Transform3D()
var _caiu := false


static func em(loja: Loja, p_tipo: String, p_alvo: Object, dir_mundo: Vector3, forca := 1.0, p_chave: Variant = null) -> Cambalhota:
	var c := Cambalhota.new()
	c.tipo = p_tipo
	c.alvo = p_alvo
	c.chave = p_chave
	c.vida = loja.vida
	c._lado = [-1.0, 1.0].pick_random()
	c._voltas = 1.0 if p_tipo != "pessoa" else 2.0
	c._longe = {"carro": 0.0, "pessoa": 2.6 + 0.9 * forca, "movel": 0.0}[p_tipo]
	c._altura = {"carro": 1.9, "pessoa": 1.3, "movel": 0.5}[p_tipo] * (0.4 if Acesso.calma else 1.0)
	c.process_priority = 100  # depois de quem mexe no alvo neste quadro
	loja.add_child(c)
	if p_alvo is Node3D:
		c._antes = (p_alvo as Node3D).transform
		c._posto = c._antes
		c._dir = dir_mundo
		(p_alvo as Node3D).set_meta("cambalhota", true)
	else:
		c._dir = loja.vida.transform.basis.inverse() * dir_mundo
		if p_chave != null:
			loja.vida.petelecos[p_chave] = c
		else:
			p_alvo.set("cambalhota", c)
	return c


func _process(delta: float) -> void:
	_t += delta
	var k := _t / float(DUROU[tipo])
	var no := alvo as Node3D
	if alvo != null and alvo is Node and not is_instance_valid(alvo) or k >= 1.0:
		queue_free()
		return
	if not _caiu and k >= (0.8 if tipo == "carro" else (0.72 if tipo == "movel" else 0.3)):
		_caiu = true
		_bater_no_chao()
	if no != null:
		if no.transform != _posto:
			_antes = no.transform  # ele andou por conta própria
		_posto = aplicar(_antes)
		no.transform = _posto
	elif alvo is Pessoa:
		var p := alvo as Pessoa
		if k > 0.68:  # correndo de volta
			p.fase = fposmod(p.fase + delta * 15.0, TAU)
			p.forca = 1.0


func _bater_no_chao() -> void:
	var onde := _onde()
	Efeitos.poeira(get_parent(), onde)
	Visuais.tocar_em("mola" if tipo != "carro" else "caixa_batendo", onde, -3.0, 0.8 if tipo == "carro" else 1.1)
	if tipo == "carro":
		Visuais.tocar_em("buzina", onde + Vector3.UP, -3.0, randf_range(1.15, 1.35))


func _onde() -> Vector3:
	if alvo is Node3D:
		return (alvo as Node3D).global_position
	if alvo is Carro:
		return vida.no_mundo((alvo as Carro).meio())
	if alvo is Pessoa:
		return vida.no_mundo((alvo as Pessoa).pos)
	return vida.no_mundo(Vector2(chave.x, chave.y))


## O lugar de sempre com a cambalhota por cima.
func aplicar(t: Transform3D) -> Transform3D:
	var k := clampf(_t / float(DUROU[tipo]), 0.0, 1.0)
	return _pessoa(t, k) if tipo == "pessoa" else _pulo(t, k)


## Carro e móvel: decola, dá um parafuso e volta amassando a suspensão.
func _pulo(t: Transform3D, k: float) -> Transform3D:
	var no_ar := 0.8 if tipo == "carro" else 0.72
	var b := t.basis
	var o := t.origin
	if k < no_ar:
		var f := k / no_ar
		var meio := 0.62 if tipo == "carro" else 0.35
		o.y += _altura * 4.0 * f * (1.0 - f)
		var g := smoothstep(0.0, 1.0, f) * TAU
		if not Acesso.calma:
			var r := Basis(Vector3.UP, g * _lado) * b.orthonormalized() * (Basis(Vector3.BACK, g * _lado) if tipo == "carro" else Basis())
			o += Vector3.UP * meio - r * (Vector3.UP * meio)
			b = r * b.orthonormalized().inverse() * b
	else:
		var f := (k - no_ar) / (1.0 - no_ar)
		var amassa := sin(f * PI * 2.5) * (1.0 - f) * 0.22
		b = Basis.from_scale(Vector3(1.0 + amassa * 0.5, 1.0 - amassa, 1.0 + amassa * 0.5)) * b
	return Transform3D(b, o)


## Gente da rua: voa em arco dando cambalhota, quica, fica estatelada, levanta e volta correndo.
func _pessoa(t: Transform3D, k: float) -> Transform3D:
	var plano := (_dir * Vector3(1, 0, 1)).normalized()
	var eixo := plano.cross(Vector3.UP) * -1.0
	var meio := 0.6
	var sai := clampf(k / 0.3, 0.0, 1.0)
	var o := t.origin + plano * _longe * (1.0 - pow(1.0 - sai, 1.6))
	var r := Basis()
	if k < 0.3:
		o.y += _altura * absf(sin(sai * PI * 1.5)) * (1.0 - sai * 0.65)
		r = Basis(eixo, sai * (TAU * _voltas + PI * 0.5) * (0.12 if Acesso.calma else 1.0))
		o.y += meio * (1.0 - sai) + 0.14 * sai
		o -= r * (Vector3.UP * meio)
		return Transform3D(r * t.basis, o)
	if k < 0.56:
		r = Basis(eixo, PI * 0.5)
		return Transform3D(r * t.basis, o + Vector3.UP * 0.14 - r * (Vector3.UP * meio))
	if k < 0.68:
		var f := smoothstep(0.0, 1.0, (k - 0.56) / 0.12)
		r = Basis(eixo, PI * 0.5 * (1.0 - f))
		return Transform3D(r * t.basis, o + Vector3.UP * lerpf(0.14, meio, f) - r * (Vector3.UP * meio))
	var v := (k - 0.68) / 0.32
	var frente := Basis(Vector3.UP, atan2(plano.x, plano.z))  # de costas pra onde voou: correndo de volta
	return Transform3D(frente.scaled_local(t.basis.get_scale()) if v < 0.92 else t.basis, t.origin + plano * _longe * (1.0 - v))


func _exit_tree() -> void:
	if chave != null and vida != null and is_instance_valid(vida):
		vida.petelecos.erase(chave)
	elif is_instance_valid(alvo):
		if alvo is Node3D:
			var no := alvo as Node3D
			if no.transform == _posto:
				no.transform = _antes
			no.remove_meta("cambalhota")
		else:
			alvo.set("cambalhota", null)
			if alvo is Pessoa:
				(alvo as Pessoa).forca = 0.0
