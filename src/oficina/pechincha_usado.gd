class_name PechinchaUsado
extends RefCounted
## Comprar um usado: o vendedor pede um preço, o jogador oferece. Cada defeito que ele achou na inspeção é um argumento.
## Oferta boa fecha, oferta média vira contraproposta, oferta ruim gasta a paciência (três e ele vai embora).

const JEITOS := {"apressado": [0.42, 0.85], "apegado": [0.66, 1.05], "esperto": [0.56, 1.0], "tranquilo": [0.50, 0.92]}

var vale := 100.0  # quanto dá pra revender de verdade, já com os defeitos
var pede := 90.0
var minimo := 50.0
var jeito := "tranquilo"
var paciencia := 3
var argumentos := 0  # defeitos achados que ainda não foram mostrados
var fechou := false
var foi_embora := false


static func nova(cheio: float, estado: float, achados: int, rng: RandomNumberGenerator) -> PechinchaUsado:
	var n := PechinchaUsado.new()
	n.jeito = JEITOS.keys()[rng.randi() % JEITOS.size()]
	n.vale = snappedf(cheio * estado, 1.0)
	n.pede = snappedf(cheio * float(JEITOS[n.jeito][1]) * rng.randf_range(0.82, 0.95), 1.0)
	n.minimo = cheio * float(JEITOS[n.jeito][0]) * rng.randf_range(0.92, 1.08) * lerpf(estado, 1.0, 0.45)
	n.minimo = minf(n.minimo, n.pede * 0.92)
	n.argumentos = achados
	return n


## Mostra um defeito: ele baixa o que pede e o mínimo que aceita.
func mostrar_defeito() -> void:
	if argumentos <= 0 or fechou or foi_embora:
		return
	argumentos -= 1
	pede = snappedf(pede * 0.88, 1.0)
	minimo = minf(minimo * 0.90, pede * 0.95)


## Devolve "aceitou", "contra", "ofendido" ou "embora".
func oferecer(v: float) -> String:
	if fechou or foi_embora:
		return ""
	if v >= pede or v >= minimo:
		fechou = true
		return "aceitou"
	paciencia -= 1 if v >= minimo * 0.72 else 2
	if paciencia <= 0:
		foi_embora = true
		return "embora"
	if v < minimo * 0.72:
		return "ofendido"
	pede = snappedf(maxf(lerpf(pede, minimo, 0.5), minimo), 1.0)
	return "contra"
