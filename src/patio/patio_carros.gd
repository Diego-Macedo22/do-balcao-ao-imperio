class_name PatioCarros
extends Node3D
## O estacionamento da loja: desenha o que foi construído (GradePatio) e cuida de quem vem de carro. O freguês é o da loja
## mesmo (ela decide quantos vêm); aqui ele chega dirigindo: o carro sai do trânsito, entra, acha a vaga dele, estaciona, a
## pessoa desce e anda até a porta. Na volta é o contrário, até o carro sumir no trânsito.
## Dois carros nunca disputam o mesmo chão: quem vai se mexer reserva todos os quadrados do caminho de uma vez, e só anda se
## conseguir todos. Quem não consegue espera na vaga ou no acostamento, então ninguém trava ninguém.

const SOBE := 0.018
const ASFALTO := Color("#77737B")
const ASFALTO_VAGA := Color("#6A6670")
const GUIA := Color("#D8D2C6")
const TINTA := Color("#FFF1C9")
const LIVRE := Color("#57C46B")
const OCUPADA := Color("#E4573D")
const LIVRE_AZUL := Color("#3FA7E8")  # sem depender de verde e vermelho
const MODELOS := ["popular", "seda", "suv", "picape", "popular", "seda"]
const ACOSTAMENTO := 14.6
const PRIMEIRO_QUEM_ENTRA := 8.0  # s de vantagem de quem espera na rua
const FOLGA_NA_BOCA := 3.6  # m: quem sai segura a entrada até a traseira sair da frente dela (o trânsito pode parar ele ali)
const DESISTE := 45.0  # s esperando um carro aparecer no trânsito: aí a pessoa vem a pé mesmo

## Uma visita de carro, do trânsito até o trânsito.
class Visita:
	extends RefCounted
	var patio: PatioCarros
	var cliente: Cliente
	var carro: Carro
	var vaga := {}  # {q, d}
	var estado := "chamando"  # chamando, vindo, entrando, desce, dentro, voltando, quer_sair, re, saindo
	var t := 0.0
	var solta := {}  # quadrado -> metro do caminho em que a traseira já passou dele
	var s_espera := INF
	var s_beira := 0.0  # até aqui ainda está na pista de rolamento, fora do caminho do caminhão da entrega
	var sombra: Carro
	var modelo := ""
	var espera_rua := false  # na guia, olhando a rua antes de sair

	func assumir(c: Carro) -> void:
		patio.assumir(self, c)


var loja: Loja
var grade: GradePatio
var visitas: Array[Visita] = []
var chegaram := 0
var foram := 0
var certo := false  # Mod Menu: o próximo vem de carro com certeza
var a_pe := 0  # vieram a pé porque nenhum carro apareceu
var _reservado := {}  # quadrado -> Visita
var _malha: MeshInstance3D
var _luzes: MultiMeshInstance3D
var _objetos: Node3D
var _letreiros: Array[Label3D] = []
var _querem := {}  # Cliente -> true: a loja já escolheu a cara dele, vem de carro
var _rng := RandomNumberGenerator.new()
var _faixa_rua := -2  # o caminho em Vias da mão encostada na loja (-2 = ainda não procurei, -1 = não tem)
var _assinatura := ""


func _ready() -> void:
	name = "PatioCarros"
	VidaCidade.sortear(_rng, 6)
	atualizar()


## Depois de qualquer mudança na loja (ou no pátio).
func atualizar() -> void:
	var nova := GradePatio.da_loja(loja)
	var agora := "%s %s %s" % [nova.gravar(), loja.retangulo_lote(), Cidade.origem]
	if agora == _assinatura:
		return
	if nova.sobrou > 0.0:
		Jogo.receber(nova.sobrou, "moveis")
		Eventos.avisar(Dados.t("pt_ampliou", {"v": "%.0f" % nova.sobrou}), "info")
	grade = nova
	if not grade.vazia() or loja.layout.has(GradePatio.CHAVE):
		loja.layout[GradePatio.CHAVE] = grade.gravar()
	_assinatura = "%s %s %s" % [grade.gravar(), loja.retangulo_lote(), Cidade.origem]
	_faixa_rua = -2
	for v: Visita in visitas.duplicate():  # a vaga dele não existe mais
		if not _vaga_existe(v.vaga):
			_encerrar(v)
	desenhar(grade)
	var m: MotoJogador = loja.moto
	if is_instance_valid(m) and m.piloto == null and m.is_inside_tree() and grade.tem(grade.em(m.global_position)) != "":
		m.estacionar()


func _vaga_existe(v: Dictionary) -> bool:
	return grade.cel.get(v["q"], "") == "vaga%d" % int(v["d"])


func total() -> int:
	return grade.vagas().size() if grade != null else 0


func ocupadas() -> int:
	return visitas.size()


func livres() -> int:
	return maxi(0, total() - visitas.size())


func de_noite() -> bool:
	return loja.ceu != null and float(loja.ceu.estado.get("noite", 0.0)) > 0.4


## Lugar pra parar traz gente que não viria a pé: um pouco por vaga LIVRE agora (com o pátio cheio não ajuda nada).
func mult_intervalo() -> float:
	if total() == 0:
		return 1.0
	var ajuda := minf(0.03 * livres(), 0.22)
	if grade.quantos("placa_patio") > 0:
		ajuda *= 1.25
	if de_noite() and grade.quantos("poste_patio") == 0:
		ajuda *= 0.4
	return 1.0 - ajuda


## Que parte dos fregueses vem de carro agora.
func parte() -> float:
	if livres() == 0:
		return 0.0
	return minf(0.22 + 0.05 * livres() + (0.08 if grade.quantos("placa_patio") > 0 else 0.0), 0.62) * (0.5 if de_noite() and grade.quantos("poste_patio") == 0 else 1.0)


func limpar() -> void:
	for v: Visita in visitas.duplicate():
		_encerrar(v)
	_reservado.clear()
	_querem.clear()


func _encerrar(v: Visita) -> void:
	visitas.erase(v)
	_soltar_tudo(v)
	if is_instance_valid(v.cliente) and v.estado in ["chamando", "vindo", "entrando", "desce"]:
		_descer(v, true)
	var vida := loja.vida
	if v.carro != null and vida != null:
		vida.transito.tirar_sombra(v.sombra)
		if v.carro.dono == self:
			vida.transito.tirar(v.carro)
		else:
			v.carro.chamado_por = null


# --- A rua ----------------------------------------------------------------------------------------------------------

## O caminho (Vias) da mão que passa encostada na loja: nela os carros vão pra esquerda (-x).
func faixa_da_rua() -> int:
	if _faixa_rua == -2:
		if loja.vida == null or not Vias.conferir() or not loja.vida.montada():
			return -1
		_faixa_rua = -1
		var melhor := 9.0
		for i in Vias.faixas_perto(loja.vida.no_mapa(Vector3(0, 0, 16)), 14.0):
			var r := Vias.perto(Vias.pts[i], Vias.ac[i], loja.vida.no_mapa(Vector3(0, 0, 14)))
			var d := Vias.rumo(Vias.pts[i], Vias.ac[i], r.x)
			var w := loja.vida.global_basis * Vector3(d.x, 0, d.y)
			if w.x < -0.8 and r.y < melhor:
				melhor = r.y
				_faixa_rua = i
	return _faixa_rua


func s_na_rua(p: Vector3) -> float:
	return Vias.perto(Vias.pts[_faixa_rua], Vias.ac[_faixa_rua], loja.vida.no_mapa(p)).x


func p_da_rua(s: float) -> Vector3:
	return loja.vida.no_mundo(Vias.ponto(Vias.pts[_faixa_rua], Vias.ac[_faixa_rua], s), 0.0)


## O z da pista da rua na altura de `x`.
func z_da_rua(x: float) -> float:
	return p_da_rua(s_na_rua(Vector3(x, 0, 17))).z if faixa_da_rua() >= 0 else ACOSTAMENTO


# --- Quem vem de carro ---------------------------------------------------------------------------------------------

func _aberto() -> bool:
	return total() > 0 and livres() > 0 and faixa_da_rua() >= 0 and Jogo.fase == "aberta" and loja.professor() == null and not is_instance_valid(loja.tutorial) \
		and not is_instance_valid(loja.dia_zero)


## A loja vai criar um freguês: ele vem de carro? (chamado antes de escolher a cara dele)
func quer(c: Cliente) -> bool:
	if not _aberto() or c.turma != null or c.critico or not c.fixo.is_empty() or _chamando() or _engasgado() or (not certo and _rng.randf() > parte()):
		return false
	_querem[c] = true
	return true


## Tem gente esperando faz tempo pra sair: enquanto o corredor não esvazia, ninguém mais vem de carro.
func _engasgado() -> bool:
	return visitas.any(func(v: Visita) -> bool: return v.estado == "quer_sair" and v.t > 15.0)


func _chamando() -> bool:
	return visitas.any(func(v: Visita) -> bool: return v.estado in ["chamando", "vindo"])


## O freguês está no carro: reserva a vaga e chama o carro do trânsito. Falso = vem a pé.
func leva(c: Cliente) -> bool:
	if not _querem.erase(c) or not _aberto():
		return false
	var v := Visita.new()
	v.patio = self
	v.cliente = c
	v.vaga = _escolher_vaga()
	if v.vaga.is_empty():
		return false
	v.modelo = MODELOS[_rng.randi() % MODELOS.size()]
	visitas.append(v)
	c.visible = false
	c.process_mode = Node.PROCESS_MODE_DISABLED
	c.global_position = grade.centro(v.vaga["q"])
	c.aproximacao.assign([c.global_position])  # a paciência só corre depois da calçada
	_acender()
	return true


## A vaga livre mais perto da porta.
func _escolher_vaga() -> Dictionary:
	var melhor := {}
	var menor := INF
	for g: Dictionary in grade.vagas():
		if visitas.any(func(v: Visita) -> bool: return v.vaga.get("q") == g["q"]):
			continue
		var d := grade.centro(g["q"]).distance_to(loja.porta_entrada)
		if d < menor:
			menor = d
			melhor = g
	return melhor


func _boca(v: Visita) -> Vector2i:
	return v.vaga["q"] - GradePatio.DIR[int(v.vaga["d"])]


## Tem acostamento entre a guia e a pista? (na avenida da matriz tem; nas ruas estreitas, não)
func _tem_acostamento(x: float) -> bool:
	return z_da_rua(x) - GradePatio.GUIA_Z > 3.8


func passo(dt: float) -> void:
	for v: Visita in visitas.duplicate():
		v.t += dt
		_cuidar(v, dt)


func _mudar(v: Visita, e: String) -> void:
	v.estado = e
	v.t = 0.0


func _cuidar(v: Visita, dt: float) -> void:
	var tr := loja.vida.transito
	if v.carro != null and v.carro.dono == self and v.sombra != null:
		v.sombra = tr.por_sombra(v.sombra, _faixa_rua, v.carro)
	match v.estado:
		"chamando":
			if not is_instance_valid(v.cliente):
				_encerrar(v)
			elif v.carro != null and v.carro.chamado_por != v:  # perdeu-se no caminho: chama outro
				v.carro = null
			elif v.carro == null and faixa_da_rua() >= 0:
				var e := grade.centro(grade.entrada_de(_boca(v)))
				v.carro = tr.chamar(_faixa_rua, s_na_rua(Vector3(e.x + (11.5 if _tem_acostamento(e.x) else 7.0), 0, 17)), v, v.modelo)
			if v.t > (DESISTE if v.carro == null else DESISTE * 2.0):
				a_pe += 1
				_encerrar(v)
		"vindo":
			v.carro.parar_em = v.s_beira if v.carro.s <= v.s_beira + 0.2 and caminhao_perto(grade.centro(grade.entrada_de(_boca(v))).x) else v.s_espera
			if v.carro.s < v.s_beira:
				return
			if _e_a_vez(v) and _reservar(v, _quadros_da_entrada(v)):
				v.carro.parar_em = INF
				_mudar(v, "entrando")
		"entrando":
			_soltar_passados(v)
			_endireitar(v, dt)
			if v.sombra != null and v.carro.s > v.s_espera + 3.0:
				tr.tirar_sombra(v.sombra)
				v.sombra = null
			if v.carro.s >= v.carro.m - 0.05 and v.carro.v < 0.05:
				_soltar_tudo(v)
				_mudar(v, "desce")
		"desce":
			if v.t > 0.9:
				_descer(v)
		"dentro":
			if not is_instance_valid(v.cliente) and v.t > 1.0:
				_mudar(v, "quer_sair")
		"voltando":
			if not is_instance_valid(v.cliente):
				_mudar(v, "quer_sair")
		"quer_sair":
			if v.t > 1.0 and _e_a_vez(v) and _pode_dar_re(v) and _reservar(v, _quadros_da_saida(v)):
				_dar_re(v)
		"re":
			if v.carro.s >= v.carro.m - 0.05 and v.carro.v < 0.05 and v.t > 0.5:
				_ir_pra_rua(v)
		"saindo":
			_soltar_passados(v)
			if v.espera_rua:
				if v.carro.s > v.s_espera - 0.3 and _rua_livre(v):
					v.espera_rua = false
					v.carro.teto_v = 5.0
					v.sombra = tr.por_sombra(v.sombra, _faixa_rua, v.carro)
			elif v.sombra != null:  # já na rua: atrás de quem vai na frente
				v.carro.parar_em = v.carro.s + maxf(tr.folga_na_faixa(_faixa_rua, v.sombra) - 1.0, 0.0)
			if v.carro.s >= v.carro.m - 0.2:
				_devolver_ao_transito(v)


## Um de cada vez no corredor, por ordem de espera; quem vem da rua ganha uns segundos na frente, pra não segurar ninguém lá.
func _e_a_vez(quem: Visita) -> bool:
	var minha := _espera(quem)
	return not visitas.any(func(v: Visita) -> bool: return v != quem and v.estado in ["vindo", "quer_sair"] and _espera(v) > minha)


func _espera(v: Visita) -> float:
	return v.t + (PRIMEIRO_QUEM_ENTRA if v.estado == "vindo" else 0.0)


# --- Reservas -----------------------------------------------------------------------------------------------------------

func _reservar(v: Visita, qs: Array[Vector2i]) -> bool:
	for q in qs:
		if _reservado.get(q, v) != v:
			return false
	for q in qs:
		_reservado[q] = v
	return true


func _soltar_tudo(v: Visita) -> void:
	for q: Vector2i in _reservado.keys():
		if _reservado[q] == v:
			_reservado.erase(q)
	v.solta.clear()


func _soltar_passados(v: Visita) -> void:
	for q: Vector2i in v.solta.keys():
		var folga := FOLGA_NA_BOCA if q.y == 0 and v.estado == "saindo" else 0.4
		if v.carro.s - v.carro.comp - folga > float(v.solta[q]):
			if _reservado.get(q) == v:
				_reservado.erase(q)
			v.solta.erase(q)


## Em que metro do caminho a frente sai de cada quadrado reservado.
func _marcar_saidas(v: Visita, pts: PackedVector2Array) -> void:
	v.solta.clear()
	var s := 0.0
	for i in pts.size():
		if i > 0:
			s += pts[i].distance_to(pts[i - 1])
		var q := grade.em(Vector3(pts[i].x, 0, pts[i].y))
		if _reservado.get(q) == v:
			v.solta[q] = s


func _quadros_da_entrada(v: Visita) -> Array[Vector2i]:
	return grade.caminho(grade.entrada_de(_boca(v)), _boca(v))


func _quadros_da_saida(v: Visita) -> Array[Vector2i]:
	var a := _boca(v)
	var r := grade.caminho(a, grade.saida_de(a))
	var b := _pra_tras(v)
	if b != Vector2i.MIN and not b in r:
		r.append(b)
	return r


## O quadrado onde a traseira entra pra virar. Vector2i.MIN = a vaga dá direto pra rua, e a ré vai até lá.
func _pra_tras(v: Visita) -> Vector2i:
	var a := _boca(v)
	var r := grade.caminho(a, grade.saida_de(a))
	if r.size() >= 2:
		var b: Vector2i = a - (r[1] - r[0])
		if grade.cel.get(b, "") == "via":
			return b
	return Vector2i.MIN


# --- Entrar --------------------------------------------------------------------------------------------------------------

## O carro chamado chegou perto da entrada: daqui em diante quem dirige é o pátio.
func assumir(v: Visita, c: Carro) -> void:
	var tr := loja.vida.transito
	var p0 := loja.vida.no_mundo(c.frente, 0.0)
	var boca := grade.entrada_de(_boca(v))
	var x := grade.centro(boca).x
	var plano := [Vector2(p0.x, p0.z)]
	if _tem_acostamento(x):
		plano.append_array([Vector2(minf(x + 9.5, p0.x - 1.0), z_da_rua(x + 9.0)), Vector2(x + 6.3, ACOSTAMENTO), Vector2(x, ACOSTAMENTO)])
	else:
		plano.append(Vector2(x, z_da_rua(x)))
	for q in _quadros_da_entrada(v):
		var m := grade.centro(q)
		plano.append(Vector2(m.x, m.z))
	plano.append(_fundo_da_vaga(v, c))
	tr.largar(c)
	c.dono = self
	c.teto_v = 3.2
	_por_na_rota(c, plano)
	v.sombra = tr.por_sombra(null, _faixa_rua, c)
	v.s_espera = Vias.perto(c.pts, c.ac, loja.vida.no_mapa(Vector3(x + 4.0, 0, ACOSTAMENTO if _tem_acostamento(x) else z_da_rua(x)))).x
	c.parar_em = v.s_espera
	_mudar(v, "vindo")
	_mundo_dos_pontos(v, c)
	v.s_beira = 0.0
	var pts: PackedVector2Array = v.get_meta("pontos")
	for i in pts.size():
		if pts[i].y < Entregas.Z_RUA + 2.0:
			break
		v.s_beira = c.ac[i]


func _mundo_dos_pontos(v: Visita, c: Carro) -> void:
	var w := PackedVector2Array()
	for q in c.pts:
		var p := loja.vida.no_mundo(q, 0.0)
		w.append(Vector2(p.x, p.z))
	v.set_meta("pontos", w)


## Onde fica o eixo da frente com o carro no meio da vaga.
func _fundo_da_vaga(v: Visita, c: Carro) -> Vector2:
	var q: Vector2i = v.vaga["q"]
	var d: Vector2i = GradePatio.DIR[int(v.vaga["d"])]
	var m := (grade.centro(q) + grade.centro(q + d)) * 0.5
	return Vector2(m.x, m.z) + Vector2(d.x, -d.y) * (c.entre_eixos() * 0.5 + 0.12)


func _por_na_rota(c: Carro, plano: Array) -> void:
	var w := PistaDrive.arredondar(plano, 2.2)
	var pts := PackedVector2Array()
	for p in w:
		pts.append(loja.vida.no_mapa(Vector3(p.x, 0, p.y)))
	c.na_linha(pts, Vias._acumular(pts), 0.0)
	c.parado_t = 0.0
	c.travado_t = 0.0


## No fim da manobra a traseira vem pro meio da vaga: carro torto invade a vaga do lado.
func _endireitar(v: Visita, dt: float) -> void:
	var c := v.carro
	if c.m - c.s > 2.6:
		return
	var d: Vector2i = GradePatio.DIR[int(v.vaga["d"])]
	var w := loja.vida.global_basis.inverse() * Vector3(d.x, 0, -d.y)
	var eixos := c.entre_eixos()
	var h := (c.frente - c.tras).normalized().slerp(Vector2(w.x, w.z), 1.0 - exp(-c.v * dt * 1.5))
	c.tras = c.frente - h * eixos


# --- Descer e voltar -----------------------------------------------------------------------------------------------------

## A porta do motorista, do lado de fora.
func _porta_do_carro(c: Carro) -> Vector3:
	var h := (c.frente - c.tras).normalized()
	var p := loja.vida.no_mundo(c.meio() + Vector2(h.y, -h.x) * (c.larg * 0.5 + 0.38), 0.2)
	return Vector3(p.x, 0, p.z)


## Da vaga até a calçada, a pé, pela beirada do corredor.
func _a_pe_ate_a_calcada(v: Visita) -> Array[Vector3]:
	var r: Array[Vector3] = []
	var a := _boca(v)
	var d: Vector2i = GradePatio.DIR[int(v.vaga["d"])]
	r.append(grade.centro(a) + Vector3(d.x, 0, -d.y) * 0.85)
	var cam := grade.caminho(a, grade.saida_de(a))
	var outra := grade.caminho(a, grade.entrada_de(a))
	if outra.size() < cam.size():
		cam = outra
	for i in range(1, cam.size()):
		var f := cam[i] - cam[i - 1]
		r.append(grade.centro(cam[i]) + Vector3(-f.y, 0, -f.x) * -0.8)
	return r


func _descer(v: Visita, sem_carro := false) -> void:
	var c := v.cliente
	if not is_instance_valid(c):
		_mudar(v, "dentro")
		return
	c.process_mode = Node.PROCESS_MODE_INHERIT
	c.visible = true
	var fr := loja.vida.fregueses
	c.aproximacao.clear()
	if sem_carro:  # não deu pra vir de carro: aparece no fim da calçada, como todo mundo
		fr.trazer(c)
		return
	chegaram += 1
	c.global_position = _porta_do_carro(v.carro)
	c.rotation.y = loja.vida.global_basis.get_euler().y + v.carro.giro
	var pts := _a_pe_ate_a_calcada(v)
	var s := fr.s_de(pts[-1])
	c.aproximacao.assign(pts + fr.rota_da_calcada(s, 0.0))
	c.seguir_aproximacao()
	Visuais.tocar_em("porta_carro", c.global_position, -12.0)
	_mudar(v, "dentro")


## Ele saiu da loja: o carro está aqui? Então volta a pé até ele.
func volta(c: Cliente) -> bool:
	for v in visitas:
		if v.cliente == c and v.estado == "dentro":
			var pts: Array[Vector3] = []
			var ida := _a_pe_ate_a_calcada(v)
			pts.append(Vector3(ida[-1].x, 0, c.global_position.z))
			for i in range(ida.size() - 1, -1, -1):
				pts.append(ida[i])
			pts.append(_porta_do_carro(v.carro))
			c.ir_embora(pts)
			_mudar(v, "voltando")
			return true
	return false


# --- Sair ----------------------------------------------------------------------------------------------------------------

func _pode_dar_re(v: Visita) -> bool:
	if _pra_tras(v) != Vector2i.MIN:
		return true
	var x := grade.centro(_boca(v)).x
	return _livre_na_rua(x + 5.5, v.carro.comp + 6.0, v) and not visitas.any(func(o: Visita) -> bool: return o.estado == "vindo")


func _dar_re(v: Visita) -> void:
	var c := v.carro
	var t := loja.vida.no_mundo(c.tras, 0.0)
	var a := grade.centro(_boca(v))
	var b := _pra_tras(v)
	var plano := [Vector2(t.x, t.z)]
	if b != Vector2i.MIN:
		var m := grade.centro(b)
		plano.append_array([Vector2(a.x, a.z), Vector2(m.x, m.z) + (Vector2(m.x, m.z) - Vector2(a.x, a.z)).normalized() * -0.2])
	else:
		var z := ACOSTAMENTO if _tem_acostamento(a.x) else z_da_rua(a.x)
		plano.append_array([Vector2(a.x, z), Vector2(a.x + 4.6, z)])
		v.sombra = loja.vida.transito.por_sombra(null, _faixa_rua, c)
	c.re = true
	c.teto_v = 1.5
	c.parar_em = INF
	_por_na_rota(c, plano)
	_mudar(v, "re")


func _ir_pra_rua(v: Visita) -> void:
	var c := v.carro
	c.re = false
	c.teto_v = 2.8
	var f := loja.vida.no_mundo(c.frente, 0.0)
	var plano := [Vector2(f.x, f.z)]
	var direto := _pra_tras(v) == Vector2i.MIN
	var x := f.x
	if not direto:
		var cam := grade.caminho(_boca(v), grade.saida_de(_boca(v)))
		for i in cam.size():
			var m := grade.centro(cam[i])
			if i == 0 and Vector2(m.x, m.z).distance_to(plano[0]) < 1.4:
				continue
			plano.append(Vector2(m.x, m.z))
		x = grade.centro(cam[-1]).x
		plano.append(Vector2(x, z_da_rua(x - 1.0)))
	plano.append(Vector2(x - (4.0 if direto else 5.0), z_da_rua(x - 4.5)))
	plano.append(Vector2(x - 9.0, z_da_rua(x - 9.0)))
	_por_na_rota(c, plano)
	v.s_espera = 0.0 if direto else Vias.perto(c.pts, c.ac, loja.vida.no_mapa(Vector3(x, 0, GradePatio.GUIA_Z - 0.55))).x
	c.parar_em = v.s_espera
	v.espera_rua = true
	_mundo_dos_pontos(v, c)
	_marcar_saidas(v, v.get_meta("pontos"))
	_mudar(v, "saindo")


func _livre_na_rua(x: float, comp: float, v: Visita = null) -> bool:
	return loja.vida.transito.cabe_na_faixa(_faixa_rua, s_na_rua(Vector3(x, 0, 17)), comp, parados_na_entrada() + ([v.sombra] if v != null else []))


## Quem está parado esperando pra entrar deixa os de dentro saírem antes (senão um espera o outro pra sempre).
func parados_na_entrada() -> Array:
	return visitas.filter(func(v: Visita) -> bool: return v.estado == "vindo" and v.carro.v < 0.1 and v.sombra != null and v.carro.s > v.s_espera - 0.6).map(func(v: Visita) -> Carro: return v.sombra)


func _rua_livre(v: Visita) -> bool:
	var x := loja.vida.no_mundo(v.carro.frente, 0.0).x
	if caminhao_perto(x):
		return false
	return _livre_na_rua(x - 4.0, v.carro.comp + 3.0, v)


## O caminhão da entrega está passando (ou quase) na altura de `x`? Parado esperando a vez dele, só conta se estiver bem ali:
## de longe os carros vão na frente, mas ninguém vira por dentro da lataria.
func caminhao_perto(x: float) -> bool:
	return loja.entregas.caminhoes.any(func(k: Dictionary) -> bool:
		if not is_instance_valid(k["no"]):
			return false
		var dx := (k["no"] as Node3D).position.x - x
		return dx > -3.5 and dx < 7.0 if k.get("parado", false) else dx > -7.0 and dx < 24.0)


## Tem carro manobrando no acostamento logo à frente de quem vem em `x`? (o caminhão da entrega espera)
func fecha_a_rua(x: float) -> bool:
	for v in visitas:
		if v.carro == null or v.carro.dono != self:
			continue
		for q: Vector2 in [v.carro.frente, v.carro.tras]:
			var p := loja.vida.no_mundo(q, 0.0)
			if p.z > 12.6 and p.z < 16.6 and p.x < x + 1.0 and p.x > x - 7.0:
				return true
	return false


## Um carro da rua logo na frente de quem vem em `x` pela mesma pista.
func carro_logo_a_frente(x: float) -> bool:
	for c in loja.vida.transito.carros:
		if c.dono == null and c.cam == _faixa_rua:
			var p := loja.vida.no_mundo(c.tras, 0.0)
			if p.x < x + 0.6 and p.x > x - 3.4:
				return true
	return false


# --- As motos paradas na calçada saem da frente ---------------------------------------------------------------------

## De que x a que x a calçada está livre de carro entrando e saindo, em volta da porta.
func calcada_livre() -> Vector2:
	var r := Vector2(-99.0, 99.0)
	if grade == null:
		return r
	var usados: Array[Vector2i] = []
	usados.append_array(PistaDrive.faixa_de(loja) if loja.drive != null and loja.drive.tem() else grade.faixa)
	for q: Vector2i in grade.cel:
		usados.append(q)
	for q in usados:
		if q.y == 0:
			var m := grade.ret(q)
			if m.get_center().x > 0.0:
				r.y = minf(r.y, m.position.x)
			else:
				r.x = maxf(r.x, m.end.x)
	return r


func vaga_da_moto(padrao: Vector3) -> Vector3:
	return Vector3(maxf(padrao.x, calcada_livre().x + 1.0), padrao.y, padrao.z)


func _devolver_ao_transito(v: Visita) -> void:
	var tr := loja.vida.transito
	var c := v.carro
	tr.tirar_sombra(v.sombra)
	c.dono = null
	c.chamado_por = null
	c.destino = -1
	c.parar_em = INF
	tr.entrar_na_faixa(c, _faixa_rua, Vias.perto(Vias.pts[_faixa_rua], Vias.ac[_faixa_rua], c.frente).x)
	foram += 1
	visitas.erase(v)
	_soltar_tudo(v)
	_acender()


# --- O desenho --------------------------------------------------------------------------------------------------------------

## Monta a malha do pátio (também na prévia da Obra: ela manda uma grade que ainda não vale). Uma malha só, uma cor por ponto.
func desenhar(g: GradePatio, com_faixa := false) -> void:
	if _malha == null:
		_malha = MeshInstance3D.new()
		_malha.name = "Asfalto"
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.vertex_color_is_srgb = true
		mat.roughness = 0.95
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_malha.material_override = mat
		_malha.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_malha)
		_objetos = Node3D.new()
		_objetos.name = "Objetos"
		add_child(_objetos)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rua := loja.altura_rua()
	var algo := false
	for q: Vector2i in g.cel:
		algo = true
		var r := g.ret(q)
		_chao(st, r, SOBE, ASFALTO if g.cel[q] == "via" else ASFALTO_VAGA)
		_guias(st, g, q, r)
		if g.cel[q] == "via":
			_via(st, g, q, r, rua)
		elif g.cel[q] != "fundo":
			_vaga(st, g, q, int(str(g.cel[q]).trim_prefix("vaga")))
	if com_faixa:
		for i in g.faixa.size():
			algo = true
			var r := g.ret(g.faixa[i])
			_chao(st, r, SOBE, Color("#8A6A62"))
			if g.faixa[i].y == 0:
				_rampa(st, r, rua, Color("#8A6A62"))
			var pra := g.faixa[i + 1] - g.faixa[i] if i + 1 < g.faixa.size() else (g.faixa[i] - g.faixa[i - 1] if i > 0 else Vector2i(0, 1))
			seta(st, g.centro(g.faixa[i]) + Vector3(0, SOBE + 0.01, 0), Vector3(pra.x, 0, -pra.y))
	_malha.mesh = st.commit() if algo else null
	_por_objetos(g)
	_montar_luzes(g)


static func _chao(st: SurfaceTool, r: Rect2, y: float, cor: Color) -> void:
	_quad(st, [Vector3(r.position.x, y, r.position.y), Vector3(r.end.x, y, r.position.y), Vector3(r.end.x, y, r.end.y), Vector3(r.position.x, y, r.end.y)], cor)


static func _quad(st: SurfaceTool, p: Array, cor: Color) -> void:
	for i in [0, 1, 2, 0, 2, 3]:
		st.set_color(cor)
		st.set_normal(Vector3.UP)
		st.add_vertex(p[i])


## A guia rebaixada: o asfalto desce da calçada até a rua.
func _rampa(st: SurfaceTool, r: Rect2, rua: float, cor: Color) -> void:
	_quad(st, [Vector3(r.position.x, SOBE, GradePatio.GUIA_Z), Vector3(r.end.x, SOBE, GradePatio.GUIA_Z),
		Vector3(r.end.x + 0.25, rua + 0.02, GradePatio.GUIA_Z + 0.75), Vector3(r.position.x - 0.25, rua + 0.02, GradePatio.GUIA_Z + 0.75)], cor)


func _guias(st: SurfaceTool, g: GradePatio, q: Vector2i, r: Rect2) -> void:
	for d in GradePatio.DIR:
		var t := g.tem(q + d)
		if t != "" and t != "faixa" or (d.y == -1 and q.y == 0):
			continue
		var b := 0.1
		var lado := Rect2(r.end.x - b, r.position.y, b, r.size.y) if d.x == 1 else (Rect2(r.position.x, r.position.y, b, r.size.y) if d.x == -1 \
			else (Rect2(r.position.x, r.position.y, r.size.x, b) if d.y == 1 else Rect2(r.position.x, r.end.y - b, r.size.x, b)))
		_chao(st, lado, SOBE + 0.03, GUIA)


func _via(st: SurfaceTool, g: GradePatio, q: Vector2i, r: Rect2, rua: float) -> void:
	if q.y != 0:
		return
	_rampa(st, r, rua, ASFALTO)
	var entra := g.entrada_de(q) == q
	var sai := g.saida_de(q) == q
	var m := g.centro(q) + Vector3(0, SOBE + 0.01, 0)
	if entra:
		seta(st, m + Vector3(0.55 if sai else 0.0, 0, 0), Vector3(0, 0, -1))
	if sai:
		seta(st, m + Vector3(-0.55 if entra else 0.0, 0, 0), Vector3(0, 0, 1))


static func seta(st: SurfaceTool, c: Vector3, f: Vector3) -> void:
	var l := Vector3.UP.cross(f)
	_quad(st, [c - f * 0.55 - l * 0.08, c + f * 0.1 - l * 0.08, c + f * 0.1 + l * 0.08, c - f * 0.55 + l * 0.08], TINTA)
	_quad(st, [c + f * 0.62, c + f * 0.1 - l * 0.26, c + f * 0.1 + l * 0.26, c + f * 0.62], TINTA)


func _vaga(st: SurfaceTool, g: GradePatio, q: Vector2i, d: int) -> void:
	var v := GradePatio.DIR[d]
	var r := g.ret(q).merge(g.ret(q + v))
	var y := SOBE + 0.008
	var w := 0.09
	if v.x != 0:
		for z: float in [r.position.y, r.end.y - w]:
			_chao(st, Rect2(r.position.x, z, r.size.x, w), y, TINTA)
	else:
		for x: float in [r.position.x, r.end.x - w]:
			_chao(st, Rect2(x, r.position.y, w, r.size.y), y, TINTA)


# --- Livre ou ocupada: a barrinha no fim da vaga acende verde ou vermelha -----------------------------------------------------

func _montar_luzes(g: GradePatio) -> void:
	if _luzes == null:
		_luzes = MultiMeshInstance3D.new()
		_luzes.name = "Luzes"
		var barra := BoxMesh.new()
		barra.size = Vector3(1.35, 0.13, 0.16)
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		barra.material = mat
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = barra
		_luzes.multimesh = mm
		_luzes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_luzes)
	var vs := g.vagas()
	_luzes.multimesh.instance_count = vs.size()
	_luzes.visible = not vs.is_empty()
	for i in vs.size():
		var v: Vector2i = GradePatio.DIR[int(vs[i]["d"])]
		var r := g.ret(vs[i]["q"]).merge(g.ret(vs[i]["q"] + v))
		var m := Vector3(r.get_center().x, SOBE + 0.07, r.get_center().y) + Vector3(v.x * (r.size.x * 0.5 - 0.22), 0, -v.y * (r.size.y * 0.5 - 0.22))
		_luzes.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, PI / 2.0 if v.x != 0 else 0.0), m))
	_acender(g)


func _acender(g: GradePatio = null) -> void:
	g = grade if g == null else g
	if _luzes == null or g == null:
		return
	var vs := g.vagas()
	for i in mini(vs.size(), _luzes.multimesh.instance_count):
		var tem: bool = visitas.any(func(v: Visita) -> bool: return v.vaga.get("q") == vs[i]["q"])
		_luzes.multimesh.set_instance_color(i, OCUPADA if tem else (LIVRE_AZUL if Acesso.cores else LIVRE))
	for l in _letreiros:
		if is_instance_valid(l):
			l.text = Dados.t("pt_placa_cheio") if livres() == 0 else Dados.t("pt_placa_livres", {"n": livres()})


# --- Placa, poste, jardineira, totem ---------------------------------------------------------------------------------------------

func _por_objetos(g: GradePatio) -> void:
	for n in _objetos.get_children():
		n.queue_free()
	_letreiros.clear()
	for q: Vector2i in g.obj:
		var id: String = g.obj[q]
		if id == "totem_digital":
			continue  # é o totem do drive-thru: quem põe é ele
		var no := objeto(id)
		_objetos.add_child(no)
		var m := g.centro(q)
		var lado := Vector2i.ZERO
		if GradePatio.OBJETOS[id]["onde"] == "motorista":
			lado = g.lado_do_motorista(g.faixa.find(q))
		elif g.tem(q) != "":
			lado = g.beira(q)
		var d := Vector3(lado.x, 0, -lado.y)
		var r := g.ret(q)
		m += d * ((r.size.x if lado.x != 0 else r.size.y) * 0.5 - 0.2)
		no.position = m
		no.rotation.y = 0.0 if id == "placa_patio" or lado == Vector2i.ZERO else atan2(-d.x, -d.z)
		if id == "placa_patio":
			var l := Label3D.new()
			l.font_size = 60
			l.pixel_size = 0.0022
			l.outline_size = 0
			l.position = Vector3(0, 1.33, 0.065)
			l.double_sided = false
			no.add_child(l)
			_letreiros.append(l)
		elif id == "poste_patio" and _objetos.get_child_count() <= 8:
			var luz := OmniLight3D.new()
			luz.position = Vector3(0, 3.1, 0.5)
			luz.omni_range = 7.0
			luz.light_color = Color("#FFE2AE")
			luz.light_energy = 0.0
			luz.distance_fade_enabled = true
			luz.distance_fade_begin = 22.0
			luz.distance_fade_length = 6.0
			luz.name = "Luz"
			no.add_child(luz)
	_acender(g)


static func objeto(id: String) -> Node3D:
	var c := "res://assets/modelos/patio/%s.glb" % id
	var no := Node3D.new()
	no.name = id
	no.add_child((load(c) as PackedScene).instantiate() if ResourceLoader.exists(c) else Visuais.placeholder(Vector3(0.4, 1.6, 0.4), {"cor": JanelaDrive.MARCA}))
	return no


var _t_luz := 0.0

func _process(delta: float) -> void:
	_t_luz -= delta
	if _t_luz > 0.0 or _objetos == null:
		return
	_t_luz = 0.7
	var acesa := de_noite()
	for n in _objetos.get_children():
		var l := n.get_node_or_null("Luz") as OmniLight3D
		if l != null:
			l.light_energy = 1.7 if acesa else 0.0
			Graficos.ligar_luz(l, acesa)
