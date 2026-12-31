class_name MiniLacre
extends MiniCorreio
## Mala diplomática não se abre, não se encaixota e não se pergunta: pingar a cera até o anel e bater o sinete do Pombo no meio dela.

const BOM := Vector2(0.72, 0.94)
const RAIO := 0.062

var _cera := 0.0
var _pronta := false  # a cera já está no ponto: falta o sinete
var _alvo: Vector3
var _poca: MeshInstance3D
var _sinete: Node3D
var _anel: Node3D
var _pingo := 0.0
var _t := 0.0


func comecar() -> void:
	var n := coisa(0.34)
	n.rotation.x = -PI / 2.0  # deitada: a frente pra cima
	n.position = centro() + Vector3(0, 0.06, 0.11)
	add_child(n)
	_alvo = centro() + Vector3(0.0, 0.127, 0.01)
	_anel = anel(RAIO * BOM.y, 0.005, Color("#FFD23F"))
	_anel.position = _alvo + Vector3(0, 0.004, 0)
	add_child(_anel)
	_poca = MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = RAIO * 0.92
	c.bottom_radius = RAIO
	c.height = 0.012
	c.radial_segments = 18
	c.material = Forma.material(Color("#C8303B"), 0.55)
	_poca.mesh = c
	_poca.position = _alvo
	_poca.visible = false
	add_child(_poca)
	_sinete = Node3D.new()
	_sinete.add_child(Forma.cilindro(0.04, 0.02, Color("#E3B23C"), Vector3(0, 0.01, 0), 0.8))
	_sinete.add_child(Forma.cilindro(0.014, 0.07, Color("#6B4A34"), Vector3(0, 0.055, 0)))
	_sinete.add_child(Forma.esfera(0.024, Color("#6B4A34"), Vector3(0, 0.10, 0)))
	_sinete.position = centro() + Vector3(0.33, 0, 0.02)
	add_child(_sinete)


func plano() -> float:
	return centro().y + 0.12


func dica() -> String:
	return Dados.t("mini_cor_lacre_dica2") if _pronta else super()


func progresso() -> float:
	return clampf(_cera, 0.0, 1.0)


func faixa_boa() -> Vector2:
	return BOM if not _pronta else Vector2.ZERO


func andar(delta: float) -> void:
	if terminou:
		return
	_t += delta
	if _pronta:  # o sinete balança por cima: bater quando passa pelo meio
		_sinete.position = _alvo + Vector3(sin(_t * 2.6) * 0.09, 0.11, 0)
		return
	if not apertado:
		return
	_cera += delta * 0.42
	_pingo -= delta
	if _pingo <= 0.0:
		_pingo = 0.16
		Visuais.tocar("pop_ui", -16.0, 0.6)
		Efeitos.rajada(self, _alvo + Vector3(0, 0.10, 0), Color("#C8303B"), 3, 0.012, 0.3)
	_poca.visible = true
	_poca.scale = Vector3(maxf(_cera, 0.12), 1.0, maxf(_cera, 0.12))
	if _cera >= 1.0:
		_cera = 0.45
		_poca.scale = Vector3(_cera, 1.0, _cera)
		errou(_alvo, "cor_lacre_escorreu")
		apertado = false


func soltar() -> void:
	if _pronta or terminou or _cera < BOM.x:
		return
	_pronta = true
	_anel.queue_free()
	_t = -0.6
	Visuais.tocar("encaixe_bom", -8.0)


func apertar() -> void:
	if not _pronta or terminou:
		return
	var fora := absf(_sinete.position.x - _alvo.x)
	var n := "perfeito" if fora < 0.016 else ("bom" if fora < 0.04 else "torto")
	if erros > 0 and n == "perfeito":
		n = "bom"
	fez["lacre"] = n
	fez["caixa"] = str(pacote["tam"])
	_sinete.create_tween().tween_property(_sinete, "position:y", _alvo.y + 0.006, 0.07)
	Visuais.tocar("carimbo", -2.0, 0.8)
	recado(Dados.t("cor_lacre_" + n), _alvo + Vector3(0, 0.16, 0), cor_nota(n), 48, 1.0)
	fim(n, 1.0)


func demo() -> Array:
	return demo_segurar(_alvo, 1.7) if not _pronta else demo_toque(_alvo)


func gesto() -> Array:
	return []
