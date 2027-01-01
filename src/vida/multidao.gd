class_name Multidao
extends Node3D
## Desenha muita coisa igual com pouco: um MultiMesh por modelo, refeito a cada quadro só com quem está perto e na
## frente da câmera. Modelo sem ninguém à vista não gasta nem um draw call.
##   comecar() ... por("van", transform, dados) ... fechar()

class Lote:
	var mm: RID
	var no: MultiMeshInstance3D
	var n := 0
	var cap := 0


const SEM_FIM := AABB(Vector3(-4000, -200, -4000), Vector3(8000, 600, 8000))

const ENTRAM_NA_LOJA := ["cachorro", "gato", "guia"]  # vão com o dono até a mesa

var _lotes := {}
var desenhados := 0  # instâncias no último quadro (pro teste e pra medir)
var malhas_usadas := 0  # draw calls no último quadro


func criar(chave: String, malha: Mesh, material: Material, cap: int, longe := false) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.use_colors = true  # sem isto o Compatibility multiplica a cor do vértice por zero
	mm.mesh = malha
	mm.instance_count = cap
	mm.visible_instance_count = 0
	for i in cap:
		mm.set_instance_color(i, Color.WHITE)
	mm.custom_aabb = SEM_FIM  # quem corta o que não aparece é a conta de quem põe
	var no := MultiMeshInstance3D.new()
	no.name = chave
	no.multimesh = mm
	no.material_override = material
	no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	no.visible = false
	if not chave in ENTRAM_NA_LOJA:  # a caixa deles é o mundo inteiro: sem isto, todos levariam a conta das lâmpadas da loja
		no.layers = PortalCidade.LONGE_DA_LUZ
	if longe:
		no.sorting_offset = -1.0
	add_child(no)
	var l := Lote.new()
	l.mm = mm.get_rid()
	l.no = no
	l.cap = cap
	_lotes[chave] = l


func tem(chave: String) -> bool:
	return _lotes.has(chave)


func comecar() -> void:
	for l: Lote in _lotes.values():
		l.n = 0


func por(chave: String, t: Transform3D, dados: Color) -> void:
	var l: Lote = _lotes[chave]
	if l.n >= l.cap:
		return
	RenderingServer.multimesh_instance_set_transform(l.mm, l.n, t)
	RenderingServer.multimesh_instance_set_custom_data(l.mm, l.n, dados)
	l.n += 1


func fechar() -> void:
	desenhados = 0
	malhas_usadas = 0
	for l: Lote in _lotes.values():
		if l.no.visible != (l.n > 0):
			l.no.visible = l.n > 0
		if l.n > 0:
			RenderingServer.multimesh_set_visible_instances(l.mm, l.n)
			desenhados += l.n
			malhas_usadas += 1


func quantos(chave: String) -> int:
	return (_lotes[chave] as Lote).n if _lotes.has(chave) else 0
