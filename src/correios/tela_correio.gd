class_name TelaCorreio
extends TelaBase
## Trabalhar um pacote com as mãos: a câmera desce até o balcão (pesar e medir) ou até a mesa (caixa, bolha, fita, carimbo).
## Um gesto depois do outro, sem menu. Sair no meio não gasta nada: o pacote continua onde estava.

const DO_BALCAO := ["pesar", "medir"]

var movel: Node3D  # onde os minijogos vivem
var pacote: Dictionary = {}
var passos: Array = []
var ao_fim: Callable  # (fez: Dictionary, notas: Array)
var ao_sair: Callable
var fez := {}
var notas: Array = []
var palco: PalcoMini
var _ui := {}
var _camera: Camera3D
var _acabou := false


static func passos_de(p: Dictionary) -> Array:
	var carimba := ["carimbo"] if not Correio.tem_equip("carimbeira") else []
	var confere := ["etiqueta"] if p.get("duvida", false) else []
	if str(p.get("caixa", "")) != "":
		return confere + ["carimbo"]
	match Correio.especial(p):
		"volume": return Volume.passos(p)
		"gigante": return confere + ["carimbo"]
		"diplomatico": return ["lacre", "carimbo"]
		"gelado": return ["gelo", "fita"] + confere + carimba
		"vivo": return ["caixa", "furos", "fita"] + confere + carimba
	return ["caixa"] + (["bolha"] if p["fragil"] else []) + ["fita"] + confere + carimba


func montar() -> void:
	_fundo.color = Color(0, 0, 0, 0)
	_centro.visible = false
	var lado := VBoxContainer.new()
	add_child(lado)
	_ui = {"lado": lado}


func _ready() -> void:
	super._ready()
	_centro.visible = false
	_camera = PalcoMini.de_verdade(get_viewport().get_camera_3d())
	if loja.hud != null:
		loja.hud.mostrar_tickets(false)
	_seguir()


static func _mini(id: String) -> MiniCorreio:
	match id:
		"pesar": return MiniPesar.new()
		"medir": return MiniMedir.new()
		"caixa": return MiniCaixa.new()
		"bolha": return MiniBolha.new()
		"fita": return MiniFita.new()
		"furos": return MiniFuros.new()
		"gelo": return MiniGelo.new()
		"lacre": return MiniLacre.new()
		"etiqueta": return MiniEtiqueta.new()
		"carga": return MiniCarga.new()
		"triagem": return MiniTriagem.new()
		"sensor": return MiniSensor.new()
		"avaliar": return MiniAvaliar.new()
		"desmontar": return MiniDesmontar.new()
		"proteger": return MiniProteger.new()
		"cinta": return MiniCinta.new()
		"engradado": return MiniEngradado.new()
		"escoar": return MiniEscoar.new()
		"travar": return MiniTravar.new()
		"filme": return MiniFilme.new()
		"vacuo": return MiniVacuo.new()
		"montar":
			var d := MiniDesmontar.new()
			d.montando = true
			return d
	return MiniCarimbo.new()


func _seguir() -> void:
	if notas.size() >= passos.size():
		_acabou = true
		_tirar_palco()
		var f := ao_fim
		fechar()
		f.call(fez, notas)
		return
	var id := str(passos[notas.size()])
	var m := _mini(id)
	m.passo = "cor_" + id
	m.pacote = pacote.duplicate()
	if fez.has("caixa"):
		m.pacote["caixa"] = fez["caixa"]
	m.fez = fez
	if m is MiniTriagem:
		m.rede = (loja as LojaCorreios).rede
	var velho := palco
	palco = PalcoMini.new()
	palco.volta = _camera if is_instance_valid(_camera) else null
	palco.iniciar(self, _ui, movel, m)
	m.tapete()
	if velho != null:
		velho.sair()
	palco.acabou.connect(func(nota):
		if not _fechando:
			notas.append(nota)
			_seguir())


func _tirar_palco() -> void:
	if palco != null and is_instance_valid(palco):
		palco.sair()
	palco = null


func _input(event: InputEvent) -> void:
	if palco != null and not _fechando and palco.entrada(event):
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pausa"):
		get_viewport().set_input_as_handled()
		fechar()


func fechar() -> void:
	_guardar()
	super.fechar()


func _guardar() -> void:
	_tirar_palco()
	if loja != null and is_instance_valid(loja) and loja.hud != null:
		loja.hud.mostrar_tickets(true)
	if not _acabou and ao_sair.is_valid():
		_acabou = true
		ao_sair.call()


func _exit_tree() -> void:
	_guardar()
