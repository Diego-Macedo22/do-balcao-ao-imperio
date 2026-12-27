class_name Caderninho
extends Node3D
## O caderninho do fiado, do lado da caixa registradora (anda junto com ela). Enquanto alguém deve, tem um papelzinho
## marcando a página. Tocar abre a TelaCaderninho.

var loja: Loja
var _marca: MeshInstance3D


static func por_ao_lado(caixa: CaixaRegistradora) -> void:
	if Negocio.atual().eh_varejo() or caixa.has_node("Caderninho"):
		return
	var c := Caderninho.new()
	c.name = "Caderninho"
	c.loja = caixa.loja
	c.position = Vector3(caixa.tamanho.x / 2.0 + 0.16, 0.0, -0.05)
	c.rotation.y = 0.25
	caixa.add_child(c)


func _ready() -> void:
	_caixinha(Vector3(0.2, 0.012, 0.27), Vector3(0, 0.006, 0), Color("#B5432F"))
	_caixinha(Vector3(0.185, 0.022, 0.255), Vector3(0.004, 0.022, 0), Color("#FFF3DC"))
	_caixinha(Vector3(0.2, 0.01, 0.27), Vector3(0, 0.038, 0), Color("#C9503A"))
	_caixinha(Vector3(0.11, 0.004, 0.07), Vector3(0.01, 0.045, -0.04), Color("#FFE9C2"))
	_caixinha(Vector3(0.014, 0.014, 0.2), Vector3(0.05, 0.05, 0.04), Color("#2F6FB5")).rotation.y = 0.5
	_marca = _caixinha(Vector3(0.03, 0.004, 0.08), Vector3(-0.05, 0.03, 0.16), Color("#FFC93C"))
	PontoToque.criar(self, Vector3(0.28, 0.16, 0.34), Vector3(0, 0.07, 0), func() -> String: return Dados.t("bai_acao_caderninho") if _tem_pagina() else "",
		func(_j: Jogador): abrir(loja))
	Eventos.aconteceu.connect(func(_f): _ver())
	Eventos.fase_mudou.connect(func(_f): _ver())
	_ver()


func _caixinha(tam: Vector3, onde: Vector3, cor: Color) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = tam
	m.mesh = b
	var mat := StandardMaterial3D.new()
	mat.albedo_color = cor
	mat.roughness = 0.9
	m.material_override = mat
	m.position = onde
	add_child(m)
	return m


func _tem_pagina() -> bool:
	return Bairro.ligado() and not TelaCaderninho.conhecidos().is_empty()


func _ver() -> void:
	_marca.visible = not Bairro.devedores().is_empty()


static func abrir(p_loja: Loja, quem := "") -> void:
	var t := TelaCaderninho.new()
	t.loja = p_loja
	t.foco = quem
	p_loja.abrir_tela(t)
