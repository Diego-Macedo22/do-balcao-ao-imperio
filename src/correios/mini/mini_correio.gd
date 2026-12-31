class_name MiniCorreio
extends MiniOficina
## Base dos trabalhos de mão dos correios. `pacote` é o que está em cima da mesa; o que se descobre ou decide aqui
## fica em `fez` e só vale no fim (sair no meio não gasta nada).

const PERTO := 0.085

var pacote: Dictionary = {}
var fez: Dictionary = {}


## A coisa (ou a caixa fechada), do tamanho que cabe no tapete.
func coisa(largura_max := 0.2, fechada := false) -> Node3D:
	var p := pacote.duplicate()
	if not fechada:
		p["caixa"] = ""
	return Forma.ajustar(Correio.visual(p), largura_max)


## A caixa aberta em volta do que está no meio da mesa, só as beiradas.
func paredes(alto: float, cor := Correio.PAPELAO) -> void:
	for l: Array in [[Vector3(0.38, alto, 0.008), Vector3(0, alto / 2.0, -0.15)], [Vector3(0.38, alto * 0.45, 0.008), Vector3(0, alto * 0.225, 0.15)],
			[Vector3(0.008, alto, 0.30), Vector3(-0.19, alto / 2.0, 0)], [Vector3(0.008, alto, 0.30), Vector3(0.19, alto / 2.0, 0)]]:
		add_child(Forma.caixa(l[0], cor, centro() + l[1], 0.1))


func placa(texto_: String, pos: Vector3, tamanho := 40, cor := Color("#FFF8EE")) -> Label3D:
	var l := letreiro(texto_, tamanho)
	l.modulate = cor
	l.position = pos
	add_child(l)
	return l


func seguir(no: Node3D, delta: float, alto := 0.05) -> void:
	no.position = no.position.lerp(Vector3(ponta.x, centro().y + alto, ponta.z), minf(delta * 22.0, 1.0))
