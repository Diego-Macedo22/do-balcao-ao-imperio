class_name CorpoCarga
extends Node3D
## O desenho de um carro de carga, parado ou andando: a casca numa malha só, rodas e volante que giram, as duas folhas da traseira e a
## carga no lugar em que foi arrumada. O modelo anda pro +X; quem usa vira o nó como precisar.

const ABERTA := 2.0  # rad
const RAIO := 0.34
const LISO := "/produtos/carro"  # só é madeira ou metal o que o modelo disser: laranja de lataria não é tábua

var modelo := ""
var volante: Node3D
var aberto := 0.0
var _abre := 0.0
var _rodas: Array[Node3D] = []
var _portas: Array[Node3D] = []
var _carga: MeshInstance3D
var _viu := "?"
var _rolou := 0.0


static func criar(p_modelo: String, c1 := Color("#E4572E"), c2 := Color("#A83A1E")) -> CorpoCarga:
	var n := CorpoCarga.new()
	n.name = "Corpo"
	n.modelo = p_modelo
	n._montar(c1, c2)
	return n


func _montar(c1: Color, c2: Color) -> void:
	var cru: Node3D = (load("res://assets/modelos/loja/correios/%s.glb" % modelo) as PackedScene).instantiate()
	Visuais.aplicar_vidros(cru)
	Forma.tingir(cru, c1, c2)
	for mi: MeshInstance3D in cru.find_children("*", "MeshInstance3D", true, false):  # a cor da casa é pintura de carro
		for s in mi.mesh.get_surface_count():
			if mi.get_surface_override_material(s) is StandardMaterial3D:
				var m := mi.get_surface_override_material(s).duplicate() as StandardMaterial3D
				m.resource_name = "carro_mttinta"
				m.roughness = 0.32
				mi.set_surface_override_material(s, m)
	for nome: String in ["roda0", "roda1", "roda2", "roda3", "porta_e", "porta_d", "volante"]:
		var r := cru.find_child(nome, true, false) as Node3D
		var xf := Visuais._transform_ate(r, cru)
		r.get_parent().remove_child(r)
		r.owner = null
		var junta := MeshInstance3D.new()  # cada peça que mexe é um desenho só
		junta.name = nome
		var fora := Node3D.new()
		r.transform = Transform3D.IDENTITY
		fora.add_child(r)
		junta.mesh = Visuais._mesclar(fora, LISO)["mesh"]
		fora.free()
		r = junta
		add_child(r)
		r.transform = xf.scaled(Vector3.ONE * Volume.ESCALA_CARRO)
		if nome.begins_with("roda"):
			var eixo := Node3D.new()  # o pivô esterça, a roda gira dentro dele
			eixo.position = r.position
			add_child(eixo)
			remove_child(r)
			eixo.add_child(r)
			r.transform = Transform3D(r.basis, Vector3.ZERO)
			_rodas.append(r)
		elif nome.begins_with("porta"):
			_portas.append(r)
		else:
			volante = r
	var casca := MeshInstance3D.new()
	casca.mesh = Visuais._mesclar(cru, LISO)["mesh"]
	cru.free()
	casca.scale = Vector3.ONE * Volume.ESCALA_CARRO
	add_child(casca)
	_carga = MeshInstance3D.new()
	add_child(_carga)


func ficha() -> Dictionary:
	return Volume.carro(modelo)


func medida() -> Vector3:
	return Volume.v3(ficha()["corpo"])


func rodar(metros: float) -> void:
	_rolou = wrapf(_rolou - metros / (RAIO * Volume.ESCALA_CARRO), -PI, PI)
	for r in _rodas:
		r.rotation.z = _rolou


## Rodas da frente e volante. `a` em rad, positivo = direita.
func estercar(a: float) -> void:
	for i in [2, 3]:
		(_rodas[i].get_parent() as Node3D).rotation.y = -a


## Abre (1) ou fecha (0) as portas de trás.
func abrir(k: float) -> void:
	_abre = k


func _process(delta: float) -> void:
	if is_equal_approx(aberto, _abre):
		return
	aberto = move_toward(aberto, _abre, delta * 2.6)
	var a := smoothstep(0.0, 1.0, aberto) * ABERTA
	_portas[0].rotation.y = -a
	_portas[1].rotation.y = a


func mostrar(lista: Array) -> void:
	var sinal := str(lista.map(func(p): return [p["id"], p.get("casa", 0)]))
	if sinal == _viu:
		return
	_viu = sinal
	_carga.mesh = Correio.juntar(lista, Volume.arrumacao(lista, modelo)) if not lista.is_empty() else null


## Ponto do modelo no espaço de quem anda pro -Z.
static func pra_frente(p: Vector3) -> Vector3:
	return Vector3(p.z, p.y, -p.x)
