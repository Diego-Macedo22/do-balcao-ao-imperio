class_name OvoFrito
extends RefCounted
## O ovo na chapa, do momento em que cai da casca até queimar: a clara nasce transparente e espalha, firma de fora pra
## dentro, dourada na borda; a gema fica alta (ou se espalha, se estourou). Usa o ovo da Marin (clara, clara2, clara3, gema, brilho).

const LARGURA := 0.19


static func criar(estourada := false) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = "OvoFrito"
	var v := Visuais.modelo("produto", "ovo", "lanchonete", Vector3(LARGURA, 0.03, LARGURA), {"cor": Color("#FFFDF4"), "cru": true})
	v.name = "Ovo"
	var caixa := Vitrine.caixa_de(v)
	v.scale *= LARGURA / maxf(maxf(caixa.size.x, caixa.size.z), 0.01)
	raiz.add_child(v)
	if estourada:
		estourar(raiz)
	return raiz


static func estourar(no: Node3D) -> void:
	no.set_meta("estourada", true)
	var gema := no.find_child("gema", true, false) as Node3D
	if gema != null:
		gema.scale = Vector3(gema.scale.x * 1.9, gema.scale.y * 0.35, gema.scale.z * 1.6)
		gema.position.y *= 0.72
	var brilho := no.find_child("brilho", true, false) as Node3D
	if brilho != null:
		brilho.visible = false


## f: 0 (acabou de cair) a 1 (no ponto). ponto "queimado" escurece tudo.
static func cozinhar(no: Node3D, f: float, ponto := "") -> void:
	var chave := "%d%s" % [int(clampf(f, 0.0, 1.0) * 12.0), ponto]
	if no == null or str(no.get_meta("cozido", "")) == chave:
		return
	no.set_meta("cozido", chave)
	f = clampf(f, 0.0, 1.0)
	var queimou := ponto == "queimado"
	for mi: MeshInstance3D in no.find_children("*", "MeshInstance3D", true, false):
		var m := StandardMaterial3D.new()
		var nome := str(mi.name)
		m.roughness = 0.35
		if nome.begins_with("clara"):
			var cor := Color("#DDE6D2").lerp(Color("#FFFDF6"), f)
			if nome != "clara":
				cor = cor.lerp(Color("#F3DDB0"), maxf(0.0, f - 0.6))  # a renda da borda doura
			m.albedo_color = Color("#4A3524") if queimou else cor
			if f < 0.95 and not queimou:
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				m.albedo_color.a = 0.42 + 0.58 * f
		elif nome.begins_with("gema"):
			m.albedo_color = Color("#5A3A1C") if queimou else Color("#F9A81E").lerp(Color("#F7BC3A"), f)
			m.roughness = 0.2
		else:
			m.albedo_color = Color(1, 1, 1, 0.8)
			mi.visible = not queimou and not no.has_meta("estourada")
		mi.material_override = m
