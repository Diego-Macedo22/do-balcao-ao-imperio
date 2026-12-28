class_name CorpoVida
extends StaticBody3D
## O corpo emprestado de quem está perto do jogador (gente ou bicho): dá pra esbarrar, cumprimentar e fazer carinho.
## São poucos e trocam de dono; quem está longe é só desenho.

var vida: VidaCidade
var quem: RefCounted = null
var _forma := CollisionShape3D.new()
var _capsula := CapsuleShape3D.new()


func _ready() -> void:
	collision_mask = 0
	collision_layer = 0
	_forma.shape = _capsula
	add_child(_forma)


func vestir(p: RefCounted) -> void:
	if p == quem:
		return
	quem = p
	if quem == null:
		collision_layer = 0
		return
	var bicho := quem is Bicho
	_capsula.radius = 0.2 if bicho else 0.24
	_capsula.height = 0.5 if bicho else 1.4
	_forma.position.y = _capsula.height * 0.5
	collision_layer = 2 if bicho else 3
	acompanhar()


func acompanhar() -> void:
	if quem == null:
		return
	if quem is Pessoa:
		var p := quem as Pessoa
		if not p.visivel():
			vestir(null)
			return
		position = Vector3(p.pos.x, p.y, p.pos.y)
		# parado no lugar do jogador empurraria os dois: aí o corpo só serve pra conversar
		collision_layer = 2 if p.pos.distance_to(vida.jogador_no_mapa) < 0.56 else 3
	else:
		var b := quem as Bicho
		position = Vector3(b.pos.x, b.y, b.pos.y)


func acao(_j: Jogador) -> String:
	if quem is Pessoa:
		var p := quem as Pessoa
		return Dados.t(vida.praia.convite(p)) if p.estado == Pessoa.CENA and vida.praia.convite(p) != "" else (Dados.t("vida_cumprimentar") if p.falou < 10.0 else "")
	if quem is Bicho:
		return Dados.t("vida_carinho_" + (quem as Bicho).especie) if (quem as Bicho).carinho <= 0.0 else ""
	return ""


func interagir(j: Jogador) -> void:
	if quem is Pessoa:
		var p := quem as Pessoa
		if p.estado == Pessoa.CENA and vida.praia.tocar(p, j):
			return
		vida.povo.cumprimentar(p, vida.jogador_no_mapa)
		var n := absi(hash(p.modelo + str(Time.get_ticks_msec() / 4000)))
		var chave := "vida_oi_" + ("noite" if vida.noite() > 0.5 else ("praia" if p.banhista or p.estado == Pessoa.CENA else ("pet" if p.pet != null and n % 2 == 0 else "dia"))) + "_%d" % (n % 3 + 1)
		vida.dizer(position + Vector3(0, 1.75 * p.escala, 0), Dados.t(chave))
		Visuais.tocar_em("resmungo_feliz", global_position + Vector3.UP * 1.4, -4.0, 1.25 if p.crianca else 1.0)
	elif quem is Bicho:
		var b := quem as Bicho
		var chave := vida.bichos.carinho(b)
		vida.dizer(position + Vector3(0, 0.75 * b.escala, 0), Dados.t(chave))
		Efeitos.brilho(self, global_position + Vector3(0, 0.45, 0))
		if b.especie == "cachorro":
			vida.latir(b)
		else:
			vida.miar(b)
