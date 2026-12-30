extends Node
## Base dos testes curtos dos sistemas novos: save e opções à parte, loja sem cidade, checagens contadas e a saída no fim.
## Quem herda diz `provas()` (a lista de funções) e usa `checar`, `esperar`, `ate` e `nova_loja`.

var _falhas := 0
var _total := 0


func provas() -> Array:
	return []


func _ready() -> void:
	var id := "%s_%d" % [get_script().resource_path.get_file().get_basename(), OS.get_process_id()]
	Jogo.caminho_save = "user://%s.json" % id
	Dados.arquivo_opcoes = "user://%s.cfg" % id
	Dados.definir_idioma("pt", false)
	Acesso.ler()
	Dados.config["tutorial"] = false
	Dados.config["cartao_receita_nova"] = false
	Dados.config["cidade"] = {"ligada": false, "perto": 170.0}
	var so := Array(OS.get_cmdline_user_args())
	var semente := randi() % 1000000 + 1
	for a: String in so.duplicate():
		if a.begins_with("semente="):
			semente = int(a.get_slice("=", 1))
			so.erase(a)
	VidaCidade.semente = semente
	print("semente=%d" % semente)
	for t: Callable in provas():
		if not so.is_empty() and not str(t.get_method()) in so:
			continue
		print(str(t.get_method()).trim_prefix("_").capitalize())
		seed(semente)
		await t.call()
		for l in get_children().filter(func(n): return n is Loja and not n.is_queued_for_deletion()):
			l.queue_free()
		await get_tree().process_frame
	for c in [Jogo.caminho_save, Dados.arquivo_opcoes]:
		if FileAccess.file_exists(c):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(c))
	print("%d checagens, %d falhas" % [_total, _falhas])
	get_tree().quit(1 if _falhas > 0 else 0)


func checar(ok: bool, nome: String) -> void:
	_total += 1
	if not ok:
		_falhas += 1
	print("  %s %s" % ["ok  " if ok else "FALHOU", nome])


func esperar(s: float) -> void:
	await get_tree().create_timer(s, true).timeout


## Espera até `f` dar true (ou o tempo acabar). Devolve se deu.
func ate(f: Callable, s := 5.0) -> bool:
	var fim := Time.get_ticks_msec() + int(s * 1000.0)
	while Time.get_ticks_msec() < fim:
		if f.call():
			return true
		await get_tree().physics_frame
	return f.call()


func nova_loja(ramo := "lanchonete", nivel := 8) -> Loja:
	Jogo.novo_jogo("mina", false, ramo)
	if Jogo.dia == 0:
		Jogo.dia = 1
	Jogo.tutorial_feito = true
	Jogo.xp = Jogo.xp_do_nivel(nivel)
	Jogo.nivel = nivel
	Jogo.dinheiro = 5000.0
	var loja: Loja = Negocio.nova_loja()
	add_child(loja)
	await esperar(0.2)
	loja._proximo_cliente = 9999.0
	return loja


## Um freguês parado no balcão, pronto pra pedir.
func freguesa(loja: Loja) -> Cliente:
	if Jogo.fase == "fechada":
		loja.abrir_loja()
	loja._novo_cliente()
	loja._proximo_cliente = 9999.0
	var c: Cliente = loja.clientes[-1]
	c.global_position = loja.ponto_pedido
	c._rota.clear()
	return c
