class_name FreguesesDaRua
extends Node
## A ponte entre a rua e a loja. Quem decide quantos fregueses vêm, quando e o que pedem continua sendo a Loja; aqui só se
## escolhe DE ONDE eles vêm: alguém que já estava passando na calçada (o pedestre vira o freguês, com a mesma cara e o
## mesmo cachorro), um carro que achou vaga no pátio, ou alguém que vem lá do fim da calçada. Na saída é o contrário: o
## freguês volta a ser gente da rua e segue a vida dele. Ninguém mais aparece nem some na frente da porta.

const PERTO := 60.0  # com o jogador longe da loja ninguém vê a chegada: vale o jeito antigo
const LONGE := 25.0  # metros de calçada, pra quem vem do fim da rua
const LONGE_TUTORIAL := 11.0
const COM_CACHORRO := 0.09

var vida: VidaCidade
var passeio := -1  # o da frente da loja
var s_porta := 0.0
var _vindo := {}  # Cliente -> Pessoa escolhida
var _lado_da_turma := {}  # Turma -> s de onde ela vem
var _rng := RandomNumberGenerator.new()
var chegaram := {"calcada": 0, "fim_da_rua": 0, "carro": 0, "voltaram": 0}  # (teste)


func _ready() -> void:
	VidaCidade.sortear(_rng, 3)


func limpar() -> void:
	passeio = -1
	_vindo.clear()
	_lado_da_turma.clear()


func _pronta() -> bool:
	if not vida.ativa() or not vida.montada() or vida.loja.sem_rua:
		return false
	if passeio < 0:
		_achar_calcada()
	return passeio >= 0 and vida.jogador_no_mapa.distance_to(vida.no_mapa(vida.loja.nascer)) < PERTO


func _achar_calcada() -> void:
	var q := vida.no_mapa(vida.loja.nascer)
	var melhor := INF
	for i in Vias.passeios_perto(q, 8.0):
		if Vias.p_tipo[i] != (Vias.AREIA if vida.loja is LojaQuiosque else Vias.CALCADA):
			continue
		var r := Vias.perto(Vias.p_pts[i], Vias.p_ac[i], q)
		if r.y < melhor and r.y < 6.0:
			melhor = r.y
			passeio = i
			s_porta = r.x


func _na_calcada(s: float, lado := 0.0) -> Vector3:
	var d := Vias.rumo(Vias.p_pts[passeio], Vias.p_ac[passeio], s)
	var p := vida.no_mundo(Vias.ponto(Vias.p_pts[passeio], Vias.p_ac[passeio], s) + Vector2(-d.y, d.x) * lado, 0.2)
	return Vector3(p.x, 0.0, p.z)


## Que cara tem o freguês que vai entrar? A de quem está passando na calçada ("" = a loja sorteia).
func modelo_de(c: Cliente) -> String:
	if not _pronta() or c.tipo != "normal" or not c.fixo.is_empty() or c.turma != null or c.critico or vida.patio_traz(c):
		return ""
	var melhor: Pessoa = null
	var menor := 34.0
	var la_dentro := vida.loja.clientes.map(func(x) -> String: return x.modelo_id() if is_instance_valid(x) and x is Cliente and x != c else "")
	for p in vida.povo.gente:
		if p.modelo in la_dentro:
			continue  # dois iguais na mesma loja parecem clones
		if p.estado != Pessoa.ANDA or p.pas != passeio or p.lider != null or not p.grupo.is_empty() or p.crianca:
			continue
		if c.loja is LojaQuiosque and not p.banhista:
			continue  # no quiosque só senta quem já está de roupa de praia
		var d := absf(p.s - s_porta)
		if d < menor:
			menor = d
			melhor = p
	if melhor == null:
		return ""
	_vindo[c] = melhor
	return melhor.modelo


## Põe o freguês onde ele está de verdade e diz por onde vem. Falso = aparece na porta, como sempre foi.
func trazer(c: Cliente) -> bool:
	if not _pronta():
		_vindo.erase(c)
		return false
	if vida.patio_leva(c):
		chegaram["carro"] += 1
		return true
	var p: Pessoa = _vindo.get(c, null)
	_vindo.erase(c)
	if p != null and p in vida.povo.gente:
		chegaram["calcada"] += 1
		c.global_position = vida.no_mundo(p.pos, 0.2)
		c.global_position.y = 0.0
		c.rotation.y = vida.global_basis.get_euler().y + p.giro
		if p.pet != null:
			_dar_cachorro(c, p.pet)
			p.pet = null
		_caminhar(c, p.s, p.lado)
		vida.povo.tirar(p)
		return true
	chegaram["fim_da_rua"] += 1
	var s := _fim_da_rua()
	var k := 0
	if c.turma != null:
		s = float(_lado_da_turma.get(c.turma, s))
		_lado_da_turma[c.turma] = s
		k = maxi(0, c.turma.membros.find(c))
	var lado := [0.3, -0.45][k % 2] as float
	var recuo := 0.85 * (k / 2) * signf(s - s_porta)
	s = clampf(s + recuo, 0.2, Vias.p_ac[passeio][-1] - 0.2)
	c.global_position = _na_calcada(s, lado)
	var d := _na_calcada(s_porta) - c.global_position
	c.rotation.y = atan2(-d.x, -d.z)
	if c.turma == null and not c.critico and _rng.randf() < COM_CACHORRO:
		var b := vida.bichos.novo("cachorro")
		b.pos = vida.no_mapa(c.global_position)
		b.y = 0.2
		_dar_cachorro(c, b)
	_caminhar(c, s, lado)
	return true


## A ponta da calçada que ninguém está olhando (ou a mais longe da câmera).
func _fim_da_rua() -> float:
	var total := Vias.p_ac[passeio][-1]
	var d := LONGE if Jogo.tutorial_feito else LONGE_TUTORIAL
	var a := clampf(s_porta - d, 0.5, total - 0.5)
	var b := clampf(s_porta + d, 0.5, total - 0.5)
	var va := vida.na_vista(vida.no_mapa(_na_calcada(a)))
	var vb := vida.na_vista(vida.no_mapa(_na_calcada(b)))
	if va != vb:
		return b if va else a
	if not va:
		return a if _rng.randf() < 0.5 else b
	return a if vida.no_mapa(_na_calcada(a)).distance_to(vida.olho) > vida.no_mapa(_na_calcada(b)).distance_to(vida.olho) else b


func s_de(p: Vector3) -> float:
	return Vias.perto(Vias.p_pts[passeio], Vias.p_ac[passeio], vida.no_mapa(p)).x


func _caminhar(c: Cliente, s: float, lado: float) -> void:
	c.aproximacao.assign(rota_da_calcada(s, lado))
	c.seguir_aproximacao()


## O pedaço de calçada até onde a loja já sabe fazer caminho.
func rota_da_calcada(s: float, lado: float) -> Array[Vector3]:
	var r: Array[Vector3] = []
	var falta := s_porta - s
	var fim := s_porta - signf(falta) * minf(absf(falta), 7.0)
	var n := ceili(absf(fim - s) / 5.0)
	for k in range(1, n + 1):
		r.append(_na_calcada(lerpf(s, fim, float(k) / n), lado))
	if n == 0:
		r.append(_na_calcada(s, lado))
	return r


# --- Na volta ---------------------------------------------------------------------------------------------------

## O freguês chegou de volta na calçada. Verdadeiro = a rua cuida dele daqui em diante.
func saiu(c: Cliente) -> bool:
	if not _pronta():
		_largar_pet(c)
		return false
	chegaram["voltaram"] += 1
	if vida.patio_espera(c):
		return true
	var q := vida.no_mapa(c.global_position)
	if MalhasVida.gente.has(c.modelo_id()):
		var p := vida.povo.nova(c.modelo_id())
		p.pos = q
		p.y = 0.2
		p.giro = c.rotation.y - vida.global_basis.get_euler().y
		p.pas = passeio
		p.s = Vias.perto(Vias.p_pts[passeio], Vias.p_ac[passeio], q).x
		p.dir = 1 if _rng.randf() < 0.5 else -1
		p.dist = q.distance_to(vida.olho)
		p.falou = 6.0
		p.rota = PackedVector2Array([vida.povo._pe_da_calcada(p)])
		p.ri = 0
		p.depois = "volta"
		p.estado = Pessoa.ROTA
		var b := pet_de(c)
		if b != null:
			b.cliente = null
			b.dono = p
			b.rota = PackedVector2Array()
			p.pet = b
		return false  # o corpo da loja some no mesmo quadro em que o da rua aparece
	# quem não tem versão de rua (os conhecidos do bairro) vai embora com as próprias pernas até a esquina
	var s := _fim_da_rua()
	c.estado = "embora"
	c.aproximacao.clear()
	var de := Vias.perto(Vias.p_pts[passeio], Vias.p_ac[passeio], q).x
	var pts: Array[Vector3] = []
	for k in range(1, 6):
		pts.append(_na_calcada(lerpf(de, s, k / 5.0), 0.3))
	c.ir_embora(pts)
	return true


# --- O cachorro do freguês -----------------------------------------------------------------------------------------

func _dar_cachorro(c: Cliente, b: Bicho) -> void:
	b.dono = null
	b.cliente = c
	b.estado = Bicho.SEGUE
	b.rota = PackedVector2Array()
	b.ri = 0
	b.t = 0.0
	b.casa = Vector2.INF


func pet_de(c: Cliente) -> Bicho:
	for b in vida.bichos.bichos:
		if b.cliente == c:
			return b
	return null


func _largar_pet(c: Cliente) -> void:
	var b := pet_de(c)
	if b != null:
		vida.bichos.tirar(b)


## Anda atrás do dono pelas pegadas dele (assim nunca atravessa móvel). Se a loja tem cantinho pet, entra junto e vai beber
## água; se não tem, senta do lado da porta e espera. Devolve quanto andou.
func acompanhar(b: Bicho, dt: float) -> float:
	if not is_instance_valid(b.cliente) or (b.cliente as Cliente).is_queued_for_deletion():
		b.cliente = null
		b.sumir = true
		b.estado = Bicho.PASSEIA
		vida.bichos._achar_calcada(b)
		return 0.0
	var c := b.cliente as Cliente
	var loja := vida.loja
	var q := vida.no_mapa(c.global_position)
	var dentro := c.global_position.z < loja.retangulo_lote().end.y - 0.1
	b.t -= dt
	var pode := PetsNaLoja.aceita(loja) and c.global_position.y < 0.6
	if dentro and not pode:
		if b.casa == Vector2.INF:
			b.casa = _lugar_na_porta(b)
			b.rota = PackedVector2Array()
		return _ir_e_sentar(b, b.casa, dt)
	if not dentro and b.casa != Vector2.INF:
		b.casa = Vector2.INF
	# a água
	if b.corre:  # (aqui: está indo beber ou bebendo)
		return _beber(b, c, dt)
	if dentro and c.velocidade_atual.length() < 0.1 and not b.amigo and b.t < -2.0 and b.pos.distance_to(q) < 1.6:
		var pote := PetsNaLoja.pote(loja)
		if pote != null:
			var pts := loja.caminho(vida.no_mundo(b.pos, 0.2) * Vector3(1, 0, 1), loja.ponto_livre_perto(pote.global_position + pote.global_basis.z * 0.55))
			b.rota = PackedVector2Array()
			for p in pts:
				b.rota.append(vida.no_mapa(p))
			b.ri = 0
			b.corre = true
			return 0.0
	if b.rota.is_empty() or b.rota[-1].distance_to(q) > 0.25:
		b.rota.append(q)
		if b.rota.size() > 160:
			b.rota = b.rota.slice(80)
			b.ri = maxi(0, b.ri - 80)
	var d := b.pos.distance_to(q)
	if d < 0.85:
		if c.velocidade_atual.length() < 0.15:
			b.pose_alvo = Bicho.SENTADO if b.t < -40.0 or int(-b.t / 14.0) % 2 == 0 else Bicho.DEITADO
		return 0.0
	b.pose_alvo = Bicho.EM_PE
	b.ri = mini(b.ri, b.rota.size() - 1)
	while b.ri < b.rota.size() - 1 and b.pos.distance_to(b.rota[b.ri]) < 0.2:
		b.ri += 1
	return b.ir(b.rota[b.ri], clampf((d - 0.6) * 3.0, 0.4, 3.4), dt)


func _ir_e_sentar(b: Bicho, onde: Vector2, dt: float) -> float:
	if b.pos.distance_to(onde) > 0.1:
		b.pose_alvo = Bicho.EM_PE
		return b.ir(onde, 1.5, dt)
	b.pose_alvo = Bicho.SENTADO if int(vida.loja.relogio / 17.0 + float(b.cor)) % 3 != 0 else Bicho.DEITADO
	var rua := vida.no_mapa(vida.loja.nascer + Vector3(0, 0, 3)) - b.pos
	b.giro = lerp_angle(b.giro, atan2(-rua.x, -rua.y), minf(1.0, dt * 4.0))
	return 0.0


func _beber(b: Bicho, c: Cliente, dt: float) -> float:
	if b.ri < b.rota.size():
		b.pose_alvo = Bicho.EM_PE
		if b.pos.distance_to(b.rota[b.ri]) < 0.12:
			b.ri += 1
			if b.ri >= b.rota.size():
				b.t = 3.5
			return 0.0
		return b.ir(b.rota[b.ri], 1.3, dt)
	var pote := PetsNaLoja.pote(vida.loja)
	if b.t > 0.0 and pote != null:
		var d := vida.no_mapa(pote.global_position) - b.pos
		b.giro = lerp_angle(b.giro, atan2(-d.x, -d.y), minf(1.0, dt * 6.0))
		b.pose_alvo = Bicho.CHEIRA
		return 0.0
	b.corre = false
	b.amigo = true  # já bebeu nesta visita
	PetsNaLoja.bebeu(vida.loja, c)
	# volta pro dono pelo caminho da loja
	b.rota = PackedVector2Array()
	for p in vida.loja.caminho(vida.no_mundo(b.pos, 0.2) * Vector3(1, 0, 1), c.global_position * Vector3(1, 0, 1)):
		b.rota.append(vida.no_mapa(p))
	b.ri = 0
	return 0.0


## Do lado da porta, sem ficar em cima de cavalete, moto, mesa nem de outro cachorro.
func _lugar_na_porta(b: Bicho) -> Vector2:
	var porta := vida.loja.porta_entrada
	var melhor := vida.no_mapa(porta + Vector3(1.2, 0, 0.9))
	for dx: float in [1.2, -1.2, 1.9, -1.9, 2.6, -2.6, 3.3]:
		var q := vida.no_mapa(porta + Vector3(dx, 0, 0.9))
		var livre := true
		for o in vida.obstaculos_a_pe:
			livre = livre and Vector2(o.x, o.y).distance_to(q) > o.z + 0.3
		for o in vida.bichos.bichos:
			livre = livre and (o == b or o.cliente == null or (o.casa if o.casa != Vector2.INF else o.pos).distance_to(q) > 0.6)
		if livre:
			return q
	return melhor
