class_name VisorCaixa
extends MeshInstance3D
## O mostrador em cima da caixa registradora (ideia do Diego, 28/12): fica no saldo do caixa; entrou ou saiu dinheiro, mostra
## "+12,50" (verde) ou "-88,00" (vermelho) por 5 segundos e volta pro saldo já atualizado. Números de barrinhas, dos dois lados.

const TEMPO := 5.0
const JUNTA := 0.4  # venda e gorjeta caem no mesmo instante: viram uma quantia só
const CENTRO := Vector3(0, 0.688, -0.115)  # no modelo (fontes_blender/estudio/balcao.py)
const LARGURA := 0.318
const ALTURA := 0.068
const COR_SALDO := Color("#FFC65A")
const COR_MAIS := Color("#7DF0A0")
const COR_MENOS := Color("#FF7B66")
const SEGMENTOS := {"0": "abcdef", "1": "bc", "2": "abged", "3": "abgcd", "4": "fgbc", "5": "afgcd", "6": "afgecd", "7": "abc", "8": "abcdefg", "9": "abcdfg", "-": "g", "+": "gv"}

var loja: Loja
var texto := ""
var cor := COR_SALDO
var _ultimo := 0.0
var _quantia := 0.0
var _resta := 0.0  # segundos que a quantia ainda fica na tela
static var _material: StandardMaterial3D


func _ready() -> void:
	name = "Visor"
	position = CENTRO
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ultimo = Jogo.dinheiro
	_mostrar()


func _process(delta: float) -> void:
	var ocupado := loja != null and loja.tem_tela_aberta()  # no computador ninguém vê o caixa: espera você voltar
	var mudou := Jogo.dinheiro - _ultimo
	if absf(mudou) >= 0.005:
		_ultimo = Jogo.dinheiro
		var junto := _resta > 0.0 and (ocupado or _resta > TEMPO - JUNTA)
		_quantia = mudou + (_quantia if junto else 0.0)
		_resta = TEMPO if absf(_quantia) >= 0.005 else 0.0
		_mostrar()
	elif _resta > 0.0 and not ocupado:
		_resta -= delta
		if _resta <= 0.0:
			_mostrar()


func _mostrar() -> void:
	var v := _quantia if _resta > 0.0 else Jogo.dinheiro
	var t := Dados.reais(absf(v))
	if absf(v) >= 100000.0:
		t = t.left(t.length() - 3)  # sem os centavos, cabe legível
	var c := COR_SALDO
	if _resta > 0.0:
		c = COR_MAIS if v > 0.0 else COR_MENOS
		t = ("+" if v > 0.0 else "-") + t
	elif v <= -0.005:
		c = COR_MENOS
		t = "-" + t
	if t == texto and c == cor and mesh != null:
		return
	texto = t
	cor = c
	mesh = _desenhar(t, c)


static func _desenhar(t: String, c: Color) -> ArrayMesh:
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_material.vertex_color_use_as_albedo = true
		_material.vertex_color_is_srgb = true
	var passos := 0.0
	for l in t:
		passos += 0.34 if l in ",." else 0.78
	var h := minf(ALTURA, LARGURA / passos)
	var w := h * 0.5
	var e := h * 0.13
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_material(_material)
	for lado: float in [1.0, -1.0]:  # +Z é quem cobra, -Z é o cliente
		var x := -passos * h / 2.0
		for l in t:
			var p := (0.34 if l in ",." else 0.78) * h
			var m := x + p / 2.0
			x += p
			if l in ",.":
				_barra(st, lado, Rect2(m - e * 0.55, -h / 2.0 - e / 2.0, e * 1.1, e * (1.1 if l == "." else 1.9)), c)
				continue
			for s in str(SEGMENTOS.get(l, "")):
				match s:
					"a": _barra(st, lado, Rect2(m - w / 2.0 + e * 0.3, h / 2.0 - e / 2.0, w - e * 0.6, e), c)
					"d": _barra(st, lado, Rect2(m - w / 2.0 + e * 0.3, -h / 2.0 - e / 2.0, w - e * 0.6, e), c)
					"g": _barra(st, lado, Rect2(m - w / 2.0 + e * 0.3, -e / 2.0, w - e * 0.6, e), c)
					"v": _barra(st, lado, Rect2(m - e / 2.0, -w / 2.0 + e * 0.3, e, w - e * 0.6), c)
					"f": _barra(st, lado, Rect2(m - w / 2.0 - e / 2.0, e * 0.3, e, h / 2.0 - e * 0.6), c)
					"b": _barra(st, lado, Rect2(m + w / 2.0 - e / 2.0, e * 0.3, e, h / 2.0 - e * 0.6), c)
					"e": _barra(st, lado, Rect2(m - w / 2.0 - e / 2.0, -h / 2.0 + e * 0.3, e, h / 2.0 - e * 0.6), c)
					"c": _barra(st, lado, Rect2(m + w / 2.0 - e / 2.0, -h / 2.0 + e * 0.3, e, h / 2.0 - e * 0.6), c)
	return st.commit()


static func _barra(st: SurfaceTool, lado: float, r: Rect2, c: Color) -> void:
	var q := [Vector2(r.position.x, r.end.y), r.end, Vector2(r.end.x, r.position.y), r.position]
	for i: int in [0, 1, 2, 0, 2, 3]:
		st.set_color(c)
		st.set_normal(Vector3(0, 0, lado))
		st.add_vertex(Vector3(q[i].x * lado, q[i].y, lado * 0.0375))
