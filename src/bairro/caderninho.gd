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
	add_child(Visuais.modelo("prop", "caderninho", "", Vector3(0.21, 0.05, 0.27), {"cor": Color("#C9503A")}))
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
	return pode(loja)


## Já tem alguém anotado e esta loja usa caderninho?
static func pode(p_loja: Loja) -> bool:
	return Bairro.ligado() and not is_instance_valid(p_loja.dia_zero) and not Negocio.atual().eh_varejo() and not TelaCaderninho.conhecidos().is_empty()


func _ver() -> void:
	_marca.visible = not Bairro.devedores().is_empty()


static func abrir(p_loja: Loja, quem := "", da_pausa := false) -> void:
	var t := TelaCaderninho.new()
	t.loja = p_loja
	t.foco = quem
	if da_pausa:
		t.vindo_da_pausa()
	p_loja.abrir_tela(t)
