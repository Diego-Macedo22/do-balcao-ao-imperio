class_name Ferramentas
extends RefCounted
## Ferramentas da Marin (assets/modelos/ferramentas/): o jogador libera pelo nível (aba Melhorias do
## computador, data/progressao.json → equipamentos com "ferramenta": true) e pega no painel de
## ferramentas (o antigo suporte da vassoura). Os funcionários usam as mesmas, presas no osso do braço.

const PASTA := "res://assets/modelos/ferramentas/%s.glb"

## Maior medida de cada uma no jogo, em metros (a Marin modela grande e o código diminui).
const MEDIDA := {
	"vassoura": 1.15,
	"aspirador": 1.08,
	"aspirador_pro": 1.08,
	"vassoura_larga": 1.15,
	"mop_microfibra": 1.20,
	"pa_lixo": 0.62,
	"spray_limpeza": 0.27,
	"pano_limpeza": 0.26,
	"bandeja_garcom": 0.36,
	"bandeja_dupla": 0.42,
	"bandeja_tripla": 0.45,
	"bloquinho_pedido": 0.14,
	"taco_beisebol": 0.82,
	"saco_lixo": 0.5,
	"balde_esfregao": 1.2,  # já vem no tamanho certo (balde 45 cm, esfregão 1,1 m)
	"placa_piso_molhado": 0.6,
	"mochila_termica": 0.5,
	"moto_bau": 0.4,
	"moto_bau_grande": 0.55,
	"moto_gps": 0.18,
	"moto_motor": 0.36,
	"forro_termico": 0.36,
	"suspensao_carga": 0.42,
}

## Ferramenta do painel → tipo do item na mão do jogador.
const TIPO := {
	"vassoura": "vassoura",
	"aspirador": "aspirador",
	"bloquinho_pedido": "bloquinho",
	"spray_limpeza": "spray",
	"bandeja_garcom": "bandeja",
	"taco_beisebol": "taco",
	"balde_esfregao": "esfregao",
}

## Ordem no painel, da esquerda pra direita.
const PAINEL := ["vassoura", "spray_limpeza", "balde_esfregao", "bloquinho_pedido", "bandeja_garcom", "taco_beisebol", "aspirador"]

## Peças do esfregão dentro do modelo do balde (a Marin deixou ele encostado no balde).
const PECAS_ESFREGAO := ["cabo_esfregao", "cabeca_esfregao"]
## Balde de zelador CC0 (amarelo, espremedor e rodinhas) com o esfregão em pé dentro: todas as peças do
## esfregão (cabo*, cabeca*, tira*) têm o pivô no pé das franjas, em (0,07; 0,10; 0). Total: 1,20 m.
const BASE_ESFREGAO := Vector3(0.07, 0.10, 0.0)
const INCLINACAO_ESFREGAO := 0.0


## O jogador já tem? (a vassoura e o balde com pano vêm com a loja, achados no Dia 0; a pá é acessório da vassoura)
static func tem(id: String) -> bool:
	# vassoura, balde e a bandeja (na prateleira da cozinha) vêm com a loja; o resto sai nas Melhorias
	return id in ["vassoura", "balde_esfregao", "bandeja_garcom"] or Jogo.tem("equipamento", id)


static func id_do_tipo(tipo: String) -> String:
	for id in TIPO:
		if TIPO[id] == tipo:
			return id
	return ""


static func eh_ferramenta(tipo: String) -> bool:
	return id_do_tipo(tipo) != ""


## Modelo da ferramenta no tamanho do jogo, com o pivô na base. Peças soltas (gatilho, caneta)
## ficam acessíveis pelo nome pra animar. Sem o arquivo: um placeholder com a mesma medida.
static func modelo(id: String) -> Node3D:
	var raiz := Node3D.new()
	raiz.name = id
	if id in ["bandeja_dupla", "bandeja_tripla"]:
		raiz.add_child(Bandeja.de_andares(2 if id == "bandeja_dupla" else 3))
		return raiz
	if id in MelhoriasMoto.IDS:
		raiz.add_child(MelhoriasMoto.peca(id))
		return raiz
	var medida := float(MEDIDA.get(id, 0.3))
	var base := str({"aspirador_pro": "aspirador", "vassoura_larga": "vassoura", "mop_microfibra": "balde_esfregao"}.get(id, id))
	var c := PASTA % base
	if ResourceLoader.exists(c):
		var cena := (load(c) as PackedScene).instantiate() as Node3D
		var caixa := _caixa(cena)
		var maior := maxf(caixa.size.x, maxf(caixa.size.y, caixa.size.z))
		cena.scale = Vector3.ONE * (medida / maxf(maior, 0.001))
		raiz.add_child(cena)
		if base == "vassoura" and (id == "vassoura_larga" or tem("vassoura_larga")):
			cena.scale.x *= 1.35
		if base == "aspirador":
			if id == "aspirador_pro" or tem("aspirador_pro"):
				var boca := peca(cena, "cabeca")
				if boca != null:
					boca.scale.x *= 1.45
			Visuais.aplicar_vidros(cena)
			Aspirador.mostrar_po(cena, 0)
	else:
		var p := Visuais.placeholder(Vector3(0.05, medida, 0.05), {"forma": "cilindro", "cor": Color("#C98F5A")})
		raiz.add_child(p)
	for g in raiz.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return raiz


static var _inteiras := {}


## A ferramenta numa malha só, pra quem não mexe nas partes dela (equipe): o bloquinho são nove peças.
static func inteira(id: String) -> Node3D:
	var chave := id + str(tem("aspirador_pro") if id == "aspirador" else id == "vassoura" and tem("vassoura_larga"))
	if not _inteiras.has(chave):
		var m := modelo(id)
		if id == "aspirador":
			Aspirador.deitar(m, 38.0)  # o zelador anda com o cabo inclinado
		_inteiras[chave] = Visuais._mesclar(m)["mesh"]
		m.free()
	var raiz := Node3D.new()
	raiz.name = id
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	mi.mesh = _inteiras[chave]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	raiz.add_child(mi)
	return raiz


static func _eh_do_esfregao(nome: String) -> bool:
	return nome in PECAS_ESFREGAO or nome.begins_with("tira") or nome.begins_with("cabo") or nome.begins_with("cabeca")


## Só o balde (com a água), sem o esfregão.
static func balde() -> Node3D:
	var m := modelo("balde_esfregao")
	m.name = "balde"
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		if _eh_do_esfregao(str(mi.name)):
			mi.queue_free()
	return m


## Só o esfregão, em pé, com o pivô no pé das tiras (o cabo pra +Y, ~1,05 m).
static func esfregao() -> Node3D:
	var m := modelo("balde_esfregao")
	for mi in m.find_children("*", "MeshInstance3D", true, false):
		if not _eh_do_esfregao(str(mi.name)):
			mi.queue_free()
	var raiz := Node3D.new()
	raiz.name = "esfregao"
	var endireita := Node3D.new()
	endireita.rotation.z = -INCLINACAO_ESFREGAO
	raiz.add_child(endireita)
	m.position = -BASE_ESFREGAO
	endireita.add_child(m)
	return raiz


## Nó de uma peça do modelo (ex.: "gatilho", "caneta"), ou null.
static func peca(modelo_no: Node3D, nome: String) -> Node3D:
	return modelo_no.find_child(nome, true, false) as Node3D if modelo_no != null else null


static func _caixa(no: Node3D) -> AABB:
	var caixa := AABB()
	var primeiro := true
	for mi in no.find_children("*", "MeshInstance3D", true, false):
		var m := (mi as MeshInstance3D).mesh
		if m == null:
			continue
		var t := Transform3D()
		var a: Node = mi
		while a != null and a != no:
			if a is Node3D:
				t = (a as Node3D).transform * t
			a = a.get_parent()
		var b := t * m.get_aabb()
		caixa = b if primeiro else caixa.merge(b)
		primeiro = false
	return caixa
