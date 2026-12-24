class_name MiniConcha
extends MiniJogo
## Sopa, passo 3: servir com a concha. Segura pra derramar e solta na marca da tigela: pouco parece mesquinho,
## muito transborda.

const MARCA := Vector2(0.78, 0.94)

var _tigela: Node3D
var _caldo: Node3D
var _concha: Node3D
var _fio: MeshInstance3D
var _linha: MeshInstance3D
var _nivel := 0.0
var _dentro: Node3D


func plano() -> float:
	return 0.9


func largura() -> float:
	return 0.42


func vista() -> Array:
	return [EstacaoChef.PRATO + Vector3(-0.12, 0.42, 0.46), EstacaoChef.PRATO + Vector3(-0.07, 0.06, 0.0), 40.0]


func titulo() -> String:
	return Dados.t("chef_concha")


func dica() -> String:
	return Dados.t("chef_concha_dica_teclas" if por_tecla else "chef_concha_dica")


func progresso() -> float:
	return clampf(_nivel / 1.1, 0.0, 1.0)


func faixa_boa() -> Vector2:
	return MARCA / 1.1


func comecar() -> void:
	add_child(EstacaoChef.panela(movel.preparo["receita"], movel.montagem if cfg.is_empty() else ["caldo"]))
	_tigela = PratosChef.louca("sopa" if cfg.is_empty() else movel.preparo["tipo"])
	_tigela.position = EstacaoChef.PRATO
	add_child(_tigela)
	_caldo = PratosChef.caldo(movel.preparo["receita"], movel.montagem, 0.0845, 0.55)
	add_child(_caldo)
	if cfg.has("cena"):  # phở: o que já está na tigela leva o caldo por cima
		_dentro = cena()
	_linha = anel(0.088, 0.004, Mira.COR_PERFEITO, 3)
	_linha.position = EstacaoChef.PRATO + Vector3(0, 0.058, 0)
	add_child(_linha)
	_concha = Node3D.new()
	_concha.add_child(Visuais.modelo("loja", "concha_sopa", "lanchonete", Vector3(0.09, 0.28, 0.17), {"cor": Color("#C9CED3")}))
	add_child(_concha)
	var cil := CylinderMesh.new()
	cil.top_radius = 0.011
	cil.bottom_radius = 0.007
	cil.height = 1.0
	cil.radial_segments = 10
	_fio = MeshInstance3D.new()
	_fio.mesh = cil
	_fio.material_override = PratosChef._disco(0.01, PratosChef.cor_caldo(movel.preparo["receita"])).material_override
	_fio.visible = false
	add_child(_fio)
	_por_nivel()


func _por_nivel() -> void:
	var n := clampf(_nivel, 0.02, 1.05)
	_caldo.position = EstacaoChef.PRATO + Vector3(0, 0.012 + 0.052 * n, 0)
	_caldo.scale = Vector3.ONE * lerpf(0.55, 1.0, minf(n * 1.3, 1.0))
	_caldo.visible = _nivel > 0.02
	if _nivel > 0.6 and _dentro != null and not movel.preparo["arte"].has("escaldou"):
		movel.preparo["arte"]["escaldou"] = true  # o caldo fervendo cozinha a carne crua ali mesmo
		_dentro.queue_free()
		_dentro = cena()
		recado(Dados.t("mini_concha_escaldou"), EstacaoChef.PRATO + Vector3(0, 0.15, 0), Color("#FFF8EE"), 30)


func teclas(_v: Vector2, _delta: float) -> bool:
	return true


func apertar() -> void:
	Visuais.tocar("concha_serve", -3.0)


func soltar() -> void:
	if _nivel < 0.55:
		return  # ainda dá pra completar
	_fechar()


func _fechar() -> void:
	var n := "perfeito" if _nivel >= MARCA.x and _nivel <= MARCA.y else ("bom" if _nivel >= MARCA.x - 0.13 and _nivel <= MARCA.y + 0.09 else "torto")
	var texto := Dados.t("chef_nota_perfeito") if n == "perfeito" else Dados.t("chef_concha_pouco" if _nivel < MARCA.x else "chef_concha_muito")
	recado(texto, EstacaoChef.PRATO + Vector3(0, 0.13, 0), cor_nota(n), 44)
	fim(n)


func andar(delta: float) -> void:
	var base := EstacaoChef.PRATO + Vector3(-0.02, 0.135, 0.0)
	var vira := 0.0
	if apertado and not terminou:
		_nivel += delta * PratosChef.cfg("concha_vazao", 0.42) * (1.0 + _nivel * 0.5)
		vira = -0.7
		_por_nivel()
		if _nivel >= 1.1:
			Efeitos.rajada(self, to_global(EstacaoChef.PRATO + Vector3(0, 0.08, 0)), PratosChef.cor_caldo(movel.preparo["receita"]), 24, 0.014, 0.5, 0.8, 0.5)
			_fechar()
	_fio.visible = apertado and not terminou
	if _fio.visible:
		var cima := base.y
		var baixo := _caldo.position.y
		_fio.position = Vector3(EstacaoChef.PRATO.x + 0.02, (cima + baixo) / 2.0, EstacaoChef.PRATO.z)
		_fio.scale = Vector3(1.0 + 0.15 * sin(Time.get_ticks_msec() / 40.0), cima - baixo, 1.0)
	_concha.position = _concha.position.lerp(base + Vector3(0, 0.0 if apertado else 0.02, 0), 1.0 - exp(-12.0 * delta))
	_concha.rotation.z = lerpf(_concha.rotation.z, vira, 1.0 - exp(-12.0 * delta))
	pintar(_linha, Mira.COR_PERFEITO if _nivel <= MARCA.y else Mira.COR_LONGE)


## A mão mostra o gesto na primeira vez.
func demo() -> Array:
	return demo_segurar(EstacaoChef.PRATO, 1.6)
