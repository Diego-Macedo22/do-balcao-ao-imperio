class_name Cabideiro
extends ObjetoLoja
## Cabideiro de pé com as roupas do jogador: tocar abre o guarda-roupa (tela_guarda_roupa.gd). O desenho é por código.

func _desenho_proprio(_opcoes: Dictionary) -> Node3D:
	return desenho()


static func desenho() -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "Visual"
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pau := Color("#8A5A34")
	FigurinoPecas._volta(st, [[0.0, 0.0], [0.24, 0.0], [0.25, 0.03], [0.07, 0.06], [0.028, 0.08], [0.026, 1.62], [0.045, 1.66], [0.0, 1.71]], pau)
	for k in 4:
		var a := TAU * k / 4.0 + 0.4
		var d := Vector3(cos(a), 0, sin(a))
		Fachada._caixa(st, Vector3.ZERO, Vector3(0.2, 0.03, 0.03), pau.darkened(0.1), Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3.BACK, 0.5), d * 0.1 + Vector3(0, 1.5, 0)))
	# um terno e um avental pendurados
	for q in [[0.4, Color("#26365E"), Color("#FFFFFF")], [0.4 + PI, Color("#D9512F"), Color("#FFF1D6")]]:
		var xf := Transform3D(Basis(Vector3.UP, -float(q[0]) + PI / 2.0), Vector3(cos(q[0]), 0, sin(q[0])) * 0.19)
		for n in [[0.34, 0.26, 1.33, 0.14], [0.38, 0.44, 0.98, 0.16]]:
			Fachada._caixa(st, Vector3(0, n[2], 0), Vector3(n[0], n[1], n[3] * 0.6), q[1], xf)
		Fachada._caixa(st, Vector3(0, 1.3, 0.05), Vector3(0.1, 0.22, 0.02), q[2], xf)
	FigurinoPecas._volta(st, [[0.0, 1.66], [0.2, 1.665], [0.2, 1.68], [0.115, 1.69], [0.105, 1.8], [0.0, 1.82]], Color("#E8C987"))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = FigurinoPecas.material()
	raiz.add_child(mi)
	return raiz


func acao(j: Jogador) -> String:
	return Dados.t("acao_guarda_roupa") if j.mao_vazia() else ""


func interagir(_j: Jogador) -> void:
	loja.abrir_guarda_roupa()
