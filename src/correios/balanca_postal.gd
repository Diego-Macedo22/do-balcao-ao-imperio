class_name BalancaPostal
extends ObjetoLoja
## Balança do balcão: mostra o peso do último pacote recebido.

var _visor: Label3D


func preparar() -> void:
	for lado in [1.0, -1.0]:
		var l := MiniJogo.letreiro("0.0", 40)
		l.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		l.no_depth_test = false
		l.pixel_size = 0.0014
		l.modulate = Color("#8CFFB8")
		l.position = Vector3(0, 0.285, -0.165 + 0.026 * lado)
		l.rotation.y = 0.0 if lado > 0 else PI
		add_child(l)
		l.visible = lado > 0
		if lado > 0:
			_visor = l


func mostrar(kg: float) -> void:
	_visor.text = "%.1f kg" % kg
