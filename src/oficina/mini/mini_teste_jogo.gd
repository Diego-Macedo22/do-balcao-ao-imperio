class_name MiniTesteJogo
extends MiniOficina
## Põe o disco no Fliper 64K e vê o que acontece na TV. Depois diz o estado: perfeito, com falhas, trava ou não liga.
## cfg: boot (o estado de verdade), cor (do disco). Devolve em cfg["veredito"].

const RESPOSTAS := ["perfeito", "chiado", "trava", "nao_liga"]

var _disco: Node3D
var _entrada := Vector3.ZERO
var _pegou := false
var _dentro := false
var _tela: TelaRetro
var _anel: MeshInstance3D
var _alvo: MeshInstance3D


func comecar() -> void:
	arrasta = true
	cfg["boot"] = cfg.get("boot", RESPOSTAS.pick_random())
	var vp := SubViewport.new()
	vp.size = Vector2i(TelaRetro.T)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.disable_3d = true
	_tela = TelaRetro.new()
	_tela.size = TelaRetro.T
	vp.add_child(_tela)
	add_child(vp)
	# a TV no fundo da bancada, virada pro jogador
	var tv := Node3D.new()
	tv.position = centro() + Vector3(0, 0, -0.17)
	add_child(tv)
	tv.add_child(Visuais.modelo("oficina", "tv_teste", "", Vector3(0.46, 0.38, 0.2), {"cru": true}))  # cru: a tela tem que continuar solta
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = vp.get_texture()
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	(tv.find_child("tela", true, false) as MeshInstance3D).material_override = mat  # o vidro do tubo é um nó à parte
	# o console
	var con := Node3D.new()
	con.position = centro() + Vector3(0.02, 0, 0.09)
	add_child(con)
	con.add_child(Forma.peca("console_retro", Color("#D8D2C4"), Color("#5B4A8C")))
	var ctl := Forma.peca("controle_retro", Color("#D8D2C4"), Color("#5B4A8C"))
	ctl.position = centro() + Vector3(0.30, 0, 0.12)
	ctl.rotation.y = -0.35
	add_child(ctl)
	_entrada = con.position + Vector3(-0.045, 0.053, 0)
	_disco = Node3D.new()
	_disco.add_child(Forma.peca("disco_jogo", Color(str(cfg.get("cor", "#E07A2F")))))
	_disco.get_child(0).scale = Vector3.ONE * 0.58
	_disco.position = centro() + Vector3(-0.28, 0.01, 0.12)
	add_child(_disco)
	_anel = anel(0.075, 0.006, Color("#FFD23F"), 6)
	add_child(_anel)
	_alvo = anel(0.075, 0.005, Mira.COR_PERFEITO, 5)
	_alvo.position = _entrada
	add_child(_alvo)


func vista() -> Array:
	return [CENTRO + Vector3(0, 0.90, 0.56), CENTRO + Vector3(0, 0.13, -0.05), 44.0]  # por cima da cabeça de quem espera na frente


func plano() -> float:
	return centro().y + 0.05


func dica() -> String:
	return Dados.t("mini_of_teste_dica") if not _dentro else (Dados.t("of_teste_olhe") if not _tela.viu() else Dados.t("of_teste_diga"))


func apertar() -> void:
	_pegou = not _dentro and perto(_disco.position, 0.10)
	if _pegou:
		Visuais.tocar("pegar", -8.0)


func soltar() -> void:
	if not _pegou:
		return
	_pegou = false
	if perto(_entrada, 0.075):
		_dentro = true
		_disco.position = _entrada
		_anel.visible = false
		_alvo.visible = false
		Visuais.tocar("obra_confirma", -4.0)
		_tela.ligar(str(cfg["boot"]))


func opcoes() -> Array:
	return RESPOSTAS.map(func(r): return [Dados.t("of_boot_" + r), ""]) if _dentro and _tela.viu() and not terminou else []


func escolher(i: int) -> void:
	if terminou:
		return
	cfg["veredito"] = RESPOSTAS[i]
	var certo: bool = RESPOSTAS[i] == cfg["boot"]
	recado(Dados.t("of_certo" if certo else "of_era", {"o": Dados.t("of_boot_" + str(cfg["boot"]))}), centro() + Vector3(0, 0.30, 0.05), cor_nota("perfeito" if certo else "torto"), 38, 1.2)
	fim("perfeito" if certo else "torto", 1.2)


func andar(delta: float) -> void:
	if _pegou:
		_disco.position = _disco.position.lerp(ponta + Vector3(0, 0.03, 0), minf(delta * 20.0, 1.0))
	if _dentro:
		_disco.rotation.y += delta * 14.0 * (0.0 if cfg["boot"] == "trava" and _tela.t > 4.4 else 1.0)
	else:
		_anel.position = _disco.position


func demo() -> Array:
	return [] if _dentro else demo_arrastar(_disco.position, _entrada, 0.9)
