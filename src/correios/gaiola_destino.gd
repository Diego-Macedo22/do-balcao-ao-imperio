class_name GaiolaDestino
extends ObjetoLoja
## Gaiola de um destino: os pacotes prontos entram aqui (na mão ou arremessados), aparecem empilhados e saem juntos num malote.
## A do bairro vira a bolsa do carteiro: são as entregas que o jogador leva pela cidade. Vazia, um toque troca o destino dela.

const VAGAS := [Vector3(-0.24, 0.17, -0.12), Vector3(0.22, 0.17, -0.14), Vector3(-0.22, 0.17, 0.18), Vector3(0.24, 0.17, 0.16), Vector3(-0.2, 0.48, -0.1),
	Vector3(0.22, 0.48, -0.06), Vector3(0.0, 0.48, 0.17), Vector3(-0.2, 0.78, -0.08), Vector3(0.2, 0.78, -0.02)]

var _pilha: MeshInstance3D
var _placa: Label3D
var _fundo: MeshInstance3D
var _viu := "?"
var _t := 0.0


func preparar() -> void:
	_pilha = MeshInstance3D.new()
	_pilha.name = "Pilha"
	add_child(_pilha)
	_fundo = Forma.caixa(Vector3(0.84, 0.22, 0.03), Color.WHITE, Vector3(0, 1.44, 0.345), 0.2)
	add_child(_fundo)
	_placa = MiniJogo.letreiro("", 48)
	_placa.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	_placa.no_depth_test = false
	_placa.pixel_size = 0.0026
	_placa.position = Vector3(0, 1.44, 0.366)
	add_child(_placa)
	add_to_group(Arremessaveis.ALVO)
	atualizar()


func destino() -> String:
	var d := str((get_meta("dados", {}) as Dictionary).get("destino", "bairro"))
	return d if Correio.destinos().has(d) else "bairro"


func cabe() -> int:
	return int(Dados.peca(id_peca).get("cabe", 14)) - Correio.em("gaiola", destino()).size()


func _process(delta: float) -> void:
	_t -= delta
	if _t <= 0.0:
		_t = 0.4
		atualizar()


func atualizar() -> void:
	var lista := Correio.em("gaiola", destino())
	var bolsa := Correio.em("bolsa").size() if destino() == "bairro" else 0
	var sinal := "%s|%d|%s" % [destino(), bolsa, str(lista.map(func(p): return int(p["id"])))]
	if sinal == _viu:
		return
	_viu = sinal
	(_fundo.mesh as BoxMesh).material = Forma.material(Correio.cor_destino(destino()), 0.25)
	_placa.text = "%s  %d" % [Correio.nome_destino(destino()), lista.size()] + ("  🛵%d" % bolsa if bolsa > 0 else "")
	_placa.font_size = Tema.tamanho(48 if _placa.text.length() < 13 else 38)
	_pilha.mesh = Correio.juntar(lista, VAGAS.map(func(v): return Transform3D(Basis(Vector3.UP, 0.25 * sin(v.x * 31.0 + v.y * 17.0)).scaled(Vector3.ONE * 0.84), v)))


# --- Na mão ---------------------------------------------------------------------------------------

func acao(j: Jogador) -> String:
	if j.segura("pacote"):
		var p := Correio.pacote(j.segurando["id"])
		if p.is_empty() or p["etapa"] != "pronto":
			return "!" + Dados.t("cor_nao_pronto" if p.get("etapa", "") != "chegada" else "cor_e_da_estante")
		if Correio.gigante(p):
			return "!" + Dados.t("cor_gigante_van")
		return Dados.t("cor_acao_por", {"d": Correio.nome_destino(destino())}) if cabe() > 0 else "!" + Dados.t("cor_gaiola_cheia")
	if j.segura("malote"):
		return Dados.t("cor_acao_devolver") if str(j.segurando["destino"]) == destino() else ""
	if not j.mao_vazia():
		return ""
	var n := Correio.em("gaiola", destino()).size()
	if destino() == "bairro":
		if n > 0 and Correio.em("bolsa").size() < int(Correio.num("bolsa", 5)):
			return Dados.t("cor_acao_bolsa", {"n": mini(n, int(Correio.num("bolsa", 5)) - Correio.em("bolsa").size())})
		if not Correio.em("bolsa").is_empty():
			return Dados.t("cor_acao_esvazia_bolsa")
	elif n > 0:
		return Dados.t("cor_acao_malote", {"n": n})
	return Dados.t("cor_acao_trocar", {"d": Correio.nome_destino(_proximo())})


func interagir(j: Jogador) -> void:
	var a := acao(j)
	if a == "" or a.begins_with("!"):
		return
	if j.segura("pacote"):
		por(Correio.pacote(j.segurando["id"]))
		j.esvaziar_mao()
		return
	if j.segura("malote"):
		loja.soltar_malote(j.esvaziar_mao())
		return
	var lista := Correio.em("gaiola", destino())
	if destino() == "bairro":
		var leva := lista.slice(0, int(Correio.num("bolsa", 5)) - Correio.em("bolsa").size())
		if leva.is_empty() and not Correio.em("bolsa").is_empty():
			for p in Correio.em("bolsa"):
				Correio.por(p, "gaiola", "bairro")
			loja.entrega_local.refazer()
			Visuais.tocar("repor")
			return
		if not leva.is_empty():
			loja.entrega_local.levar(leva)
			return
	elif not lista.is_empty():
		j.segurar(fechar_malote())
		Visuais.tocar("embrulhar")
		return
	(get_meta("dados") as Dictionary)["destino"] = _proximo()
	Visuais.tocar("pop_ui")
	atualizar()


## Tudo que está aqui num saco só (o carteiro também usa).
func fechar_malote() -> Dictionary:
	var lista := Correio.em("gaiola", destino()).slice(0, maxi(Correio.cabe_na_van(), 1))
	for p in lista:
		Correio.por(p, "malote", destino())
	atualizar()
	return {"tipo": "malote", "destino": destino(), "ids": lista.map(func(p): return int(p["id"]))}


func _proximo() -> String:
	var r := Correio.rotas()
	return str(r[(r.find(destino()) + 1) % r.size()])


func por(p: Dictionary) -> void:
	Correio.por(p, "gaiola", destino())
	Visuais.tocar_em("caixa_batendo", global_position, -10.0, 1.3)
	Efeitos.pulinho(_pilha, 0.05)
	atualizar()


# --- Arremesso ------------------------------------------------------------------------------------

func aceita_arremesso(item: Dictionary) -> bool:
	return str(item.get("tipo", "")) == "pacote" and str(Correio.pacote(item.get("id", 0)).get("etapa", "")) == "pronto" and cabe() > 0 and not Correio.gigante(Correio.pacote(item["id"]))


func ponto_de_encaixe(_item: Dictionary) -> Vector3:
	return to_global(Vector3(0, 0.75, 0.1))


func receber_arremesso(item: Dictionary, _quem: Node) -> bool:
	if not aceita_arremesso(item):
		return false
	por(Correio.pacote(item["id"]))
	return true
