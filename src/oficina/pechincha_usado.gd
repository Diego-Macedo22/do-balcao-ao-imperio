class_name PechinchaUsado
extends RefCounted
## Comprar de quem quer vender (um usado, uma joia): ele pede um preço e a conversa anda como conversa de gente. Conforme a oferta,
## o jeito dele e o clima, ele fecha, gosta e pede mais um pouco, diz que falta pouco, acha baixo e faz outro preço, se ofende,
## recusa e continua ali, dá a última palavra ou vai embora.
## Argumento certo pra pessoa baixa o preço; errado azeda. O jeito não é dito: aparece no que ele fala e no que ele faz.
## Quem examinou bem (`conhece`) argumenta melhor; a lábia é a mesma de toda negociação do jogo (Negociacao.labia).

## minimo e pede: partes do valor cheio. calma: quantas ofertas ruins aguenta.
const JEITOS := {
	"apressado": {"minimo": 0.42, "pede": 0.85, "gosta": ["agora"], "detesta": ["cuidado"], "calma": 3},
	"apegado": {"minimo": 0.66, "pede": 1.05, "gosta": ["cuidado"], "detesta": ["agora"], "calma": 4},
	"esperto": {"minimo": 0.56, "pede": 1.00, "gosta": ["pesquisa"], "detesta": ["agora"], "calma": 4},
	"tranquilo": {"minimo": 0.50, "pede": 0.92, "gosta": ["casa", "cuidado"], "detesta": [], "calma": 5},
	"desconfiado": {"minimo": 0.54, "pede": 0.98, "gosta": ["casa", "pesquisa"], "detesta": ["agora"], "calma": 3},
	"colecionador": {"minimo": 0.62, "pede": 1.08, "gosta": ["cuidado", "pesquisa"], "detesta": ["casa"], "calma": 4}}
const ARGUMENTOS := ["falso", "defeito", "pesquisa", "cuidado", "agora", "casa"]
const SABE := ["esperto", "colecionador"]  # estes conhecem o que têm na mão
const RARO := 1.45
const CONHECE := {"perfeito": 1.0, "bom": 0.6, "torto": 0.2}
const VARIA := 3  # falas diferentes de cada tipo

var vale := 100.0  # quanto dá pra revender de verdade, já com os defeitos
var pede := 90.0
var minimo := 50.0
var jeito := "tranquilo"
var paciencia := 3
var clima := 0.5  # 0 azedo, 1 amigo
var conhece := 0.6
var raro := false
var sabe_raro := false
var falso := false  # a peça não é o que ele diz
var desconfia := false  # quem compra acha que não é (certo ou errado)
var argumentos := 0  # defeitos achados que ainda não foram mostrados
var usados: Array = []
var ultima := false  # a última palavra dele: agora é pegar ou largar
var fechou := false
var foi_embora := false
var estado := "aberta"  # aberta, pede_mais, quase, baixa, ofendido, recusou, ultima, aceitou, embora
var abriu := 90.0
var _pediu_mais := false
var _melhor := 0.0  # a maior oferta até aqui
var _rng: RandomNumberGenerator


static func nova(cheio: float, estado_dele: float, achados: int, rng: RandomNumberGenerator, p_conhece := 0.6, p_raro := false) -> PechinchaUsado:
	var n := PechinchaUsado.new()
	n._rng = rng
	n.jeito = JEITOS.keys()[rng.randi() % JEITOS.size()]
	n.conhece = p_conhece
	n.raro = p_raro
	n.sabe_raro = p_raro and SABE.has(n.jeito)
	var j: Dictionary = JEITOS[n.jeito]
	var extra := RARO if p_raro else 1.0
	n.vale = snappedf(cheio * estado_dele * extra, 1.0)
	var acha := cheio * (extra if n.sabe_raro else 1.0)  # quanto ELE acha que vale
	n.pede = maxf(snappedf(acha * float(j["pede"]) * rng.randf_range(0.82, 0.95), 1.0), 4.0)
	n.minimo = acha * float(j["minimo"]) * rng.randf_range(0.92, 1.08) * lerpf(estado_dele, 1.0, 0.45)
	n.minimo = minf(n.minimo, n.pede * 0.92)
	n.abriu = n.pede
	n.argumentos = achados
	n.paciencia = int(j["calma"])
	n.clima = clampf(0.45 + 0.08 * (Jogo.reputacao - 3.0) + 0.15 * Negociacao.labia(), 0.25, 0.8)
	return n


func acabou() -> bool:
	return fechou or foi_embora


## O que ainda dá pra dizer: defeito só se achou, pesquisa só se examinou direito, a fama da casa só se ela existe.
func disponiveis() -> Array:
	return ARGUMENTOS.filter(func(a):
		match a:
			"falso": return desconfia and not usados.has(a)
			"defeito": return argumentos > 0
			"pesquisa": return not usados.has(a) and conhece >= 0.5
			"casa": return not usados.has(a) and Jogo.reputacao >= 3.5
		return not usados.has(a))


## Mostra um defeito: ele baixa o que pede e o mínimo que aceita.
func mostrar_defeito() -> void:
	argumentar("defeito")


## Devolve "cola" (baixou), "nada" (não fez efeito) ou "azeda" (irritou). "" = não dá pra usar agora.
func argumentar(qual: String) -> String:
	if acabou() or not disponiveis().has(qual):
		return ""
	if qual == "defeito":  # defeito é fato: sempre pesa, mas ouvir mal do que se ama dói
		argumentos -= 1
		_baixar(0.88, 0.90)
		if jeito == "apegado":
			clima = maxf(clima - 0.12, 0.0)
		return "cola"
	usados.append(qual)
	if qual == "falso":
		return _desmascarar()
	var j: Dictionary = JEITOS[jeito]
	if (j["detesta"] as Array).has(qual):
		clima = maxf(clima - 0.25, 0.0)
		paciencia = maxi(paciencia - 1, 1)
		return "azeda"
	var chance := 0.25 + 0.3 * Negociacao.labia() + 0.2 * (conhece - 0.5) + 0.25 * (clima - 0.5)
	if (j["gosta"] as Array).has(qual) or _rng.randf() < chance:
		var forca := 0.06 + 0.05 * Negociacao.labia() + (0.04 * conhece if qual == "pesquisa" else 0.0)
		_baixar(1.0 - forca, 1.0 - forca)
		clima = minf(clima + 0.18, 1.0)
		return "cola"
	return "nada"


## "Isto não é ouro." Se for verdade, o preço desaba (ou ele recolhe a peça e some); se não for, ele se ofende com razão.
func _desmascarar() -> String:
	if not falso:
		clima = maxf(clima - 0.35, 0.0)
		paciencia = maxi(paciencia - 1, 1)
		minimo = minf(minimo * 1.06, pede)
		return "azeda"
	if jeito == "esperto" and _rng.randf() < 0.5:  # esse sabia
		foi_embora = true
		estado = "embora"
		return "nada"
	pede = maxf(snappedf(vale * 0.9, 1.0), 2.0)
	minimo = vale * 0.5
	argumentos = 0
	return "cola"


func _baixar(p: float, m: float) -> void:
	pede = snappedf(pede * p, 1.0)
	minimo = minf(minimo * m, pede * 0.95)


## Contar que a peça vale mais do que ele pensa: paga-se mais, mas a loja ganha fama e a conversa vira amizade.
func contar_que_e_raro() -> bool:
	if not raro or sabe_raro or conhece < 0.9 or acabou():
		return false
	sabe_raro = true
	pede = snappedf(pede * 1.22, 1.0)
	minimo = minf(minimo * 1.18, pede * 0.9)
	clima = 1.0
	paciencia = maxi(paciencia, 3)
	return true


## O que ele responde: "aceitou", "pede_mais" (gostou, quer um pouco mais), "quase", "baixa" (faz outro preço), "recusou" (não mexe, mas
## continua ali), "ofendido", "ultima" (pegar ou largar) ou "embora".
func oferecer(v: float) -> String:
	if acabou():
		return ""
	estado = _responder(v)
	_melhor = maxf(_melhor, v)
	fechou = estado == "aceitou"
	foi_embora = estado == "embora"
	if fechou:
		_aprender()
	return estado


func _responder(v: float) -> String:
	if v >= pede:
		return "aceitou"
	if v >= minimo:
		# cabe no que ele aceita: mas quem não está com pressa tenta mais um pouco, uma vez
		if not _pediu_mais and not ultima and jeito != "apressado" and v < lerpf(minimo, pede, 0.55) and _rng.randf() > clima * 0.7:
			_pediu_mais = true
			pede = maxf(snappedf(lerpf(v, pede, 0.45), 1.0), v + 1.0)
			return "pede_mais"
		return "aceitou"
	if ultima:
		return "embora"
	var perto := v / minimo
	var teimou := v <= _melhor  # repetiu (ou baixou) a oferta que ele já não quis
	paciencia -= 2 if perto < 0.72 else 1
	clima = maxf(clima - (0.2 if perto < 0.72 else (0.08 if teimou else 0.03)), 0.0)
	if paciencia <= 0:
		if perto < 0.72 or clima < 0.12:
			return "embora"
		ultima = true
		paciencia = 1
		pede = maxf(snappedf(minimo * 1.03, 1.0), 1.0)
		return "ultima"
	if perto < 0.72:
		return "ofendido"
	if teimou:
		return "recusou"
	pede = snappedf(maxf(lerpf(pede, minimo, 0.6 if perto >= 0.9 else 0.4), minimo), 1.0)
	return "quase" if perto >= 0.9 else "baixa"


## Fechou abaixo do que ele pediu no começo: a lábia cresce (a mesma da venda de móveis e de clientes).
func _aprender() -> void:
	if Jogo.demo:
		return
	var x := Jogo.extra("negocio")
	x["fechados"] = int(x.get("fechados", 0)) + 1
	if pede < abriu:
		Progressao.ganhar("pechincha")


## O clima em palavra, pra quem prefere ler do que olhar a barra.
func clima_id() -> String:
	return "azedo" if clima < 0.25 else ("frio" if clima < 0.45 else ("bom" if clima < 0.75 else "otimo"))
