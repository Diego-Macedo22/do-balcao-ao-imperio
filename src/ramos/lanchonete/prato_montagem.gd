class_name PratoMontagem
## Prato sendo montado na estação de preparo, em código (placeholder até a Marin): o recipiente
## (filho 0) e cada camada por cima (filhos 1..), cada uma deslocada de onde caiu. As formas das camadas
## vêm de data/cozinhas.json → componentes. A origem é o fundo do recipiente.

const RAIO := {"prato": 0.12, "panela_barro": 0.1, "travessa": 0.1, "massa_pizza": 0.125, "panela": 0.09}
const FUNDO := {"prato": 0.014, "panela_barro": 0.018, "travessa": 0.014, "massa_pizza": 0.012, "panela": 0.016}
const ESPESSURA := {"monte": 0.026, "pedaco": 0.014, "disco": 0.014, "fatia": 0.005, "molho": 0.005,
	"camada": 0.012, "polvilho": 0.002, "folha": 0.004}


static func criar(recipiente: String, camadas: Array, desvios: Array = [], giro := 0.0) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "PratoMontagem"
	raiz.rotation.y = giro
	raiz.add_child(_recipiente(recipiente))
	var y := float(FUNDO.get(recipiente, 0.014))
	var r := float(RAIO.get(recipiente, 0.11))
	for i in camadas.size():
		var c: String = camadas[i]
		var no := camada(c, recipiente)
		var d: Vector2 = desvios[i] if i < desvios.size() else Vector2.ZERO
		no.position = Vector3(d.x, y, d.y)
		no.rotation.y = 0.7 * i  # pedacinhos não ficam todos no mesmo lugar
		raiz.add_child(no)
		y += _espessura(c)
	return raiz


static func altura(recipiente: String, camadas: Array) -> float:
	var y := float(FUNDO.get(recipiente, 0.014))
	for c in camadas:
		y += _espessura(str(c))
	return y


static func _espessura(c: String) -> float:
	return float(ESPESSURA.get(str(EstacaoPreparo.dados_componente(c).get("forma", "disco")), 0.01))


static func _recipiente(tipo: String) -> Node3D:
	var n := Node3D.new()
	n.name = "Recipiente"
	match tipo:
		"panela_barro":
			PratoVisual._cilindro(n, 0.12, 0.1, 0.07, 0.0, Color("#6A4434"))
			PratoVisual._cilindro(n, 0.105, 0.105, 0.002, 0.069, Color("#3A2418"))
		"travessa":
			PratoVisual._caixa(n, Vector3(0.26, 0.05, 0.18), 0.0, Color("#E8E0D0"))
			PratoVisual._caixa(n, Vector3(0.23, 0.002, 0.15), 0.049, Color("#B5704A"))
		"massa_pizza":
			PratoVisual._cilindro(n, 0.15, 0.15, 0.006, 0.0, Color("#A8742E"))  # pá de madeira
			PratoVisual._cilindro(n, 0.13, 0.13, 0.012, 0.004, Color("#F0D9A0"))
		"panela":
			PratoVisual._cilindro(n, 0.1, 0.095, 0.08, 0.0, Color("#B8BEC4"))
			PratoVisual._cilindro(n, 0.092, 0.092, 0.002, 0.079, Color("#5A6066"))
			var cabo := PratoVisual._caixa(n, Vector3(0.12, 0.012, 0.025), 0.06, Color("#2A2A2A"))
			cabo.position.x = 0.15
		_:
			PratoVisual._cilindro(n, 0.13, 0.1, 0.014, 0.0, Color("#F6F2EA"))
	return n


## Uma camada sozinha (pro soltador e pra pilha).
static func camada(c: String, recipiente := "prato") -> Node3D:
	var d := EstacaoPreparo.dados_componente(c)
	var cor := Color(str(d.get("cor", "#999999")))
	var r := float(RAIO.get(recipiente, 0.11))
	var n := Node3D.new()
	n.name = c
	var quadrado := recipiente == "travessa"
	match str(d.get("forma", "disco")):
		"monte":
			var e := PratoVisual._esfera(n, r * 0.45, cor, Vector3(0, -r * 0.45 * 0.5, 0))
			e.scale = Vector3(1.0, 0.45, 1.0)
		"pedaco":
			for i in 5:
				var ang := TAU * i / 5.0
				var p := PratoVisual._caixa(n, Vector3(0.028, 0.014, 0.022), 0.0, cor)
				p.position += Vector3(cos(ang), 0, sin(ang)) * r * 0.35
				p.rotation.y = ang
		"disco":
			PratoVisual._cilindro(n, r * 0.42, r * 0.42, 0.014, 0.0, cor)
		"fatia":
			for i in 6:
				var ang := TAU * i / 6.0
				var f := PratoVisual._cilindro(n, 0.022, 0.022, 0.005, 0.0, cor)
				f.position += Vector3(cos(ang), 0, sin(ang)) * r * 0.5
		"molho", "camada":
			var alt := 0.005 if str(d.get("forma")) == "molho" else 0.012
			if quadrado:
				PratoVisual._caixa(n, Vector3(0.22, alt, 0.14), 0.0, cor)
			else:
				PratoVisual._cilindro(n, r * 0.85, r * 0.85, alt, 0.0, cor)
		"polvilho":
			PratoVisual._pontinhos(n, r * 0.7, 0.004, cor, 12, 0.007)
		"folha":
			for i in 3:
				var ang := TAU * i / 3.0 + 0.5
				var fo := PratoVisual._esfera(n, 0.016, cor, Vector3(cos(ang), 0, sin(ang)) * r * 0.4)
				fo.scale = Vector3(1.3, 0.25, 0.8)
		_:
			PratoVisual._cilindro(n, r * 0.5, r * 0.5, 0.01, 0.0, cor)
	return n
