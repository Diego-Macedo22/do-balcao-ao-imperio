class_name Chao
extends RefCounted
## Onde está o chão de verdade debaixo de um ponto. Gente não é chão: o raio atravessa o jogador, os fregueses e a equipe
## (todos na camada 1, a mesma da rua) e só para no que é do mundo.
##
## Nasceu do bug da moto que flutuava: ao descer, o raio que procurava a rua batia no corpo do próprio jogador, na cápsula
## que faz o comprimento da moto, e a moto "pousava" em cima dela, a 68 cm do asfalto.

const GENTE_MAX := 8  # quantas pessoas empilhadas no mesmo raio dá pra atravessar


## Altura do chão entre as alturas `de` (em cima) e `ate` (embaixo) no ponto x, z de `p`. NAN se não tem chão ali.
static func altura(espaco: PhysicsDirectSpaceState3D, p: Vector3, de: float, ate: float, fora: Array[RID] = []) -> float:
	var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, de, p.z), Vector3(p.x, ate, p.z), 1)
	var pular := fora.duplicate()
	for i in GENTE_MAX:
		q.exclude = pular
		var r := espaco.intersect_ray(q)
		if r.is_empty():
			return NAN
		if not (r["collider"] is CharacterBody3D or r["collider"] is RigidBody3D):
			return (r["position"] as Vector3).y
		pular.append(r["rid"])
	return NAN
