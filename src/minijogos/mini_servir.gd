class_name MiniServir
extends MiniMundo
## Do wok pro prato, em três conchadas: pega na panela e solta no meio do prato.

const VEZES := 3

var _feitas := 0
var _notas: Array = []
var _leva: Node3D
var _monte: Node3D
var _no_wok: Node3D
var _pegou := false
var _alvo: MeshInstance3D
var _boca: MeshInstance3D


func plano() -> float:
	return EstacaoChef.PRATO.y + 0.05


func largura() -> float:
	return 0.98


func vista() -> Array:
	return [Vector3(-0.03, 1.56, 0.52), Vector3(-0.03, 0.82, 0.0), 42.0]


func progresso() -> float:
	return float(_feitas) / VEZES


func acima_do_dedo() -> float:
	return 40.0


func _ys() -> float:
	return float(cfg.get("ys", 0.012))


func comecar() -> void:
	arrasta = true
	cena()
	var w := movel.utensilio() as Node3D
	add_child(w)
	_no_wok = _comida()
	_no_wok.position = EstacaoChef.BOCA + Vector3(0, 0.03, 0)
	add_child(_no_wok)
	_monte = _comida()
	_monte.position = centro() + Vector3(0, _ys(), 0)
	_monte.visible = false
	add_child(_monte)
	_leva = Node3D.new()
	var c := PratosMundo.peca("loja:concha_wok")
	_leva.add_child(c)
	var p := _comida()
	p.scale *= 0.5
	p.position.y = 0.01
	_leva.add_child(p)
	_leva.visible = false
	add_child(_leva)
	_alvo = anel(0.05, 0.006, Mira.COR_PERFEITO, 4)
	_alvo.position = centro() + Vector3(0, _ys() + 0.01, 0)
	add_child(_alvo)
	_boca = anel(0.16, 0.008, Color("#FFD23F"), 4)
	_boca.position = EstacaoChef.BOCA + Vector3(0, 0.10, 0)
	add_child(_boca)


func _comida() -> Node3D:
	return PratosMundo.peca(str(cfg["servir"]))


func apertar() -> void:
	_pegou = Vector2(ponta.x - EstacaoChef.BOCA.x, ponta.z - EstacaoChef.BOCA.z).length() < 0.2 and _feitas < VEZES
	if _pegou:
		Visuais.tocar("concha_serve", -8.0)
		_no_wok.scale *= 0.8


func soltar() -> void:
	if not _pegou:
		return
	_pegou = false
	var d := Vector2(ponta.x - centro().x, ponta.z - centro().z).length()
	if d > 0.16:
		_no_wok.scale /= 0.8
		recado(Dados.t("mini_empratar_servir_fora"), ponta + Vector3(0, 0.08, 0), Mira.COR_BOM, 28)
		return
	var n := "perfeito" if d < 0.03 else ("bom" if d < 0.07 else "torto")
	_notas.append(n)
	_feitas += 1
	_monte.visible = true
	_monte.scale = Vector3.ONE * lerpf(0.5, 1.0, float(_feitas) / VEZES)
	_no_wok.visible = _feitas < VEZES
	Efeitos.pulinho(_monte, 0.02)
	Visuais.tocar("ingrediente_prato", -4.0)
	recado(Dados.t("mira_" + n), centro() + Vector3(0, 0.12, 0), cor_nota(n), 34)
	if _feitas >= VEZES:
		nota_final(media(_notas))


func andar(delta: float) -> void:
	_leva.visible = _pegou
	_leva.position = _leva.position.lerp(ponta + Vector3(0, 0.03, 0), 1.0 - exp(-24.0 * delta)) if _pegou else ponta
	_alvo.visible = not terminou
	_boca.visible = not _pegou and not terminou
	_alvo.scale = Vector3(1, 0.15, 1) * (1.0 + (0.07 * sin(Time.get_ticks_msec() / 130.0) if _pegou else 0.0))


## A mão mostra o gesto na primeira vez.
func demo() -> Array:
	return demo_arrastar(EstacaoChef.BOCA, centro(), 0.9)
