extends Node
## Autoload Toques: quais dedos estão de verdade na tela.
## No Safari do iPhone o aviso de "tirei o dedo" às vezes não chega (o aparelho engasga bem na hora, um gesto do sistema entra no
## meio). O número de cada dedo lá é único, então quem esperava por aquele aviso esperava pra sempre: era a câmera que travava
## depois da vassourada. Aqui o jogo confere com o navegador quem ainda está encostado (`evt.touches`) e, se alguém sumiu, solta
## por ele: vale pros controles, pros botões, pro mapa e pros minijogos, porque o aviso que falta entra pelo Input como um toque normal.

signal perdeu(dedo: int)

var perdidos := 0  # quantos avisos já faltaram (aparece no medidor das opções)
var _dedos := {}  # índice -> última posição, em pixels da janela
var _no_navegador := {}  # índice -> true, do último evento de toque
var _sabe := false  # o navegador já contou alguma coisa
var _retorno


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_window().window_input.connect(_chegou)
	set_process(false)
	if OS.has_feature("web"):
		_retorno = JavaScriptBridge.create_callback(func(a): navegador_diz(str(a[0])))
		var janela = JavaScriptBridge.get_interface("window")
		if janela != null:
			janela.dbaiDedos = _retorno
			# na captura: chega antes do Godot, e nada no meio do caminho consegue engolir
			JavaScriptBridge.eval("(function(){var m=function(e){var l=[];for(var i=0;i<e.touches.length;i++)l.push(e.touches[i].identifier|0);window.dbaiDedos(l.join(','));};['touchstart','touchend','touchcancel'].forEach(function(t){window.addEventListener(t,m,{capture:true,passive:true});});document.addEventListener('visibilitychange',function(){if(document.hidden)window.dbaiDedos('');});})();", true)


## Lista dos dedos encostados agora, separada por vírgula.
func navegador_diz(lista: String) -> void:
	_sabe = true
	_no_navegador.clear()
	for t in lista.split(",", false):
		_no_navegador[int(t)] = true
	set_process(not _dedos.is_empty())


## O dedo sumiu sem avisar?
func sumiu(dedo: int) -> bool:
	return _sabe and not _no_navegador.has(dedo)


func _chegou(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch:
		if ev.pressed:
			_dedos[ev.index] = ev.position
			set_process(_sabe)
		else:
			_dedos.erase(ev.index)
	elif ev is InputEventScreenDrag and _dedos.has(ev.index):
		_dedos[ev.index] = ev.position


func _process(_delta: float) -> void:
	set_process(false)
	for d in _dedos.keys():
		if sumiu(d):
			perdidos += 1
			_soltar(d)
			perdeu.emit(d)


func _soltar(d: int) -> void:
	var e := InputEventScreenTouch.new()
	e.index = d
	e.position = _dedos.get(d, Vector2.ZERO)
	e.pressed = false
	e.canceled = true
	_dedos.erase(d)
	Input.parse_input_event(e)


## O jogo saiu da frente (ligação, troca de aplicativo): nenhum dedo ficou aqui.
func _notification(o_que: int) -> void:
	if o_que in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		for d in _dedos.keys():
			_soltar(d)
