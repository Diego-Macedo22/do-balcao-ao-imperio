extends Node
## Carrega todos os scripts de src/ com os autoloads no ar e diz quais não compilam (o --check-only não enxerga autoload).
## Uso: godot --headless res://tests/compila.tscn [-- pasta]     sai com 1 se algum falhou.

func _ready() -> void:
	var raiz := "res://src"
	for a in OS.get_cmdline_user_args():
		raiz = "res://" + a
	var ruins := 0
	var n := 0
	for c in _scripts(raiz):
		n += 1
		var s: Variant = ResourceLoader.load(c)
		if s == null or not (s as GDScript).can_instantiate() and not FileAccess.get_file_as_string(c).contains("@abstract"):
			ruins += 1
			print("NAO COMPILA  ", c)
	print("%d scripts, %d com erro" % [n, ruins])
	get_tree().quit(1 if ruins > 0 else 0)


func _scripts(pasta: String) -> Array:
	var r: Array = []
	for d in DirAccess.get_directories_at(pasta):
		r.append_array(_scripts(pasta + "/" + d))
	for f in DirAccess.get_files_at(pasta):
		if f.ends_with(".gd"):
			r.append(pasta + "/" + f)
	return r
