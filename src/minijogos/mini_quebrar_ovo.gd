class_name MiniQuebrarOvo
extends MiniJogo
## Quebrar o ovo na chapa. 1) Segura pra pegar impulso e solta no verde: fraco só faz "toc" (dá pra bater de novo),
## forte demais estoura a gema. 2) Leva o ovo rachado até um lugar livre da chapa e toca pra abrir a casca: quanto mais no meio
## do lugar, mais redondo ele cai. O ovo gasta do estoque quando cai na chapa; sair antes não perde nada.

const FORCA_BOA := Vector2(0.46, 0.68)
const TEMPO_FORCA := 0.95  # s até a força toda
const ALTURA := 0.17

var forca := 0.0
var _fase := "bater"  # bater, abrir, caindo
var _estourou := false
var _toques := 0
var _ovo: Node3D
var _cascas: Array = []
var _rachado: Node3D
var _alvo: MeshInstance3D
var _batendo := 0.0
var _notas: Array = []
var _lugar := -1


func _chapa() -> Chapa:
	return movel as Chapa


func _borda() -> Vector3:
	return Vector3(clampf(0.32, 0.0, movel.tamanho.x / 2.0 - 0.1), movel.tamanho.y + 0.05, movel.tamanho.z / 2.0 - 0.04)


func centro() -> Vector3:
	return _chapa().lugar(_lugar) if _lugar >= 0 else Vector3(0, movel.tamanho.y, 0)


func plano() -> float:
	return movel.tamanho.y + 0.02


func vista() -> Array:
	var c := Vector3(centro().x * 0.5, movel.tamanho.y, 0.02)
	return [c + Vector3(0, 0.62, 0.52), c, 40.0]


func largura() -> float:
	return 0.75


func limites() -> Rect2:
	return Rect2(-movel.tamanho.x / 2.0, -movel.tamanho.z / 2.0, movel.tamanho.x, movel.tamanho.z)


func titulo() -> String:
	return Dados.t("mini_ovo_titulo")


func dica() -> String:
	return Dados.t("mini_ovo_" + ("bater" if _fase == "bater" else "abrir") + ("_teclas" if por_tecla else ""))


func progresso() -> float:
	return forca if _fase == "bater" else -1.0


func faixa_boa() -> Vector2:
	return FORCA_BOA if _fase == "bater" else Vector2.ZERO


func teclas(_v: Vector2, _delta: float) -> bool:
	return _fase == "bater"


func acima_do_dedo() -> float:
	return 70.0 if _fase == "abrir" else 0.0


func demo() -> Array:
	return demo_segurar(_borda(), TEMPO_FORCA * 0.57)


func comecar() -> void:
	_lugar = _chapa().lugar_livre()
	_ovo = Node3D.new()
	add_child(_ovo)
	for lado in 2:  # duas metades da casca: juntas são o ovo inteiro
		var c := _metade(lado)
		_ovo.add_child(c)
		_cascas.append(c)
	_ovo.position = _borda() + Vector3(0, 0.1, 0.03)
	_alvo = anel(0.075, 0.006, Color("#FFD23F"), 4)
	_alvo.position = centro() + Vector3(0, 0.02, 0)
	_alvo.visible = false
	add_child(_alvo)
	if _lugar < 0:
		recado(Dados.t("acao_chapa_cheia"), Vector3(0, movel.tamanho.y + 0.15, 0), Mira.COR_LONGE)
		fim("", 0.6)


static func _metade(lado: int) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "Casca%d" % lado
	var v := Visuais.modelo("produto", "casca_ovo", "lanchonete", Vector3(0.03, 0.045, 0.045), {"forma": "esfera", "cor": Color("#F0D9BE"), "cru": true})
	raiz.add_child(v)
	raiz.rotation.y = PI * lado
	return raiz


func apertar() -> void:
	if _fase == "bater":
		forca = 0.0
	elif _fase == "abrir":
		_abrir()


func soltar() -> void:
	if _fase != "bater" or _batendo > 0.0:
		return
	_batendo = 0.16
	var f := forca
	var tw := _ovo.create_tween()
	tw.tween_property(_ovo, "position", _borda() + Vector3(0, 0.005, 0), 0.07).set_ease(Tween.EASE_IN)
	tw.tween_callback(_bateu.bind(f))
	tw.tween_property(_ovo, "position", _borda() + Vector3(0, 0.1, 0.03), 0.14)


func _bateu(f: float) -> void:
	_toques += 1
	Visuais.tocar("faca_corte_unico", -8.0 + 6.0 * f, 1.5)
	if f < FORCA_BOA.x:
		recado(Dados.t("mini_ovo_fraco"), _borda() + Vector3(0, 0.12, 0), Color("#FFF8EE"), 32)
		if _toques >= 3:
			_rachar("bom")  # três toquinhos também racham
		return
	if f > FORCA_BOA.y:
		_estourou = f > 0.84
		_rachar("torto" if _estourou else "bom")
		recado(Dados.t("mini_ovo_forte" if _estourou else "mini_ovo_quase"), _borda() + Vector3(0, 0.12, 0), cor_nota("torto" if _estourou else "bom"), 32)
		return
	_rachar("perfeito")
	recado(Dados.t("chef_nota_perfeito"), _borda() + Vector3(0, 0.12, 0), cor_nota("perfeito"), 36)


func _rachar(nota: String) -> void:
	if _fase != "bater":
		return
	_notas.append(nota)
	_fase = "abrir"
	_alvo.visible = true
	for k in 2:  # aparece a rachadura: as metades afastam um fio
		(_cascas[k] as Node3D).position.x = 0.0015 * (1 - 2 * k) * -1.0


func _abrir() -> void:
	var d := Vector2(_ovo.position.x - centro().x, _ovo.position.z - centro().z).length()
	if d > 0.16:
		recado(Dados.t("mini_ovo_fora"), _ovo.position + Vector3(0, 0.08, 0), Mira.COR_LONGE.lightened(0.3), 30)
		return
	_notas.append("perfeito" if d < 0.028 else ("bom" if d < 0.075 else "torto"))
	_fase = "caindo"
	_alvo.visible = false
	var tw := _ovo.create_tween().set_parallel(true)
	for k in 2:
		tw.tween_property(_cascas[k], "position:x", 0.05 * (2 * k - 1), 0.16)
		tw.tween_property(_cascas[k], "rotation:z", 0.9 * (2 * k - 1) * (1 if k == 0 else -1), 0.2)
	tw.tween_property(_ovo, "position:y", _ovo.position.y + 0.06, 0.4).set_delay(0.12)
	var pingo := OvoFrito.criar(_estourou)
	pingo.position = _ovo.position
	pingo.scale = Vector3(0.25, 1.6, 0.25)
	add_child(pingo)
	OvoFrito.cozinhar(pingo, 0.0)
	var cai := pingo.create_tween()
	cai.tween_property(pingo, "position", centro() + Vector3(0, 0.004, 0), 0.16).set_ease(Tween.EASE_IN)
	cai.tween_property(pingo, "scale", Vector3(1.12, 0.8, 1.12), 0.1)
	cai.tween_property(pingo, "scale", Vector3.ONE, 0.14)
	cai.tween_callback(func():
		pingo.queue_free()
		var n := media(_notas)
		if _estourou:
			n = "torto"
		if _chapa().colocar_ovo(n, _estourou):
			Visuais.tocar("bacon_fritando", -8.0)
		nota_final(n, 0.55))


func andar(delta: float) -> void:
	_batendo = maxf(0.0, _batendo - delta)
	if terminou:
		return
	if _fase == "bater":
		if apertado:
			forca = minf(1.0, forca + delta / TEMPO_FORCA)
			_ovo.position = _borda() + Vector3(0, 0.1 + 0.09 * forca, 0.03 + 0.02 * forca)
			if forca >= 1.0:
				apertado = false
				soltar()
	elif _fase == "abrir":
		var alvo := Vector3(ponta.x, movel.tamanho.y + ALTURA, ponta.z)
		_ovo.position = _ovo.position.lerp(alvo, 1.0 - exp(-14.0 * delta))
		var d := Vector2(_ovo.position.x - centro().x, _ovo.position.z - centro().z).length()
		pintar(_alvo, Mira.COR_PERFEITO if d < 0.028 else (Mira.COR_BOM if d < 0.075 else Color("#FFD23F")))
