extends Node
## Móveis lado a lado dentro da loja, em várias horas do dia (luz, reflexo e cor de verdade), e com as cores trocadas.
## xvfb-run -a godot --resolution 1280x640 --rendering-method gl_compatibility res://tests/prints_moveis.tscn -- <pasta> <lista> [horas] [cores]
## <lista>: "duet", "estacoes" ou ids/caminhos separados por vírgula. ex.: -- /tmp/x duet 12,19.5 cores

const LISTAS := {
	"duet": "bancada_montagem,geladeira,estufa_carnes,estufa_salgados,pia_cozinha,forno_cupula,suporte_vassoura,chapa,estacao_chef",
	"estacoes": "estacao_doces,estacao_discos,estacao_frituras,estacao_sushi,estacao_massas,estacao_wok,estacao_chef",
}
const CORES := {"pintura": "tinta/salvia", "detalhe": "tinta/creme", "metal": "metal/cobre", "puxador": "metal/preto_fosco",
	"madeira": "madeira/nogueira", "tampo": "madeira/nogueira"}


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var pasta := args[0]
	var ids: PackedStringArray = str(LISTAS.get(args[1], args[1])).split(",")
	var horas: PackedStringArray = (args[2] if args.size() > 2 else "12,19.5").split(",")
	DirAccess.make_dir_recursive_absolute(pasta)
	Jogo.caminho_save = "user://save_moveis_%d.json" % OS.get_process_id()
	Jogo.novo_jogo("mina")
	Jogo.tutorial_feito = true
	var loja := Loja.new()
	add_child(loja)
	await get_tree().create_timer(0.8).timeout
	loja.hud.get_parent().visible = false
	for p in loja.pecas:   # o salão fica livre pros móveis
		if p.global_position.z > 0.9 and absf(p.global_position.x) < 5.6 and p.id_peca.begins_with("mesa") or p.id_peca.begins_with("cadeira"):
			p.visible = false
	var x := -5.3
	for id in ids:
		var c := id if id.begins_with("res://") else _caminho(id)
		if c == "":
			print("sem modelo: ", id)
			continue
		var no := Visuais._instanciar(c)
		loja.add_child(no)
		var caixa := Vitrine.caixa_de(no)
		no.position = Vector3(x + caixa.size.x / 2.0, 0, 2.6)
		x += caixa.size.x + 0.12
		if args.has("cores"):
			Acabamentos.aplicar(no, CORES)
			print(id, " partes: ", Acabamentos.componentes(no))
	var meio := (-5.3 + x) / 2.0
	var cam := Camera3D.new()
	cam.fov = 50
	loja.add_child(cam)
	cam.current = true
	cam.position = Vector3(meio, 1.75, 6.6)
	cam.look_at(Vector3(meio, 0.72, 2.6))
	cam.fov = rad_to_deg(2.0 * atan((x + 5.3) / 2.0 / 4.0 / (float(get_window().size.x) / get_window().size.y))) + 3.0
	for h in horas:
		loja.tempo_dia = (float(h) - 8.0) / 12.0 * float(Dados.cfg("duracao_dia_segundos", 240))
		loja._atualizar_luz()
		loja.ceu._dentro = 1.0
		loja.ceu.definir_hora(loja.hora_atual())
		for k in 4:
			await RenderingServer.frame_post_draw
		var nome := "%s_%s%s.png" % [args[1].get_file().left(20), h, "_cores" if args.has("cores") else ""]
		get_viewport().get_texture().get_image().save_png(pasta.path_join(nome))
	get_tree().quit()


func _caminho(id: String) -> String:
	for pasta in ["loja/lanchonete", "cozinha", "pizzaria", "decoracao", "padaria", "bar"]:
		var c := "res://assets/modelos/%s/%s.glb" % [pasta, id]
		if ResourceLoader.exists(c):
			return c
	return ""
