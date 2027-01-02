class_name Forro
## O teto por dentro, com a cara de cada negócio: tábuas e vigas na lanchonete, placas grafite com fio de luz na tecnologia, caixotões
## no ateliê, ripado na loja geek... Uma malha só (mais o fio de luz, onde tem), feita de metro em metro pra deixar aberto o vão da
## escada. O acabamento da quina (roda-teto) fecha a parede.

const ALTURA := 2.95
## placa: cor do forro; junta: cor da fresta; tipo; viga/passo: viga a cada tantos metros; moldura: roda-teto; fio: luz embutida.
const ESTILO := {
	"lanchonete": {"tipo": "tabuas", "placa": "#F4E6CB", "junta": "#DECBA8", "viga": "#8A5630", "passo": 3, "moldura": "#9C6236", "lampada": "#FFCB8A", "enfeite": "varal"},
	"esportes": {"tipo": "placas", "placa": "#3B4A63", "junta": "#26324A", "viga": "#F2F5F8", "passo": 3, "moldura": "#FF8A2B", "fio": "#FFF3D6", "lampada": "#FFF0D8", "enfeite": "bandeiras", "cores": ["#FF8A2B", "#FFFFFF", "#2F7FD6", "#FFC93C"]},
	"tecnologia": {"tipo": "placas", "placa": "#343A54", "junta": "#1C2034", "viga": "#242940", "passo": 3, "moldura": "#242940", "fio": "#7FF0FF", "lampada": "#DCEBFF"},
	"geek": {"tipo": "ripado", "placa": "#9A6238", "junta": "#2C1740", "viga": "#3A1F52", "passo": 4, "moldura": "#3A1F52", "fio": "#E58BFF", "lampada": "#FFD2A8", "enfeite": "bandeiras", "cores": ["#FF4FA3", "#FFD34D", "#35D0C8", "#9B6BFF"]},
	"roupas": {"tipo": "caixotao", "placa": "#FBF2E4", "junta": "#E2CDB2", "viga": "#F3E4CE", "passo": 2, "moldura": "#C79A5B", "lampada": "#FFDDB4"},
	"salao": {"tipo": "caixotao", "placa": "#FBEDE4", "junta": "#E5BFAE", "viga": "#F2D6C8", "passo": 2, "moldura": "#8FA68A", "lampada": "#FFD9BE", "enfeite": "varal"},
	"correios": {"tipo": "tabuas", "placa": "#F3EAD6", "junta": "#DDCFB0", "viga": "#B98A4E", "passo": 4, "moldura": "#159A8C", "lampada": "#FFE6BC", "enfeite": "bandeiras", "cores": ["#159A8C", "#FFF3D8", "#F2B632"]},
}


static func estilo(ramo: String) -> Dictionary:
	return ESTILO.get(ramo, ESTILO["lanchonete"])


static func cor_da_lampada(ramo: String) -> Color:
	return Color(str(estilo(ramo)["lampada"]))


## `vao`: células de 1 m (canto do lote = 0, 0) que ficam abertas.
static func montar(area: Rect2, vao: Dictionary, ramo: String) -> MeshInstance3D:
	var e := estilo(ramo)
	var m := _Malha.new()
	var nx := int(area.size.x)
	var nz := int(area.size.y)
	var placa := Color(str(e["placa"]))
	var junta := Color(str(e["junta"]))
	var tipo := str(e["tipo"])
	var mat_placa: int = Materia.MADEIRA if tipo in ["tabuas", "ripado"] else Materia.TINTA
	var passo := int(e["passo"])
	var fio := e.has("fio")
	for i in nx:
		for k in nz:
			if vao.has(Vector2i(i, k)):
				continue
			var x := area.position.x + i
			var z := area.position.y + k
			match tipo:
				"tabuas":
					for t in 5:
						var tom := 0.965 + 0.06 * fposmod(sin(float((i * 5 + t) * 37 + (k / 3) * 17)) * 43.7, 1.0)
						m.chapa(x + t * 0.2 + 0.006, z, x + (t + 1) * 0.2 - 0.006, z + 1.0, ALTURA, Color(placa.r * tom, placa.g * tom, placa.b * tom), mat_placa, 2, 0.6)
					m.chapa(x, z, x + 1.0, z + 1.0, ALTURA + 0.012, junta, Materia.TINTA, 2, 0.9)
				"ripado":
					m.chapa(x, z, x + 1.0, z + 1.0, ALTURA + 0.05, junta, Materia.TINTA, 2, 0.9)
					for t in 6:
						var x0 := x + (t + 0.22) / 6.0
						m.viga(Vector3(x0, ALTURA, z), Vector3(x0 + 0.095, ALTURA + 0.05, z + 1.0), placa, Materia.MADEIRA, 2, 0.55)
				_:
					var g := 0.02 if tipo == "placas" else 0.0
					m.chapa(x + g, z + g, x + 1.0 - g, z + 1.0 - g, ALTURA, placa, mat_placa, 2, 0.75)
					if g > 0.0:
						m.chapa(x, z, x + 1.0, z + 1.0, ALTURA + 0.01, junta, Materia.TINTA, 2, 0.9)
			# vigas: no sentido da rua; o caixotão tem nos dois
			if i > 0 and i % passo == 0 and not vao.has(Vector2i(i - 1, k)):
				var grossa := 0.075 if tipo != "caixotao" else 0.05
				var desce := 0.15 if tipo != "caixotao" else 0.07
				m.viga(Vector3(x - grossa, ALTURA - desce, z), Vector3(x + grossa, ALTURA + 0.02, z + 1.0), Color(str(e["viga"])), Materia.MADEIRA if tipo == "tabuas" else Materia.TINTA, 2, 0.5)
				if fio:
					m.luz(x - 0.022, z, x + 0.022, z + 1.0, ALTURA - desce - 0.004, Color(str(e["fio"])))
			if tipo == "caixotao" and k > 0 and k % passo == 0 and not vao.has(Vector2i(i, k - 1)):
				m.viga(Vector3(x, ALTURA - 0.068, z - 0.05), Vector3(x + 1.0, ALTURA + 0.02, z + 0.05), Color(str(e["viga"])), Materia.TINTA, 0, 0.5)
	# roda-teto em dois degraus
	var mol := Color(str(e["moldura"]))
	var feita: int = Materia.MADEIRA if tipo == "tabuas" else Materia.TINTA
	var a := area.position
	var b := area.end
	for d: Array in [[0.13, 0.07], [0.065, 0.16]]:
		var s: float = d[0]
		var h: float = d[1]
		m.viga(Vector3(a.x, ALTURA - h, a.y), Vector3(b.x, ALTURA, a.y + s), mol, feita, 0, 0.45)
		m.viga(Vector3(a.x, ALTURA - h, b.y - s), Vector3(b.x, ALTURA, b.y), mol, feita, 0, 0.45)
		m.viga(Vector3(a.x, ALTURA - h, a.y), Vector3(a.x + s, ALTURA, b.y), mol, feita, 2, 0.45)
		m.viga(Vector3(b.x - s, ALTURA - h, a.y), Vector3(b.x, ALTURA, b.y), mol, feita, 2, 0.45)
	if e.has("enfeite"):
		_enfeitar(m, area, e)
	var mi := MeshInstance3D.new()
	mi.name = "Forro"
	mi.mesh = m.pronta()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED  # forro também barra o sol
	return mi


## Dois cordões de parede a parede, com barriga: lâmpadas pequenas ou bandeirinhas. Entram na malha do forro.
static func _enfeitar(m: _Malha, area: Rect2, e: Dictionary) -> void:
	var varal := str(e["enfeite"]) == "varal"
	var barrigas := maxi(2, int(area.size.x / 4.0))
	var vao := area.size.x / barrigas
	for fila in 2:
		var z := area.position.y + area.size.y * (0.30 + 0.42 * fila)
		for b in barrigas:
			var antes := Vector3.ZERO
			for i in 13:
				var t := i / 12.0
				var p := Vector3(area.position.x + (b + t) * vao, ALTURA - 0.17 - 0.24 * 4.0 * t * (1.0 - t), z)
				if i > 0:
					m.fita(antes, p, 0.012, Color("#3A322C"))
					var meio := (antes + p) / 2.0
					if varal:
						if i % 2 == 0:
							m.lampadinha(p - Vector3(0, 0.045, 0), 0.034, Color(str(e["lampada"])))
					else:
						var cores: Array = e["cores"]
						var larg := (p - antes) * 0.42
						m.bandeira(meio - larg, meio + larg, meio - Vector3(0, 0.20, 0), Color(str(cores[(i + b + fila) % cores.size()])))
				antes = p


class _Malha:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var u := PackedVector2Array()
	var idx := PackedInt32Array()
	var lv := PackedVector3Array()
	var lc := PackedColorArray()

	func quad(p: Array, normal: Vector3, cor: Color, marca: Vector2) -> void:
		var b := v.size()
		for q: Vector3 in p:
			v.append(q)
			n.append(normal)
			c.append(cor)
			u.append(marca)
		idx.append_array([b, b + 1, b + 2, b, b + 2, b + 3])

	func chapa(x0: float, z0: float, x1: float, z1: float, y: float, cor: Color, materia: int, eixo: int, rug: float) -> void:
		quad([Vector3(x0, y, z1), Vector3(x1, y, z1), Vector3(x1, y, z0), Vector3(x0, y, z0)], Vector3.DOWN, cor, Materia.marca(materia, eixo, rug, 0.0))

	## Caixa sem a face de cima (encosta no forro).
	func viga(a: Vector3, b: Vector3, cor: Color, materia: int, eixo: int, rug: float) -> void:
		var m := Materia.marca(materia, eixo, rug, 0.0)
		chapa(a.x, a.z, b.x, b.z, a.y, cor, materia, eixo, rug)
		quad([Vector3(a.x, a.y, a.z), Vector3(a.x, b.y, a.z), Vector3(a.x, b.y, b.z), Vector3(a.x, a.y, b.z)], Vector3.LEFT, cor, m)
		quad([Vector3(b.x, a.y, b.z), Vector3(b.x, b.y, b.z), Vector3(b.x, b.y, a.z), Vector3(b.x, a.y, a.z)], Vector3.RIGHT, cor, m)
		quad([Vector3(b.x, a.y, a.z), Vector3(b.x, b.y, a.z), Vector3(a.x, b.y, a.z), Vector3(a.x, a.y, a.z)], Vector3.FORWARD, cor, m)
		quad([Vector3(a.x, a.y, b.z), Vector3(a.x, b.y, b.z), Vector3(b.x, b.y, b.z), Vector3(b.x, a.y, b.z)], Vector3.BACK, cor, m)

	func fita(a: Vector3, b: Vector3, alta: float, cor: Color) -> void:
		var h := Vector3(0, alta, 0)
		var mm := Materia.marca(Materia.TINTA, 0, 0.8, 0.0)
		quad([a, b, b + h, a + h], Vector3.BACK, cor, mm)
		quad([b, a, a + h, b + h], Vector3.FORWARD, cor, mm)

	func bandeira(a: Vector3, b: Vector3, ponta: Vector3, cor: Color) -> void:
		for lado: Array in [[[a, b, ponta], Vector3.BACK], [[b, a, ponta], Vector3.FORWARD]]:
			var i0 := v.size()
			for q: Vector3 in lado[0]:
				v.append(q)
				n.append(lado[1])
				c.append(cor)
				u.append(Materia.marca(Materia.TECIDO, 1, 0.9, 0.0))
			idx.append_array([i0, i0 + 1, i0 + 2])

	## Um losango de luz: oito triângulos bastam pra uma lâmpada de 7 cm.
	func lampadinha(p: Vector3, r: float, cor: Color) -> void:
		var anel := [Vector3(r, 0, 0), Vector3(0, 0, r), Vector3(-r, 0, 0), Vector3(0, 0, -r)]
		for i in 4:
			for ponta: float in [r * 1.3, -r * 1.5]:
				for q: Vector3 in [p + anel[i], p + anel[(i + 1) % 4], p + Vector3(0, ponta, 0)]:
					lv.append(q)
					lc.append(cor)

	func luz(x0: float, z0: float, x1: float, z1: float, y: float, cor: Color) -> void:
		for q: Vector3 in [Vector3(x0, y, z1), Vector3(x1, y, z1), Vector3(x1, y, z0), Vector3(x0, y, z1), Vector3(x1, y, z0), Vector3(x0, y, z0)]:
			lv.append(q)
			lc.append(cor)

	func pronta() -> ArrayMesh:
		var r := ArrayMesh.new()
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_TEX_UV] = u
		a[Mesh.ARRAY_INDEX] = idx
		r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		r.surface_set_material(0, Materia.paleta())
		if not lv.is_empty():
			var l := []
			l.resize(Mesh.ARRAY_MAX)
			l[Mesh.ARRAY_VERTEX] = lv
			l[Mesh.ARRAY_COLOR] = lc
			r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, l)
			r.surface_set_material(1, Forro.fio_de_luz())
		return r


static var _fio: StandardMaterial3D


static func fio_de_luz() -> StandardMaterial3D:
	if _fio == null:
		_fio = StandardMaterial3D.new()
		_fio.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_fio.vertex_color_use_as_albedo = true
		_fio.vertex_color_is_srgb = true
		_fio.albedo_color = Color(1.2, 1.2, 1.2)
		_fio.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _fio


## Se a caixa inteira da malha, projetada na direção do sol, fica atrás do forro opaco,
## ela nunca é o primeiro obstáculo no mapa de sombras. Mantém o desenho e a sombra de contato.
## Os vãos no forro de escadas e elevadores deixam passar luz.
class OclusaoSolar extends Node:
	var loja: Loja
	var aberturas: Array[Rect2] = []
	var _inclinacao := Vector2.INF
	var _quantidade := -1
	var _malhas: Array[MeshInstance3D] = []
	var _ocultas: Array[MeshInstance3D] = []

	func _ready() -> void:
		RenderingServer.frame_pre_draw.connect(_antes_do_quadro)

	func _exit_tree() -> void:
		if RenderingServer.frame_pre_draw.is_connected(_antes_do_quadro):
			RenderingServer.frame_pre_draw.disconnect(_antes_do_quadro)
		_restaurar()

	func _restaurar() -> void:
		for m in _ocultas:
			if is_instance_valid(m):
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		_ocultas.clear()

	func _antes_do_quadro() -> void:
		var sol := loja.ceu._luz
		if loja.modo_obra != null or not (get_parent() as Node3D).is_visible_in_tree() or not sol.shadow_enabled:
			if _quantidade >= 0:
				_restaurar()
				_quantidade = -1
			return
		var dir := sol.global_basis.z
		var inclinacao := Vector2(dir.x, dir.z) / maxf(dir.y, 0.01)
		var mudou := loja.pecas.size() != _quantidade
		# Uma folga de 20 cm cobre o passo de 0,04 (deslocamento máximo de 13 cm).
		if not mudou and inclinacao.distance_squared_to(_inclinacao) < 0.0016:
			return
		_restaurar()
		_inclinacao = inclinacao
		if mudou:
			_quantidade = loja.pecas.size()
			_malhas.clear()
			for o in loja.pecas:
				if not is_instance_valid(o) or not is_instance_valid(o.visual) or o.id_peca in Loja.CASCA:
					continue
				for m: MeshInstance3D in o.visual.find_children("*", "MeshInstance3D", true, false):
					if m.skin == null and m.mesh != null and m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
						_malhas.append(m)
		var area := loja.retangulo_lote().grow(-0.2)
		for m in _malhas:
			if not is_instance_valid(m) or not m.is_inside_tree() or m.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
				continue
			var caixa := m.global_transform * m.get_aabb()
			if caixa.position.y < -0.2 or caixa.end.y > Forro.ALTURA - 0.1:
				continue
			var base := Rect2(caixa.position.x, caixa.position.z, caixa.size.x, caixa.size.z)
			var ponta := base
			base.position += inclinacao * (Forro.ALTURA + 0.06 - caixa.position.y)
			ponta.position += inclinacao * (Forro.ALTURA - caixa.end.y)
			if area.encloses(base) and area.encloses(ponta) and not _no_vao(base.merge(ponta)):
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				_ocultas.append(m)

	func _no_vao(projecao: Rect2) -> bool:
		for vao in aberturas:
			if vao.intersects(projecao):
				return true
		return false
