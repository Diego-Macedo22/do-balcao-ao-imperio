class_name Casca
## O material do piso e das paredes (casca.gdshader), no lugar do material simples que vem no .glb.

const CAMINHO := "res://src/loja/casca.gdshader"
static var _prontos := {}
static var _shaders := {}
static var original := {}  # material -> [textura, cor, aspereza, nome]: é o que vai pro modelo assado
static var _nivel := -1


## Módulo de parede ou piso? (o caminho do .glb)
static func e_casca(caminho: String) -> bool:
	return caminho.contains("/construcao/p") and (caminho.contains("/parede") or caminho.contains("/piso")) or caminho.contains("/construcao/janela_entrega")


static func de(m: StandardMaterial3D) -> ShaderMaterial:
	return por(m.albedo_texture, m.albedo_color, m.roughness, 0.0, m.resource_name)


static func por(tex: Texture2D, cor: Color, aspereza: float, metros: float, nome: String) -> ShaderMaterial:
	var chave := "%d|%s|%.2f|%.2f" % [tex.get_instance_id() if tex != null else 0, cor.to_html(), aspereza, metros]
	if _prontos.has(chave):
		return _prontos[chave]
	var m := ShaderMaterial.new()
	m.resource_name = nome
	m.shader = _shader()
	m.set_shader_parameter("detalhe", load(Materia.DETALHE))
	m.set_shader_parameter("desenho", tex)
	m.set_shader_parameter("tinta", cor)
	m.set_shader_parameter("metros", metros)
	var f := feito_de(nome)
	m.set_shader_parameter("feito_de", f)
	# piso encerado: o tampo de madeira e o porcelanato pegam a luz das lâmpadas; parede e carpete não
	m.set_shader_parameter("aspereza", aspereza if not nome.begins_with("piso") or f == Materia.TECIDO else maxf(aspereza - 0.2, 0.2))
	_prontos[chave] = m
	original[m] = [tex, cor, aspereza, nome]
	return m


static func feito_de(nome: String) -> int:
	if nome.begins_with("parede"):
		return Materia.TINTA
	for p: Array in [[Materia.DESENHADA, ["madeira", "espinha", "tabua", "quadra", "roupas", "geek"]], [Materia.TECIDO, ["carpete", "grama"]], [Materia.PEDRA, ["cimento", "terracota", "comercial", "hidraulico", "antiderrapante"]]]:
		for t: String in p[1]:
			if nome.contains(t):
				return p[0]
	return Materia.TINTA


static func _shader() -> Shader:
	if _nivel < 0:
		_nivel = Materia.nivel()
	if not _shaders.has(_nivel):
		var sh := Shader.new()
		sh.code = (load(CAMINHO) as Shader).code.replace("#include", "#define NIVEL %d\n#include" % _nivel)
		_shaders[_nivel] = sh
	return _shaders[_nivel]


static func ajustar(n: int) -> void:
	if n == _nivel:
		return
	_nivel = n
	for m: ShaderMaterial in _prontos.values():
		m.shader = _shader()


## A planta da loja mudou: onde ficam os cantos.
static func sala(r: Rect2) -> void:
	RenderingServer.global_shader_parameter_set("sala", Vector4(r.position.x, r.position.y, r.end.x, r.end.y))
