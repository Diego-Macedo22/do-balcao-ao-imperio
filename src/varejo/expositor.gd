class_name Expositor
extends ObjetoLoja
## Móvel que mostra mercadoria (parede de calçados, arara, gôndola, cesto de bolas...). O que está em cada vaga mora na
## entrada dele no layout ("expo"); o desenho segue: cada unidade vendida some da prateleira, e o móvel com tudo em cima é
## uma malha só. Interagir com a mão vazia abre a arrumação; com o carrinho de reposição, enche.

const PASSO_CONFERE := 0.35
static var _refez_quadro := -1  # um móvel refeito por quadro: a loja inteira mudando de uma vez não engasga

var _produtos: MeshInstance3D
var _assinatura := ""
var _t := 0.0
var _placa: Label3D


func preparar() -> void:
	_produtos = MeshInstance3D.new()
	_produtos.name = "Mercadoria"
	_produtos.lod_bias = 0.6  # são dezenas de peças pequenas: passa pro nível mais simples um pouco antes
	_produtos.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visual.add_child(_produtos)
	_t = randf() * PASSO_CONFERE
	refazer()


func refazer_visual(categoria: String, id: String, opcoes: Dictionary) -> void:
	super(categoria, id, opcoes)
	_assinatura = ""
	preparar()


## A entrada do layout deste móvel (é nela que a mercadoria exposta está guardada).
func entrada() -> Dictionary:
	return get_meta("dados", {})


func expo() -> Dictionary:
	return Dados.peca(id_peca).get("expo", {})


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = PASSO_CONFERE
	if _sinal() != _assinatura and _refez_quadro != Engine.get_process_frames():
		_refez_quadro = Engine.get_process_frames()
		refazer()


func _sinal() -> String:
	var s := ""
	var amostra := Mercadoria.so_amostra(entrada())
	for v: Dictionary in Mercadoria.vagas(entrada()):
		s += "%s|%d|%d;" % [v.get("p", ""), int(v.get("c", 0)), 1 if amostra else Mercadoria.na_vaga(v)]
		if v.has("p") and Mercadoria.em_oferta(str(v["p"])):
			s += "*"
	return s


## Remonta a malha com o que está em cada vaga.
func refazer() -> void:
	_assinatura = _sinal()
	var cat := expo()
	var pts: Array = cat.get("vagas", [])
	var arruma := str(cat.get("arruma", "fila"))
	var amostra := bool(cat.get("amostra", false))
	var largura := tamanho.x / maxf(_colunas(pts), 1.0) - 0.06
	var temp := Node3D.new()
	var vs := Mercadoria.vagas(entrada())
	var ofertas := 0
	for i in mini(pts.size(), vs.size()):
		var v: Dictionary = vs[i]
		if not v.has("p") or Mercadoria.produto(str(v["p"])).is_empty():
			continue
		var id := str(v["p"])
		ofertas += int(Mercadoria.em_oferta(id))
		var t := Mercadoria.tipo(id)
		var aceita: Array = cat.get("aceita", [])
		var dobrado := bool(t.get("dobrado", false)) and aceita.has("dobrado")
		var m := ModeloMercadoria.malha(id, int(v.get("c", 0)), dobrado)
		var n := 1 if amostra else mini(Mercadoria.na_vaga(v), 8)
		var lug := ModeloMercadoria.lugares(pts[i], arruma, n, m, largura)
		for k in lug.size():
			var mi := MeshInstance3D.new()
			mi.mesh = m if k == 0 or arruma in ["pilha", "monte"] else Visuais.malha_no_nivel(m, ModeloMercadoria.ERRO_ATRAS, true)
			mi.transform = lug[k]
			temp.add_child(mi)
	_produtos.mesh = Visuais._mesclar(temp)["mesh"] if temp.get_child_count() > 0 else null
	temp.free()
	_por_placa(ofertas)


static func _colunas(pts: Array) -> float:
	var xs := {}
	for p in pts:
		xs[snappedf(float(p[0]), 0.01)] = true
	return xs.size()


## Tem produto em oferta: o cartaz de desconto em cima do móvel.
func _por_placa(ofertas: int) -> void:
	if ofertas == 0:
		if _placa != null:
			_placa.queue_free()
			_placa = null
		return
	if _placa == null:
		_placa = Label3D.new()
		_placa.font = Tema.fonte()
		_placa.font_size = 44
		_placa.pixel_size = 0.0036
		_placa.outline_size = 14
		_placa.modulate = Color("#FFE14D")
		_placa.outline_modulate = Color("#C0392B")
		_placa.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		_placa.position.y = tamanho.y + 0.22
		add_child(_placa)
	_placa.text = Dados.t("vj_placa_oferta", {"n": roundi(Mercadoria.num("liquida", 0.3) * 100.0)})


## Onde o freguês para pra olhar a vaga `i` (dos dois lados, se o móvel tem dois lados).
func ponto_da_vaga(i: int) -> Vector3:
	var pts: Array = expo().get("vagas", [])
	var v: Array = pts[clampi(i, 0, pts.size() - 1)]
	var lado := -1.0 if absf(float(v[3])) > 170.0 or (float(v[2]) < -0.1 and _dois_lados()) else 1.0
	return to_global(Vector3(float(v[0]) * 0.8, 0, lado * (tamanho.z / 2.0 + 0.5)))


func _dois_lados() -> bool:
	return tamanho.z > 0.55 and tamanho.y < 1.3


## Quantas unidades cabem agora vindas do estoque.
func falta() -> int:
	var n := 0
	for i in Mercadoria.n_vagas(entrada()):
		n += Mercadoria.falta_na_vaga(entrada(), i)
	return n


## Enche as vagas com até `maximo` unidades do estoque. Devolve quantas foram.
func encher(maximo: int) -> int:
	var foi := 0
	for i in Mercadoria.n_vagas(entrada()):
		if foi >= maximo:
			break
		foi += Mercadoria.repor_vaga(entrada(), i, maximo - foi)
	return foi


func acao(j: Jogador) -> String:
	if j.segura("reposicao"):
		var n := mini(falta(), int(j.segurando.get("n", 0)))
		return Dados.t("vj_acao_encher", {"n": n}) if n > 0 else "!" + Dados.t("vj_acao_cheio")
	if j.mao_vazia():
		return Dados.t("vj_acao_arrumar", {"movel": Dados.t("obj_" + id_peca)})
	return ""


func interagir(j: Jogador) -> void:
	if j.segura("reposicao"):
		var foi := encher(int(j.segurando.get("n", 0)))
		if foi <= 0:
			return
		refazer()
		Visuais.tocar("repor", -3.0)
		var resta := int(j.segurando["n"]) - foi
		if resta > 0:
			j.segurar({"tipo": "reposicao", "n": resta})
		else:
			j.esvaziar_mao()
		return
	if j.mao_vazia():
		var t := TelaExpositor.new()
		t.loja = loja
		t.movel = self
		loja.abrir_tela(t)
