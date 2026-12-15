class_name Ferramentas
extends RefCounted
## Ferramentas da Marin (assets/modelos/ferramentas/): o jogador libera pelo nível (aba Melhorias do
## computador, data/progressao.json → equipamentos com "ferramenta": true) e pega no painel de
## ferramentas (o antigo suporte da vassoura). Os funcionários usam as mesmas, presas no osso do braço.

const PASTA := "res://assets/modelos/ferramentas/%s.glb"

## Maior medida de cada uma no jogo, em metros (a Marin modela grande e o código diminui).
const MEDIDA := {
	"vassoura": 1.15,
	"pa_lixo": 0.62,
	"spray_limpeza": 0.27,
	"pano_limpeza": 0.26,
	"bandeja_garcom": 0.36,
	"bloquinho_pedido": 0.14,
	"taco_beisebol": 0.82,
	"saco_lixo": 0.5,
}

## Ferramenta do painel → tipo do item na mão do jogador.
const TIPO := {
	"vassoura": "vassoura",
	"bloquinho_pedido": "bloquinho",
	"spray_limpeza": "spray",
	"bandeja_garcom": "bandeja",
	"taco_beisebol": "taco",
}

## Ordem no painel, da esquerda pra direita.
const PAINEL := ["vassoura", "spray_limpeza", "bloquinho_pedido", "bandeja_garcom", "taco_beisebol"]


## O jogador já tem? (a vassoura vem com a loja; a pá é acessório dela)
static func tem(id: String) -> bool:
	return id == "vassoura" or Jogo.tem("equipamento", id)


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
	var medida := float(MEDIDA.get(id, 0.3))
	var c := PASTA % id
	if ResourceLoader.exists(c):
		var cena := (load(c) as PackedScene).instantiate() as Node3D
		var caixa := _caixa(cena)
		var maior := maxf(caixa.size.x, maxf(caixa.size.y, caixa.size.z))
		cena.scale = Vector3.ONE * (medida / maxf(maior, 0.001))
		raiz.add_child(cena)
	else:
		var p := Visuais.placeholder(Vector3(0.05, medida, 0.05), {"forma": "cilindro", "cor": Color("#C98F5A")})
		raiz.add_child(p)
	for g in raiz.find_children("*", "GeometryInstance3D", true, false):
		(g as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
