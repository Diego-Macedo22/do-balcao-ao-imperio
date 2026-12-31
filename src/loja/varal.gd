class_name Varal
extends Node3D
## Varal de bandeirinhas nas cores da cozinha do dia temático (ou do dia especial da loja de prateleira), na testeira da loja. Some no dia seguinte.

const VAO := 2.0


## Põe, troca ou tira o varal conforme o dia.
static func atualizar(loja: Loja) -> void:
	var velho := loja.get_node_or_null("Varal")
	if velho != null:
		velho.name = "VaralVelho"
		velho.queue_free()
	var coz := Cardapio.tema()
	var cores: Array = Cardapio.CORES[coz] if coz != "" else Fantasia.bandeirinhas()
	if cores.is_empty():
		return
	var v := Varal.new()
	v.name = "Varal"
	loja.add_child(v)
	v._montar(loja, cores)


func _montar(loja: Loja, cores: Array) -> void:
	var a := loja.retangulo_lote()
	var n := maxi(int(a.size.x / VAO), 2)
	var passo := a.size.x / n
	for k in n:
		var m := PratosMundo.peca("loja:varal_bandeirinhas")
		for mi in m.find_children("*", "MeshInstance3D", true, false):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			for s in (mi as MeshInstance3D).mesh.get_surface_count():
				var mat := (mi as MeshInstance3D).mesh.surface_get_material(s)
				var nome := mat.resource_name if mat != null else ""
				if nome in ["cor_a", "cor_b"]:
					var novo := mat.duplicate() as BaseMaterial3D
					novo.albedo_color = Color(cores[int(nome == "cor_b") ^ (k % 2)])
					(mi as MeshInstance3D).set_surface_override_material(s, novo)
		m.scale.x *= passo / VAO
		m.position = Vector3(a.position.x + passo * (k + 0.5), 2.44 if Negocio.atual().eh_varejo() else 2.86, loja.porta.global_position.z + 0.34)
		add_child(m)
