class_name MiniMundo
extends MiniJogo
## Base dos minijogos das Cozinhas do Mundo: título e dica saem dos textos do passo (mini_<passo>[_<txt>]).


func titulo() -> String:
	return texto()


func dica() -> String:
	return texto_dica()


func rid() -> String:
	return movel.preparo["receita"]


func arte() -> Dictionary:
	return movel.preparo["arte"]


## Gasta o ingrediente do passo (uma vez só). Faltou no estoque: avisa, e o prato segue sem ele.
func gastar(ing: String) -> bool:
	if ing == "" or movel.montagem.has(ing):
		return true
	if movel.por(ing):
		return true
	recado(Dados.t("chef_acabou"), centro() + Vector3(0, 0.12, 0), Mira.COR_LONGE.lightened(0.3), 30)
	return false


## Setas escolhem entre `pontos` (Vector3), uma de cada vez. Devolve o índice novo.
var _rep := 0.0


func escolher(v: Vector2, delta: float, atual: int, pontos: Array) -> int:
	_rep -= delta
	if v.length() < 0.4:
		_rep = 0.0
		return atual
	if _rep > 0.0 or pontos.is_empty():
		return atual
	_rep = 0.24
	var melhor := atual
	var d := INF
	for k in pontos.size():
		if k == atual:
			continue
		var q := Vector2(pontos[k].x - ponta.x, pontos[k].z - ponta.z)
		if q.length() < 0.004 or q.normalized().dot(v.normalized()) < 0.35:
			continue
		var peso := q.length() * (2.0 - q.normalized().dot(v.normalized()))
		if peso < d:
			d = peso
			melhor = k
	return melhor


static func pular(no: Node3D, ate: Vector3, dura := 0.32, alto := 0.12) -> Tween:
	var de := no.position
	var tw := no.create_tween()
	tw.tween_method(func(x: float): no.position = de.lerp(ate, x) + Vector3(0, sin(x * PI) * alto, 0), 0.0, 1.0, dura)
	return tw
