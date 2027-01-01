class_name PacoteSolto
extends StaticBody3D
## Um pacote largado na loja (balcão, mesa, chão, calçada): dá pra mirar, ler e pegar. É só o espelho do que está no Correio:
## quem cria e tira é a LojaCorreios.

const LONGE := 3.2  # m: a etiqueta só aparece de perto

var id := 0
var loja: Node
var _etiqueta: Label3D
var _visual: Node3D


static func criar(p_loja: Node, p: Dictionary) -> PacoteSolto:
	var s := PacoteSolto.new()
	s.loja = p_loja
	s.id = int(p["id"])
	s.name = "Pacote%d" % s.id
	s.collision_layer = 2 | (Loja.LIMITE_JOGADOR if Volume.eh(p) else 0)  # no sofá a gente esbarra
	s.collision_mask = 0
	var m := Correio.medida(p)
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = m + Vector3(0.08, 0.06, 0.08)
	cs.shape = b
	cs.position.y = m.y / 2.0
	s.add_child(cs)
	s._visual = Correio.visual(p)
	s.add_child(s._visual)
	s._etiqueta = MiniJogo.letreiro("", 34)
	s._etiqueta.pixel_size = 0.0022
	s._etiqueta.no_depth_test = false
	s._etiqueta.position.y = m.y + 0.13
	s._etiqueta.visibility_range_end = LONGE
	s.add_child(s._etiqueta)
	p_loja.add_child(s)
	s.position = Correio.pos_de(p)
	s.rotation.y = 0.12 * sin(s.id * 2.7) if not Volume.eh(p) else 0.0
	s.atualizar()
	return s


func dados() -> Dictionary:
	return Correio.pacote(id)


func atualizar() -> void:
	var p := dados()
	if p.is_empty():
		return
	position = Correio.pos_de(p)
	_etiqueta.text = Correio.codigo(p) + (" · %.0f kg" % float(p["peso"]) if Volume.eh(p) else "")
	_etiqueta.modulate = Correio.cor_destino(p["selo"]).lightened(0.55) if str(p["selo"]) != "" else Color("#FFF3DC")


func acao(j: Jogador) -> String:
	var p := dados()
	if p.is_empty():
		return ""
	if not j.mao_vazia():
		return "" if j.segura("pacote") else Dados.t("acao_mao_cheia")
	if Volume.eh(p):
		return Dados.t("vol_acao_preparar" if p["etapa"] == "recebido" else "vol_acao_pegar", {"o": Correio.conteudo(p)})
	return Dados.t("cor_acao_pegar", {"o": Correio.resumo(p)})


func interagir(j: Jogador) -> void:
	if Volume.eh(dados()) and j.mao_vazia():
		if dados()["etapa"] == "recebido":
			loja.preparar_volume(dados())
		else:
			loja.pegar_volume(j, dados())
	elif j.mao_vazia() and not dados().is_empty():
		loja.pegar_pacote(j, dados())
