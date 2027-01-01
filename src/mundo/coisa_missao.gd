class_name CoisaMissao
extends Node3D
## Uma coisa de missão na rua: a pessoa que pede (ou recebe), o objeto perdido, o lugar da foto ou o ponto a visitar.
## O pino fica sempre; o corpo só existe com o jogador perto (MundoVivo chama `perto`).

const ALTURA_PINO := 1.85  # a ponta do pino
const MODELOS := {"gato": "res://assets/modelos/mundo/gato.glb", "carteira": "res://assets/modelos/mundo/carteira.glb", "caderno": "res://assets/modelos/mundo/caderno.glb",
	"bola": "res://assets/modelos/produtos/esportes/bola_campo.glb"}

var loja: Loja
var papel := ""  # oferta, entregar, devolver, ajudar (gente); espera (gente sem pino); coisa, area, foto, ponto
var id := ""  # da missão
var p: Array = []  # lugar no espaço da matriz
var quem := ""  # em GENTE
var pino: Sprite3D
var corpo: Node3D = null
var _animado := false
var _gato: BichoVivo = null


func montar() -> void:
	position = Missoes.lugar(p)
	if papel in ["espera", "coisa"]:
		return
	pino = Sprite3D.new()
	pino.texture = Visuais.icone("pino_" + Missoes.icone(id))
	pino.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	pino.pixel_size = 0.0036
	pino.shaded = false
	pino.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	pino.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	pino.visibility_range_end = 160.0
	pino.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pino.offset = Vector2(0, 124)  # cresce de longe sem descer: a ponta fica no lugar
	pino.position.y = ALTURA_PINO if papel != "ponto" else 0.9
	add_child(pino)
	if not Acesso.calma:
		var tw := pino.create_tween().set_loops()
		tw.tween_property(pino, "position:y", pino.position.y + 0.16, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(pino, "position:y", pino.position.y, 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _process(delta: float) -> void:
	if _gato != null:
		_gato.mover(delta, 0.0, 0.0)


func perto(sim: bool) -> void:
	if sim == (corpo != null):
		return
	if not sim:
		_gato = null
		loja.mundo_vivo.tirar(corpo)
		corpo = null
		return
	corpo = Node3D.new()
	add_child(corpo)
	match papel:
		"coisa":
			_por_coisa()
		"area":
			pass
		"foto", "ponto":
			var aro := MiniJogo.anel(0.9 if papel == "foto" else 0.7, 0.10, Color(Missoes.cor(id), 0.9), 0)
			aro.position.y = 0.04
			corpo.add_child(aro)
			if papel == "foto":
				PontoToque.criar(corpo, Vector3(1.8, 2.2, 1.8), Vector3(0, 1.1, 0), func(): return Dados.t("mv_tirar_foto"), func(_j): loja.mundo_vivo.tirar_foto(id))
		_:
			_por_gente()


## De perto o pino encolhe pra não tapar a pessoa; de longe cresce pra continuar dando pra ler.
func longe(d: float) -> void:
	if pino != null:
		pino.scale = Vector3.ONE * clampf(d / 11.0, 0.55, 5.0)


func _por_gente() -> void:
	corpo.rotation.y = Missoes.giro(p)
	var boneco := gente(quem)
	_animado = Visuais.animar(boneco, "parado")
	corpo.add_child(boneco)
	var solido := StaticBody3D.new()  # ninguém atravessa a pessoa
	var cs := CollisionShape3D.new()
	var c := CapsuleShape3D.new()
	c.radius = 0.24
	c.height = 1.4
	cs.shape = c
	cs.position.y = 0.7
	solido.add_child(cs)
	corpo.add_child(solido)
	PontoToque.criar(corpo, Vector3(1.0, 1.9, 1.0), Vector3(0, 0.95, 0), _texto, func(_j): loja.mundo_vivo.falar_com(self))


## O corpo de quem está em missoes.json -> gente.
static func gente(quem_id: String) -> Node3D:
	var modelo := str(Missoes.gente(quem_id).get("modelo", "cliente_normal"))
	if modelo == "fixo":
		modelo = str(ClientesFixos.por_id(quem_id).get("modelo", "cliente_normal"))
	var b := Visuais.modelo("personagem", modelo, "", Vector3(0.6, 1.6, 0.6), {"forma": "capsula", "cor": Color("#7B4BB7")})
	b.rotation.y = 0.0  # o modelo vem de costas pro nosso +Z: aqui a frente é o +Z de quem põe
	Perspectiva.marcar(b, Perspectiva.GENTE)
	return b


func _texto() -> String:
	var nome := {"nome": Missoes.nome_de(quem)}
	match papel:
		"entregar": return Dados.t("mv_entregar_pra", nome)
		"devolver": return Dados.t("mv_devolver_pra", nome)
		"espera": return ""
	return Dados.t("mv_conversar", nome)


func _por_coisa() -> void:
	var coisa := str(Missoes.def(id)["obj"]["coisa"])
	var no: Node3D = BichoVivo.criar("gato") if coisa == "gato" else Visuais._instanciar(MODELOS[coisa])
	no.scale = Vector3.ONE * (1.0 if coisa in ["gato", "bola"] else 1.5)  # carteira e caderno um pouco maiores: é pra achar
	corpo.rotation.y = Missoes.giro(p)
	corpo.add_child(no)
	var args := {"coisa": Dados.t("mv_coisa_" + coisa)}
	PontoToque.criar(corpo, Vector3(1.0, 1.2, 1.0), Vector3(0, 0.5, 0), func(): return Dados.t("mv_pegar", args), func(_j): loja.mundo_vivo.pegar_coisa(self))
	var pisca := Timer.new()  # um brilhinho de vez em quando: quem olha pro lado certo acha
	pisca.wait_time = 1.6
	pisca.autostart = true
	if coisa == "gato":
		_gato = no
		_gato.posar(Bicho.SENTADO)
	pisca.timeout.connect(func():
		Efeitos.brilho(corpo, corpo.global_position + Vector3(0, 0.55, 0))
		if _gato != null and randf() < 0.35:
			_gato.posar([Bicho.SENTADO, Bicho.PATA, Bicho.EM_PE].pick_random()))
	corpo.add_child(pisca)


func reagir(anim: String) -> void:
	if corpo != null and _animado and corpo.get_child_count() > 0:
		Visuais.animar(corpo.get_child(0), anim)
