class_name AlvoBigode
extends StaticBody3D
## Um pedaço de um golpe do Seu Bigode em que dá pra tocar ou bater: o monte de terra, o presente, a barraca, ou ele mesmo dentro disso.
## Só repassa pro GolpeBigode. Ninguém esbarra nele (camada 2: só a mira do jogador).

var golpe: GolpeBigode
var _boneco: Node3D  # quando é ele (outro nome que não `_corpo`: o Tombo não arranca ninguém do buraco nem da barraca)
var _visual: Node3D


static func criar(g: GolpeBigode, onde: Vector3, tam: Vector3, coisa: String, eh_ele := false) -> AlvoBigode:
	var a := AlvoBigode.new()
	a.golpe = g
	a.collision_layer = 2
	a.collision_mask = 0
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = tam
	cs.shape = b
	cs.position.y = tam.y / 2.0
	a.add_child(cs)
	if eh_ele:
		a._boneco = Visuais.modelo("personagem", "seu_bigode", "", Vector3(0.6, 1.6, 0.6))
		a._visual = a._boneco
		a.add_to_group(Arremessaveis.GENTE)
		Visuais.animar(a._boneco, "parado")
	else:
		a._visual = CoisasBigode.fazer(coisa)
	a.add_child(a._visual)
	g.add_child(a)
	a.global_position = onde
	return a


func virar(y: float) -> void:
	rotation.y = y


## Dentro do buraco: de capacete, e só do peito pra cima fica pra fora (o resto está embaixo do chão).
func no_buraco() -> void:
	var n := Figurino.na_cabeca(_boneco)
	if n != null:
		n.add_child(CoisasBigode.fazer("capacete"))
	_boneco.position.y = -1.75
	_boneco.visible = false
	collision_layer = 0


func subir(sim: bool) -> void:
	collision_layer = 2 if sim else 0
	if sim:
		_boneco.visible = true
	var tw := _boneco.create_tween()
	tw.tween_property(_boneco, "position:y", -0.42 if sim else -1.75, 0.28).set_trans(Tween.TRANS_BACK if sim else Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if not sim:
		tw.tween_callback(func(): _boneco.visible = false)


func tremer(quanto: float) -> void:
	if _visual != null:
		_visual.rotation.z = sin(Time.get_ticks_msec() * 0.03) * quanto


func acao(_j: Jogador) -> String:
	return golpe.texto_de(self)


func interagir(j: Jogador) -> void:
	golpe.mexeu(self, j)


func ponto_de_encaixe(_item: Dictionary) -> Vector3:
	return global_position + Vector3(0, 0.7, 0)


func levar_pancada(_item: Dictionary, _de: Vector3, _forca: float, quem: Node) -> void:
	golpe.mexeu(self, quem, true)


func ser_lancado(_dir: Vector3, _cfg: Dictionary, _forca: float, quem: Node) -> void:
	golpe.mexeu(self, quem, true)
