extends Node
## Acessibilidade: opções de verdade, que valem na hora e ficam salvas no aparelho (user://opcoes.cfg, junto do idioma).
## A tela é a TelaOpcoes. Quem usa cada uma:
##
## - texto: tamanho das letras. Tema.letra() e Tema.criar() multiplicam; ao mudar, a tela inteira é refeita (_reler);
## - contraste: outra paleta no Tema (letra quase preta, fundo branco, contornos fortes);
## - cores: para daltônicos. O "bom" vira azul (Mira, barras, balões) e as instruções passam a dizer azul (Dados);
## - calma: menos movimento. Sem confete, tremida, balanço nem lente que abre na corrida; as janelas só aparecem;
## - legendas: o que o som avisa também aparece escrito, com a direção (LegendaSom);
## - confusao: ladrões, arruaceiros e o Seu Bigode: normal, pouca (metade dos dias) ou nenhuma (Seguranca);
## - alcool: bebidas com álcool no bar do quiosque; desligada, o cardápio e os pedidos viram os pares sem álcool (Bebidas);
## - botoes: tamanho dos controles de toque; olhar: velocidade da câmera (mouse, dedo e analógico).

signal mudou(opcao: String)

const PADRAO := {"texto": 0, "contraste": false, "cores": false, "calma": false, "legendas": false, "botoes": 0, "confusao": 0, "olhar": 1.0, "alcool": true}
const TEXTOS := [1.0, 1.15, 1.3]  # normal, grande, muito grande
const CONFUSAO := [1.0, 0.4, 0.0]  # normal, pouca, nenhuma
const BOTOES := [1.0, 1.2]  # normais, grandes
const OLHAR := Vector2(0.4, 2.0)

var _valores: Dictionary = PADRAO.duplicate()


func _enter_tree() -> void:
	ler()


func ler() -> void:
	var cfg := ConfigFile.new()
	cfg.load(Dados.arquivo_opcoes)
	for k in PADRAO:
		_valores[k] = _valido(k, cfg.get_value("acesso", k, PADRAO[k]))
	_aplicar()


## Arquivo mexido ou de outra versão não derruba o jogo: valor estranho vira o padrão.
func _valido(k: String, v: Variant) -> Variant:
	match k:
		"texto": return clampi(int(v), 0, TEXTOS.size() - 1) if v is int or v is float else 0
		"botoes": return clampi(int(v), 0, BOTOES.size() - 1) if v is int or v is float else 0
		"confusao": return clampi(int(v), 0, CONFUSAO.size() - 1) if v is int or v is float else 0
		"olhar": return clampf(float(v), OLHAR.x, OLHAR.y) if v is int or v is float else 1.0
	return v if v is bool else PADRAO[k]


func definir(k: String, v: Variant, salvar := true) -> void:
	v = _valido(k, v)
	if _valores[k] == v:
		return
	_valores[k] = v
	if salvar:
		var cfg := ConfigFile.new()
		cfg.load(Dados.arquivo_opcoes)
		cfg.set_value("acesso", k, v)
		cfg.save(Dados.arquivo_opcoes)
	_aplicar()
	if k in ["texto", "contraste"]:
		_reler(get_tree().root)
	mudou.emit(k)


func restaurar() -> void:
	for k in PADRAO:
		definir(k, PADRAO[k])


func valor(k: String) -> Variant:
	return _valores[k]


var escala_texto: float:
	get: return TEXTOS[_valores["texto"]]
var escala_botoes: float:
	get: return BOTOES[_valores["botoes"]]
var confusao: float:
	get: return CONFUSAO[_valores["confusao"]]
var olhar: float:
	get: return _valores["olhar"]
var contraste: bool:
	get: return _valores["contraste"]
var cores: bool:
	get: return _valores["cores"]
var calma: bool:
	get: return _valores["calma"]
var legendas: bool:
	get: return _valores["legendas"]
var alcool: bool:
	get: return _valores["alcool"]


func _aplicar() -> void:
	Tema.usar_paleta(contraste)
	Mira.usar_cores(cores)
	PainelReceita.usar_cores(cores)
	Dados.trocar_verde = cores
	Bebidas.aplicar()


## O que já está na tela: letras no tamanho novo e cores da paleta nova. Tela aberta depois já nasce certa.
func _reler(no: Node) -> void:
	if no is Control:
		var c := no as Control
		if c.theme != null:
			c.theme = Tema.criar()
		if c.has_meta("letra"):
			c.add_theme_font_size_override("font_size", Tema.tamanho(int(c.get_meta("letra"))))
		Tema.repintar(c)
	for f in no.get_children():
		_reler(f)
