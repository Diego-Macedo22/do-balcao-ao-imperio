extends Node
## As contas das animações: molas das portas, passada dos bichos e peso da moto. Sem loja, em segundos.
## godot --headless --fixed-fps 60 res://tests/teste_animacao.tscn

const DT := 1.0 / 60.0
var _ok := 0
var _total := 0


func _ready() -> void:
	_portas()
	_bichos()
	_suspensao()
	print("%d/%d testes" % [_ok, _total])
	get_tree().quit(0 if _ok == _total else 1)


func checar(certo: bool, o_que: String) -> void:
	_total += 1
	_ok += int(certo)
	print(("  ok  " if certo else "  FALHOU  ") + o_que)


func _portas() -> void:
	for passo: float in [1.0 / 60.0, 1.0 / 15.0]:  # e com o jogo engasgando
		for id in ["parede_porta", "porta_saloon", "porta_madeira", "porta_dupla", "porta_correr", "porta_automatica"]:
			var p := PortaParede.new()
			p._cfg = PortaParede.dados_porta(id)
			var menor := 0.0
			var maior := 0.0
			p._alvo = 1.0
			for i in int(1.2 / passo):
				p._balancar(passo)
				maior = maxf(maior, p._abertura)
			var abriu := p._abertura
			p._alvo = 0.0
			for i in int(6.0 / passo):
				p._balancar(passo)
				menor = minf(menor, p._abertura)
			var balanca := str(p._cfg["tipo"]) == "balanca"
			checar(abriu > 0.95 and maior < 1.2, "%s a %d fps: abre (%.2f) sem exagero (%.2f)" % [id, roundi(1.0 / passo), abriu, maior])
			checar(p._abertura == 0.0 and p._vel == 0.0 and p._atras == 0.0, "%s: para fechada e dorme" % id)
			checar(menor < -0.1 and menor > -0.6 if balanca else menor == 0.0, "%s: %s (%.2f)" % [id, "passa do ponto e volta" if balanca else "não atravessa o batente", menor])
			p.free()


func _bichos() -> void:
	var b := Bicho.new()
	var antes := 0.0
	var salto := 0.0  # por quadro: no fim do galope cabem um degrau dele (0,083) e um do passo (0,1)
	for i in 300:
		var anda := b.ir(Vector2(0, -100), 4.6, DT) if i < 150 else 0.0
		b.animar(DT, anda)
		salto = maxf(salto, absf(b.dados().g - antes))
		antes = b.dados().g
		if i == 3:
			checar(b.vel < 1.0, "arranca aos poucos (%.1f m/s)" % b.vel)
		elif i == 149:
			checar(b.galope == 1.0 and b.vel > 4.5, "correndo, galopa")
	checar(salto < 0.19, "de parado a galope e de volta sem pulo na perna (%.2f)" % salto)
	checar(b.forca == 0.0 and b.galope == 0.0, "parou de vez")
	for i in 120:
		b.animar(DT, b.ir(Vector2(0, -100), 1.1, DT))
	checar(b.galope == 0.0 and b.forca == 1.0, "passeando, vai no passo")
	for especie in ["cachorro", "gato"]:
		var c := MalhasVida.malha(especie).get_aabb()
		checar(c.size.z > c.size.x and absf(c.position.y) < 0.01, "%s em pé nas quatro patas, no chão" % especie)


func _suspensao() -> void:
	var s := SuspensaoMoto.new()
	s.por_em(0.0)
	for caso in [[-11.0, -1, "freando, a frente mergulha"], [7.0, 1, "no gás, a traseira senta"], [0.0, 0, "solta, nivela"]]:
		s.transferir(caso[0])
		for i in 90:
			s._mola(0, DT)
			s._mola(1, DT)
		var g := rad_to_deg(s.mergulho())
		checar(absf(g) < 0.05 if caso[1] == 0 else g * caso[1] > 0.8 and absf(g) < 4.5, "%s (%.1f graus)" % [caso[2], g])
