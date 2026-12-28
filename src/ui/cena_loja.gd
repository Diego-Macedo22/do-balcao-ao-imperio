class_name CenaLoja
extends Control
## A lanchonete em miniatura (manhã ou noite) com você na calçada: abre o dia, fecha o dia e ilustra os recados.
## Arte de fontes_blender/estudio/transicoes.py (manha.png e noite.png, 2:1, cantos já redondos).

const PASTA := "res://assets/ui/transicao/%s.png"


static func criar(noite: bool, largura: float, gesto := "feliz", lado := 0.24) -> CenaLoja:
	var c := CenaLoja.new()
	c.name = "CenaLoja"
	c.custom_minimum_size = Vector2(largura, largura / 2.0)
	c.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fundo := TextureRect.new()
	fundo.texture = load(PASTA % ("noite" if noite else "manha"))
	fundo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fundo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(fundo)
	var alto := largura * 0.36
	var voce := RetratoChef.criar(Vector2(alto, alto))
	voce.gesto = gesto
	voce.girar = false
	voce.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(voce)
	voce.size = Vector2(alto, alto)
	voce.position = Vector2(largura * lado - alto / 2.0, largura / 2.0 - alto * 1.0)
	return c
