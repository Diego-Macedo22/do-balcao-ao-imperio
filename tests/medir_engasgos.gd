extends Node
## Onde estão os engasgos do processador: joga 40 s de loja cheia e separa cada quadro em física, _process dos nós e o resto
## (timers, tweens, chamadas adiadas). Mostra média, p95, p99, pior, e quem estava nos piores quadros.
## godot --headless --fixed-fps 60 res://tests/medir_engasgos.tscn -- quiosque|lanchonete [perfil] [quem]
## (Tempo desta máquina; o que vale é a proporção e o antes e depois na mesma máquina.)

var _ini := 0
var _t := {"fisica": [], "process": [], "resto": [], "total": []}
var _f0 := 0
var _f1 := 0
var _p0 := 0
var _p1 := 0
var _medindo := false
var _donos := {}
var _fisica := 0
var _quem := false  # "quem": chama o _process de cada nó na mão e diz qual deles deu o pico
var _chamadas := []
var _meus := {}


class Fim extends Node:
	var dono: Node
	func _process(_d: float) -> void:
		dono._p1 = Time.get_ticks_usec()
	func _physics_process(_d: float) -> void:
		dono._fisica += Time.get_ticks_usec() - dono._f0


func _ready() -> void:
	process_priority = -100000
	process_physics_priority = -100000
	var fim := Fim.new()
	fim.dono = self
	fim.process_priority = 100000
	fim.process_physics_priority = 100000
	add_child(fim)
	seed(7)
	Jogo.caminho_save = "user://save_eng_%d.json" % OS.get_process_id()
	Jogo.controles_toque = 1
	Dados.config["tutorial"] = false
	var args := OS.get_cmdline_user_args()
	Jogo.novo_jogo("mina")
	Jogo.aplicar_demo()
	Jogo.nivel = 12
	if "quiosque" in args:
		Jogo.dinheiro = 50000.0
		Imperio.comprar_terreno("praia00")
		Imperio.trocar("praia00")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for c: String in ["cozinheiro", "bartender", "garcom", "auxiliar"] if "quiosque" in args else ["cozinheiro", "garcom", "atendente", "zelador"]:
		Jogo.funcionarios.append(Jogo.gerar_candidato(rng, c))
	for p in Graficos.QUALIDADES:
		if p in args:
			Graficos.definir(p, false)
	var loja: Loja = Negocio.nova_loja()
	add_child(loja)
	await get_tree().create_timer(1.5).timeout
	var aq := Aquecedor.new().iniciar(loja)  # no headless o jogo não liga: sem ele o teste culpa a leitura de disco
	loja.add_child(aq)
	while is_instance_valid(aq):
		aq._espera = 0.0
		await get_tree().process_frame
	loja.porta.interagir(loja.jogador)
	for i in 6:
		loja._novo_cliente()
	await get_tree().create_timer(3.0).timeout
	_medindo = true
	_quem = "quem" in args
	for k in 2400:
		await get_tree().process_frame
		if _quem:
			_chamar_um_por_um(k)
		if k % 400 == 399 and loja.clientes.size() < 7:
			loja._novo_cliente()
	_medindo = false
	if _quem:
		_dizer_quem()
	for q in _t:
		var l: Array = _t[q].duplicate()
		l.sort()
		var s := 0.0
		for x in l:
			s += x
		print("MEDIDA %-8s media %.2f ms  p95 %.2f  p99 %.2f  pior %.2f  acima de 8 ms: %d de %d" % [q, s / l.size() / 1000.0, l[int(l.size() * 0.95)] / 1000.0,
			l[int(l.size() * 0.99)] / 1000.0, l[-1] / 1000.0, l.filter(func(x): return x > 8000).size(), l.size()])
	var piores := range(_t["total"].size())
	piores.sort_custom(func(a, b): return _t["total"][a] > _t["total"][b])
	print("MEDIDA piores: ", piores.slice(0, 12).map(func(i): return "q%d f%.1f p%.1f r%.1f" % [i, _t["fisica"][i] / 1000.0, _t["process"][i] / 1000.0, _t["resto"][i] / 1000.0]))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Jogo.caminho_save))
	get_tree().quit()


func _physics_process(_d: float) -> void:
	_f0 = Time.get_ticks_usec()


func _process(_d: float) -> void:
	var agora := Time.get_ticks_usec()
	if _medindo and _p0 > 0:
		_t["process"].append(_p1 - _p0)
		_t["fisica"].append(_fisica)
		var depois := RenderingServer.get_frame_setup_time_cpu()
		_t["resto"].append(maxi(_apos - _p1, 0))
		_t["total"].append(_p1 - _p0 + _fisica + maxi(_apos - _p1, 0))
	_fisica = 0
	_p0 = agora
	_fim_do_quadro.call_deferred()


var _apos := 0
func _fim_do_quadro() -> void:
	_apos = Time.get_ticks_usec()


func _chamar_um_por_um(k: int) -> void:
	for n in get_tree().root.find_children("*", "", true, false):
		if n != self and not n is Fim and n.get_script() != null and n.has_method("_process"):
			if n.is_processing():
				n.set_process(false)
				_meus[n.get_instance_id()] = true
			if _meus.has(n.get_instance_id()) and n.can_process():
				var a := Time.get_ticks_usec()
				var estado := str(n.get("estado"))
				var arq := str((n.get_script() as Script).resource_path).get_file()
				n.call("_process", 1.0 / 60.0)
				_chamadas.append([Time.get_ticks_usec() - a, k, arq, estado, str(n.get("estado")) if is_instance_valid(n) else "foi"])


func _dizer_quem() -> void:
	var soma := {}
	for c: Array in _chamadas:
		soma[c[2]] = int(soma.get(c[2], 0)) + int(c[0])
	var l := soma.keys()
	l.sort_custom(func(a, b): return soma[a] > soma[b])
	for s in l.slice(0, 14):
		print("QUEM %-26s %.3f ms por quadro" % [s, soma[s] / 2400.0 / 1000.0])
	_chamadas.sort_custom(func(a, b): return a[0] > b[0])
	for c: Array in _chamadas.slice(0, 24):
		print("PICO %.1f ms  q%d  %s  %s -> %s" % [c[0] / 1000.0, c[1], c[2], c[3], c[4]])
