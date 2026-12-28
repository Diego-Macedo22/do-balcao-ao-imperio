# Gera data/pratos_mundo.json (uma linha por item). Rodar da raiz do projeto: python3 fontes_dados/pratos_mundo.py
# Mexeu num prato? Mude aqui e rode de novo: o JSON é sobrescrito.
import json
EST = {
 "estacao_doces":   {"nivel":8,"cor":"#D9A5A0"},
 "estacao_discos":  {"nivel":12,"cor":"#D9A441"},
 "estacao_frituras":{"nivel":10,"cor":"#2F6F7E"},
 "estacao_sushi":   {"nivel":16,"cor":"#E3C79A"},
 "estacao_massas":  {"nivel":14,"cor":"#8A9A5B"},
 "estacao_wok":     {"nivel":18,"cor":"#B5382E"},
}
# id: (estacoes, nivel, preco_liberar, custo_caixa, unidades, cor, modelo, [x,y,z])   preco_liberar 0 = vem com a estação
C,D,DI,F,S,M,W="estacao_chef","estacao_doces","estacao_discos","estacao_frituras","estacao_sushi","estacao_massas","estacao_wok"
ING = {
 # chef
 "couve":([C],13,0,10,12,"#3F7F3A","couve_monte",[.07,.02,.06]),
 "paio":([C],13,130,36,12,"#A8402C","paio_rodela",[.036,.008,.036]),
 "cebola_sopa":([C],13,140,14,10,"#E9D9B0","cebola_fatiada_monte",[.09,.02,.08]),
 "torrada":([C],13,0,12,12,"#D9A45B","torrada_baguete",[.07,.016,.05]),
 "gruyere":([C],13,0,34,12,"#F2D27A","gruyere_monte",[.075,.02,.065]),
 "feijao_preto":([C],19,220,20,10,"#2E1F1C","feijao_preto_monte",[.116,.04,.10]),
 "carne_seca":([C],19,0,58,10,"#7A3527","carne_seca_cubo",[.03,.025,.028]),
 "laranja":([C],19,0,10,12,"#F39A2B","laranja_meia_lua",[.07,.008,.035]),
 "frango_cubo":([C],23,0,40,10,"#EBC79C","frango_cubo",[.03,.025,.028]),
 "especiarias":([C],23,260,30,14,"#D98A1F","especiarias_potinho",[.085,.045,.085]),
 "leite_coco":([C,D],19,0,24,10,"#FBF6EA","leite_coco_garrafinha",[.045,.13,.045]),
 "naan":([C],23,0,18,10,"#E6C08A","naan",[.12,.015,.09]),
 "peixe_posta":([C],19,400,84,8,"#F3E3D3","peixe_posta",[.07,.03,.05]),
 "dende":([C],19,0,22,12,"#E2711D","dende_garrafinha",[.045,.13,.045]),
 "vinagrete":([C,F],19,0,14,12,"#D1452F","vinagrete_monte",[.05,.018,.04]),
 # doces
 "leite_condensado":([D],8,0,22,12,"#F6E6BE","leite_condensado_lata",[.055,.06,.055]),
 "cacau":([D],8,0,20,16,"#5A3422","cacau_potinho",[.07,.05,.07]),
 "granulado":([D],8,0,12,16,"#4A2A1C","tigela_granulado",[.15,.045,.15]),
 "acai":([D],8,150,42,10,"#4B1F47","acai_tigela",[.16,.075,.16]),
 "banana":([D],8,0,10,12,"#F4DE8C","banana_rodelas_monte",[.07,.02,.05]),
 "granola":([D],8,0,18,12,"#C08A48","granola_monte",[.07,.02,.05]),
 "mel":([D,F],8,0,20,16,"#E8A21D","mel_pote",[.06,.08,.06]),
 "morango":([D,DI],8,0,24,12,"#DB2F3B","morango_monte",[.08,.025,.07]),
 "creme_brulee":([D],17,240,46,8,"#F6DE9A","ramequim_creme",[.10,.045,.10]),
 "acucar":([D,DI],17,0,8,20,"#FFFFFF","loja:peneirinha",[.12,.05,.22]),
 "biscoito_champagne":([D],17,0,20,12,"#E9C58D","tiramisu_base",[.13,.02,.10]),
 "mascarpone":([D],17,280,52,10,"#FFF6E2","mascarpone_camada",[.13,.018,.10]),
 # discos
 "goma_tapioca":([DI],12,0,12,12,"#FFFFFF","goma_monte",[.10,.03,.10]),
 "queijo_coalho":([DI],12,0,30,12,"#F6E3A6","queijo_coalho_monte",[.08,.018,.06]),
 "coco_ralado":([DI,D],8,0,14,14,"#FFFDF6","coco_ralado_monte",[.08,.018,.06]),
 "tortilha":([DI],12,0,16,12,"#EBCB84","tortilha",[.13,.006,.13]),
 "carne_pastor":([DI],12,200,58,10,"#B8452A","carne_pastor_monte",[.075,.025,.05]),
 "abacaxi":([DI],12,0,14,12,"#F7CF45","abacaxi_monte",[.05,.018,.04]),
 "cebola_coentro":([DI],12,0,10,14,"#CFE0A8","cebola_coentro_monte",[.05,.015,.04]),
 "massa_crepe":([DI],17,210,16,12,"#F3DFAE","massa_crepe_tigela",[.12,.05,.12]),
 "creme_avela":([DI],17,0,36,14,"#5C3320","creme_avela_colherada",[.07,.015,.06]),
 "pao_sirio":([DI],22,0,18,10,"#EBD0A0","pao_sirio",[.20,.006,.20]),
 "frango_shawarma":([DI],22,270,56,10,"#C07A3A","frango_shawarma_monte",[.12,.025,.05]),
 "picles_shawarma":([DI],22,0,14,12,"#D56C93","picles_monte",[.08,.015,.03]),
 "toum":([DI],22,0,16,14,"#FFFBEF","toum_potinho",[.07,.035,.07]),
 # frituras
 "massa_coxinha":([F],10,0,30,10,"#EBCB8E","coxinha_casa_massa",[.05,.075,.05]),
 "farinha_rosca":([F,M],10,0,10,16,"#D9A85E","tigela_rosca",[.15,.045,.15]),
 "falafel":([F],10,190,24,10,"#8FA05A","falafel_cru",[.045,.03,.045]),
 "pita":([F],10,0,16,10,"#E9CE9E","pita_aberto",[.14,.075,.05]),
 "tahine":([F],10,0,24,14,"#E5CFA2","tahine_potinho",[.07,.035,.07]),
 "massa_churro":([F],10,170,16,12,"#EFCF93","churro_cru",[.13,.02,.02]),
 "doce_leite":([F,D],8,0,24,14,"#B5702F","doce_leite_potinho",[.07,.035,.07]),
 "camarao_empanar":([F],20,260,76,8,"#F2B79A","camarao_cru",[.055,.02,.05]),
 "massa_acaraje":([F],19,230,22,10,"#EADBB2","acaraje_cru",[.085,.05,.07]),
 "vatapa":([F],19,0,28,12,"#E8A53A","vatapa_colherada",[.06,.02,.045]),
 "camarao_seco":([F],19,0,40,12,"#E07B45","camarao_seco",[.035,.012,.03]),
 # sushi
 "arroz_sushi":([S],16,0,20,14,"#FBF8F0","arroz_sushi_monte",[.11,.05,.10]),
 "nori":([S,M],16,0,18,14,"#1F3326","nori_folha",[.21,.002,.19]),
 "pepino":([S],16,0,10,12,"#7CB45A","pepino_tira",[.19,.012,.012]),
 "gergelim":([S,D],16,0,12,20,"#F1DDB0","gergelim_potinho",[.07,.035,.07]),
 "salmao":([S],16,280,96,8,"#F58A54","salmao_bloco",[.19,.045,.07]),
 "gengibre":([S],16,0,14,14,"#F7C6B4","gengibre_monte",[.04,.02,.035]),
 "shoyu":([S,W,F],16,0,16,16,"#3A1E14","shoyu_garrafinha",[.05,.13,.05]),
 "cream_cheese":([S],20,180,34,12,"#FFFDF5","cream_cheese_tira",[.10,.014,.014]),
 "kani":([S],20,240,44,12,"#F2603F","kani_bastao",[.19,.016,.016]),
 "abacate":([S],20,0,20,12,"#B8CF5E","abacate_tira",[.19,.014,.016]),
 # massas
 "espaguete":([M],14,0,14,12,"#EFCF76","espaguete_solto",[.13,.035,.13]),
 "molho_pomodoro":([M],14,0,18,12,"#CE3A22","molho_pomodoro_potinho",[.085,.045,.085]),
 "pecorino":([M],14,0,48,16,"#F7E3A2","pecorino_pedaco",[.11,.05,.07]),
 "pesto":([M],14,220,40,12,"#5E8F2E","pesto_potinho",[.085,.045,.085]),
 "nhoque":([M],14,230,26,10,"#EFD596","nhoque_unidade",[.026,.018,.02]),
 "guanciale":([M],21,280,62,10,"#D9705A","guanciale_cubo_cru",[.022,.022,.022]),
 "gema_pecorino":([M],21,0,28,12,"#F5BE45","gema_pecorino_potinho",[.085,.045,.085]),
 "macarrao_lamen":([M],21,0,20,12,"#F2D581","lamen_ninho",[.13,.03,.13]),
 "caldo_lamen":([M],21,340,48,10,"#B8722C","tigela_sopa",[.20,.075,.20]),
 "chashu":([M],21,0,64,10,"#B86B4A","chashu_fatia",[.06,.008,.055]),
 "ovo_ajitama":([M],21,0,20,12,"#F3A83B","ovo_ajitama",[.045,.024,.035]),
 "cebolinha":([M],21,0,8,16,"#6FAE3E","cebolinha_monte",[.035,.015,.035]),
 # wok
 "ovo_mexido":([W],18,0,20,12,"#F6CC4D","ovo_mexido_monte",[.075,.025,.07]),
 "camarao":([W,S],18,0,80,10,"#F28C6A","camarao_pronto",[.055,.02,.05]),
 "ervilha":([W],18,0,10,14,"#6DB33F","ervilha_monte",[.05,.02,.045]),
 "macarrao_yakisoba":([W],18,240,22,10,"#E9C070","yakisoba_ninho",[.13,.04,.13]),
 "carne_tirinhas":([W],18,0,60,10,"#8A4630","carne_tirinhas_pronto",[.08,.025,.07]),
 "brocolis":([W],18,0,14,12,"#4C8B34","brocolis",[.045,.045,.045]),
 "repolho":([W],18,0,8,12,"#CFE0A0","repolho_monte",[.08,.03,.07]),
 "bulgogi":([W],24,320,70,10,"#6E3823","bulgogi_monte",[.06,.025,.055]),
 "espinafre":([W,S],24,0,12,12,"#2F6B32","espinafre_monte",[.06,.025,.055]),
 "broto_feijao":([W,M],18,0,10,12,"#F3EBCB","broto_monte",[.06,.025,.055]),
 "cenoura_tirinhas":([W,S],24,0,10,12,"#F07F24","cenoura_tirinhas_monte",[.06,.025,.055]),
 "ovo_bibimbap":([W],24,0,18,12,"#F9C534","ovo_frito",[.10,.02,.10]),
 "gochujang":([W],24,0,24,14,"#B7261B","gochujang_potinho",[.07,.035,.07]),
 # segunda leva: Peru, Tailândia, EUA, Vietnã, Grécia, Argentina, jiaozi e jollof
 "massa_panqueca":([DI],12,0,14,12,"#F3DFA8","massa_panqueca_tigela",[.12,.05,.12]),
 "manteiga":([DI],12,0,18,16,"#F8E08A","manteiga_cubo",[.035,.025,.03]),
 "xarope_bordo":([DI],12,120,36,16,"#B8601C","xarope_bordo_garrafa",[.05,.12,.045]),
 "massa_empanada":([F],10,0,14,12,"#F0D9A6","empanada_disco",[.15,.006,.15]),
 "carne_empanada":([F],10,180,46,10,"#8A4A2B","recheio_empanada_monte",[.07,.025,.05]),
 "chimichurri":([F],10,0,20,14,"#5E8F2E","chimichurri_potinho",[.07,.035,.07]),
 "espetinho":([DI],22,250,62,10,"#C9785A","espetinho_cru",[.20,.03,.03]),
 "oregano_grego":([DI],22,0,10,20,"#7A8F45","oregano_potinho",[.07,.035,.07]),
 "tzatziki":([DI],22,0,22,14,"#F6FAF0","tzatziki_potinho",[.07,.035,.07]),
 "cebola_roxa":([S,DI,W],18,0,10,14,"#B0538F","cebola_roxa_monte",[.07,.025,.06]),
 "peixe_branco":([S],20,260,82,8,"#F7E6DE","peixe_branco_bloco",[.19,.045,.07]),
 "batata_doce":([S],20,0,12,12,"#E9812F","batata_doce_rodelas",[.08,.02,.05]),
 "choclo":([S],20,0,14,12,"#F7E7AE","choclo_monte",[.06,.025,.05]),
 "massa_jiaozi":([W],18,0,14,12,"#F6EBD2","jiaozi_disco",[.10,.004,.10]),
 "carne_jiaozi":([W],18,210,44,10,"#C98C6A","recheio_jiaozi_monte",[.045,.02,.035]),
 "macarrao_arroz":([W,M,S],18,0,18,12,"#FBF6EA","macarrao_arroz_ninho",[.13,.035,.13]),
 "tamarindo":([W,F],18,230,26,14,"#6E3A1C","tamarindo_potinho",[.07,.035,.07]),
 "amendoim":([W,S],18,0,16,16,"#D9A45B","amendoim_potinho",[.07,.035,.07]),
 "banana_terra":([C],23,0,14,12,"#D98A24","banana_terra_monte",[.08,.02,.06]),
 "caldo_pho":([M],21,300,44,10,"#D9A65A","tigela_sopa",[.20,.075,.20]),
 "carne_fina":([M],21,0,74,10,"#C2453E","carne_fina_crua",[.09,.012,.06]),
 "ervas_pho":([M,S],21,0,14,12,"#3F8F3A","ervas_pho_monte",[.06,.03,.055]),
 # terceira leva: um segundo prato pra cada cozinha que só tinha um
 "queijo_oaxaca":([DI],12,0,22,12,"#FBF3DC","queijo_oaxaca_monte",[.08,.022,.06]),
 "jalapeno":([DI],12,0,12,14,"#5E9E3A","jalapeno_rodelas",[.06,.012,.05]),
 "batata_lascas":([C],13,0,12,12,"#EBC96A","batata_lascas_monte",[.08,.025,.07]),
 "ovo_batido":([C],13,0,16,12,"#F7D05A","ovo_batido_tigela",[.12,.05,.12]),
 "aioli":([C],13,120,18,14,"#FBF3D6","aioli_potinho",[.07,.035,.07]),
 "danmuji":([S],24,200,18,14,"#F5D233","danmuji_tira",[.19,.012,.012]),
 "massa_folhada":([D],8,0,18,12,"#EFD59A","massa_folhada_rolinho",[.055,.04,.055]),
 "creme_nata":([D],8,0,22,12,"#F8DD80","creme_nata_tigela",[.12,.05,.12]),
 "canela":([D],8,0,10,20,"#9A5A2E","canela_potinho",[.07,.035,.07]),
 "massa_samosa":([F],23,0,14,12,"#F0DDB0","samosa_disco",[.15,.005,.15]),
 "batata_ervilha":([F],23,190,22,12,"#E3BE55","batata_ervilha_monte",[.07,.025,.05]),
 "papel_arroz":([S],24,210,18,14,"#F4F2EA","papel_arroz",[.21,.004,.21]),
 "biscoito_maicena":([D],8,160,16,14,"#F3E2B8","alfajor_base",[.13,.018,.13]),
 "arroz_glutinoso":([D],23,220,20,12,"#FBF8EE","arroz_glutinoso_montinho",[.09,.035,.075]),
 "manga":([D],23,0,24,12,"#F6A821","manga_fatias_monte",[.10,.024,.075]),
 "massa_loukoumades":([F],17,150,16,14,"#F3E3B8","massa_loukoumades_tigela",[.12,.05,.12]),
 "nozes":([F],17,0,26,14,"#A9733F","nozes_potinho",[.07,.035,.07]),
 "espeto_suya":([DI],22,260,64,10,"#B5533F","espeto_suya_cru",[.21,.022,.04]),
 "yaji":([DI],22,0,18,18,"#C8612B","yaji_potinho",[.07,.035,.07]),
 "macarrao_cotovelo":([M],14,0,14,12,"#F3D37A","macarrao_cotovelo_monte",[.10,.03,.09]),
 "molho_cheddar":([M],14,200,28,12,"#F0962B","cheddar_potinho",[.085,.045,.085]),
}
# ingredientes que já existiam e também vêm com estações novas
TAMBEM = {"arroz":[W],"limao":[DI,F,S,W,M],"salada":[F],"cenoura":[W]}
def p(m,x=0,y=0,z=0,g=0,e=1,se=None):
    d={"m":m,"p":[x,y,z]}
    if g: d["g"]=g
    if e!=1: d["e"]=e
    if se: d["se"]=se
    return d
R={}
def rec(id,estacao,cozinha,preco,peso,ings,passos,**k): R[id]={"estacao":estacao,"cozinha":cozinha,"ingredientes":ings,"preco":preco,"peso":peso,"passos":passos,**k}
E1=[p("loja:esteira_bambu")]
FOLHA={"forma":"folha","estilo":"arroz","onde":[0,.0105,0]}
# --- doces
rec("brigadeiro",D,"brasil",24,3,["leite_condensado","cacau","granulado"],["mexer","moldar","empanar"],louca="prato_doces",base=["leite_condensado","cacau"],
 cfg={"mexer":{"vaso":"loja:panela_doce","raio":.085,"liquido":["#8A5A3A","#3E2114"],"alto":.045,"segundos":5.5,"lento":1.5,"rapido":4.6,"txt":"brigadeiro"},
      "moldar":{"n":3,"apertos":2,"faixa":[.5,.72],"de":"brigadeiro_bola","ate":"brigadeiro_bola","e":1.5,"txt":"brigadeiro"},
      "empanar":{"n":3,"tigelas":["tigela_granulado"],"de":"brigadeiro_bola","ate":["brigadeiro_granulado"],"e":1.5,"ing":"granulado","txt":"granulado"}},
 visual=[p(m,x,y,z,g,1.6) for x,z,g in [(-.045,.022,0),(.045,.026,40),(0,-.045,80)] for m,y in [("forminha",.012),("brigadeiro_granulado",.020)]],mao=["brigadeiro_granulado",1.4])
rec("acai_tigela",D,"brasil",26,3,["acai","banana","morango","granola","mel"],["empratar","regar"],louca="",base=["acai"],
 lugares={"banana":[-.032,.0,.066,0],"morango":[.034,-.022,.066,0],"granola":[.022,.036,.066,30]},
 cfg={"empratar":{"cena":[p("acai_tigela")],"ings":["banana","morango","granola"]},"regar":{"ing":"mel","cor":"#E8A21D","raio":.055,"y":.082,"cena":["@prato"],"modelo":"mel_pote"}},
 visual=[p("acai_tigela")],mao=["@colher","#4B1F47"])
rec("creme_brulee",D,"franca",32,2,["creme_brulee","acucar"],["polvilhar","macarico"],louca="prato_sobremesa",base=["creme_brulee"],
 cfg={"polvilhar":{"ing":"acucar","cor":"#FFFFFF","grao":.0028,"raio":.034,"y":.053,"cena":[p("prato_sobremesa"),p("ramequim_creme",y=.012)],"modelo":"loja:peneirinha","txt":"acucar"},
      "macarico":{"raio":.044,"y":.0525,"cores":["#F6DE9A","#B4601A","#2A1710"],"cena":[p("prato_sobremesa"),p("ramequim_creme",y=.012)]}},
 visual=[p("ramequim_creme",y=.012),p("@macarico",y=.0535)],mao=["@colher","#F6DE9A"])
rec("tiramisu",D,"italia",36,2,["biscoito_champagne","mascarpone","cacau"],["camadas","polvilhar"],louca="prato_sobremesa",base=["biscoito_champagne","mascarpone"],
 cfg={"camadas":{"camadas":["tiramisu_base","mascarpone_camada","tiramisu_base","mascarpone_camada"],"altos":[.02,.018,.02,.018],"y":.012,"cena":[p("prato_sobremesa")]},
      "polvilhar":{"ing":"cacau","cor":"#4A2A1C","grao":.003,"raio":.045,"y":.090,"cena":[p("prato_sobremesa"),"@camadas"],"modelo":"loja:peneirinha","txt":"cacau"}},
 visual=["@camadas",p("@pitadas")],mao=["@garfo","mascarpone_camada"])
# --- discos
rec("tapioca_queijo_coco",DI,"brasil",24,3,["goma_tapioca","queijo_coalho","coco_ralado"],["espalhar","empratar","dobrar"],louca="prato_raso",base=["goma_tapioca"],
 lugares={"queijo_coalho":[-.045,-.028,.006,0],"coco_ralado":[-.045,.036,.006,20]},
 cfg={"espalhar":{"forma":"disco","estilo":"goma","raio":.125,"boca":1,"onde":[0,.004,0],"tempo":11,"txt":"goma"},"empratar":{"boca":1,"cena":["@disco"],"disco":["#FFFDF6",.125]},
      "dobrar":{"boca":1,"dobras":1,"raio":.125,"cor":"#FFFDF6","final":"tapioca_dobrada","ex":1.1,"g":-90}},
 visual=[p("tapioca_dobrada",0,.012,0,-12,1.1)],mao=["tapioca_dobrada",.55])
rec("tacos_pastor",DI,"mexico",32,3,["tortilha","carne_pastor","abacaxi","cebola_coentro","limao"],["virar","empratar"],louca="prato_raso",base=["tortilha"],
 lugares={"carne_pastor":[-.052,0,.018,80],"abacaxi":[-.058,.028,.034,0],"cebola_coentro":[-.046,-.03,.034,10],"limao":[0,.098,.012,0]},copias={"carne_pastor":[.104,0],"abacaxi":[.104,0],"cebola_coentro":[.104,0]},
 cfg={"virar":{"n":2,"modelo":"tortilha","fixo":1,"tempo":3.6,"margem":2.6,"vira":1,"raio":.09,"chapa":1,"txt":"tortilha","ex":1.0},
      "empratar":{"cena":[p("prato_raso"),p("tortilha",-.052,.012,0,0,.95),p("tortilha",.052,.014,0,30,.95)]}},
 visual=[p("tortilha",-.052,.012,0,0,.95),p("tortilha",.052,.014,0,30,.95)],mao=["taco_pastor",.7])
rec("crepe_morango",DI,"franca",32,2,["massa_crepe","creme_avela","morango","acucar"],["espalhar","empratar","dobrar","polvilhar"],louca="prato_raso",base=["massa_crepe"],
 lugares={"creme_avela":[-.05,.0,.006,0],"morango":[-.052,-.004,.018,15]},
 cfg={"espalhar":{"forma":"disco","estilo":"crepe","raio":.16,"boca":1,"onde":[0,.003,0],"tempo":8,"pincel":.052,"txt":"crepe","mao":"loja:rodinho_crepe"},
      "empratar":{"boca":1,"cena":["@disco"],"disco":["#F0D290",.16]},"dobrar":{"boca":1,"dobras":2,"raio":.16,"cor":"#F0D290","final":"crepe_dobrado","ex":1.25},
      "polvilhar":{"ing":"acucar","cor":"#FFFFFF","grao":.0026,"raio":.055,"y":.041,"cena":[p("prato_raso"),p("crepe_dobrado",0,.012,0,0,1.25)],"modelo":"loja:peneirinha","txt":"acucar"}},
 visual=[p("crepe_dobrado",0,.012,0,0,1.25),p("@pitadas")],mao=["crepe_dobrado",.5])
rec("shawarma_frango",DI,"arabe",42,2,["pao_sirio","frango_shawarma","picles_shawarma","salada","toum"],["virar","empratar","regar","enrolar"],louca="prato_raso",base=["pao_sirio"],
 lugares={"frango_shawarma":[0,.0,.010,0],"picles_shawarma":[-.03,.034,.010,0],"salada":[.036,-.036,.010,0]},
 cfg={"virar":{"n":1,"modelo":"pao_sirio","fixo":1,"tempo":3.4,"margem":2.4,"vira":1,"raio":0,"chapa":1,"txt":"pao"},
      "empratar":{"cena":[p("pao_sirio",e=1.35)],"ings":["frango_shawarma","picles_shawarma","salada"]},
      "regar":{"ing":"toum","cor":"#FFFBEF","raio":.06,"y":.038,"cena":[p("pao_sirio",e=1.35),"@montado"],"modelo":"toum_potinho"},
      "enrolar":{"tipo":"rolo","fundo":.27,"largo":.20,"raio":.03,"cor":"#E3BC82","cena":[p("pao_sirio",e=1.35),"@montado","@risco"],"txt":"shawarma"}},
 visual=[p("shawarma_rolo",-.03,.012,0,62),p("shawarma_rolo",.035,.012,.01,62)],mao=["shawarma_rolo",.6],esconde=1)
# --- frituras
FR=["_cru","_pronto","_queimado"]
rec("coxinha_casa",F,"brasil",24,3,["massa_coxinha","farinha_rosca"],["moldar","empanar","fritar"],louca="cesta_papel",base=["massa_coxinha"],
 cfg={"moldar":{"n":3,"apertos":2,"faixa":[.62,.84],"de":"coxinha_casa_massa","ate":"coxinha_casa_massa","e":1.0,"txt":"coxinha"},
      "empanar":{"n":3,"tigelas":["tigela_ovo","tigela_rosca"],"de":"coxinha_casa_massa","ate":["coxinha_casa_massa","coxinha_casa_cru"],"ing":"farinha_rosca","txt":"coxinha"},
      "fritar":{"n":3,"modelo":"coxinha_casa","tempo":4.6,"margem":3.0,"vira":1,"raio":.075,"oleo":"#D9A03A"}},
 visual=[p("coxinha_casa~",-.045,.012,.01,10),p("coxinha_casa~",.045,.012,.012,50),p("coxinha_casa~",0,.012,-.032,100)],mao=["coxinha_casa_pronto",.8])
rec("falafel_pita",F,"arabe",30,2,["falafel","pita","salada","tahine"],["moldar","fritar","empratar"],louca="prato_raso",base=["falafel"],
 lugares={"pita":[0,.02,.012,0],"salada":[-.01,-.015,.05,0],"tahine":[.098,-.045,.012,0]},
 cfg={"moldar":{"n":3,"apertos":2,"faixa":[.42,.62],"de":"falafel_cru","ate":"falafel_cru","e":1.25,"txt":"falafel"},
      "fritar":{"n":3,"modelo":"falafel","tempo":4.0,"margem":2.8,"vira":1,"raio":.07,"oleo":"#D9A03A"},
      "empratar":{"cena":[p("prato_raso"),p("falafel~",-.085,.012,-.04),p("falafel~",-.05,.012,-.075,60),p("falafel~",0,.012,-.085,100)]}},
 visual=[p("falafel~",-.085,.012,-.04),p("falafel~",-.05,.012,-.075,60),p("falafel~",0,.012,-.085,100)],mao=["falafel_pronto",.9])
rec("churros_doce_leite",F,"espanha",28,3,["massa_churro","doce_leite"],["espremer","fritar","empanar","empratar"],louca="cesta_papel",base=["massa_churro"],
 lugares={"doce_leite":[.055,.0,.012,0]},
 cfg={"espremer":{"n":3,"marcas":[.105,.125,.115],"modelo":"churro_cru","oleo":"#D9A03A"},
      "fritar":{"n":3,"modelo":"churro","tempo":3.6,"margem":2.6,"vira":1,"raio":.055,"fila":1,"oleo":"#D9A03A"},
      "empanar":{"n":3,"tigelas":["tigela_canela"],"de":"churro_pronto","ate":["churro_acucar"],"txt":"canela"},
      "empratar":{"cena":[p("cesta_papel"),p("churro_acucar",-.035,.014,-.03,8),p("churro_acucar",-.03,.014,0,-4),p("churro_acucar",-.035,.014,.03,5)]}},
 visual=[p("churro_acucar",-.035,.014,-.03,8),p("churro_acucar",-.03,.014,0,-4),p("churro_acucar",-.035,.014,.03,5)],mao=["churro_acucar",.8])
rec("tempura_camarao",F,"japao",38,2,["camarao_empanar","limao","shoyu"],["empanar","fritar","empratar"],louca="prato_ardosia",base=["camarao_empanar"],
 lugares={"limao":[-.10,.045,.012,20],"shoyu":[.10,-.01,.012,0]},modelos={"shoyu":"tentsuyu_potinho"},
 cfg={"empanar":{"n":3,"tigelas":["tigela_tempura"],"de":"camarao_cru","ate":["tempura_cru"],"max":1.7,"ed":1.3,"txt":"tempura"},
      "fritar":{"n":3,"modelo":"tempura","tempo":4.2,"margem":2.0,"vira":0,"raio":.06,"oleo":"#E3B24A"},
      "empratar":{"cena":[p("prato_ardosia"),p("tempura~",-.05,.012,0,12),p("tempura~",-.005,.012,.005,0),p("tempura~",.04,.012,0,-10)]}},
 visual=[p("tempura~",-.05,.012,0,12),p("tempura~",-.005,.012,.005,0),p("tempura~",.04,.012,0,-10)],mao=["tempura_pronto",.8])
rec("acaraje",F,"brasil",32,3,["massa_acaraje","vatapa","camarao_seco","vinagrete"],["moldar","fritar","empratar"],louca="cesta_papel",base=["massa_acaraje"],
 lugares={"vatapa":[0,0,.052,0],"vinagrete":[-.018,.012,.064,0],"camarao_seco":[.018,-.006,.066,30]},
 cfg={"moldar":{"n":2,"apertos":3,"faixa":[.45,.68],"de":"acaraje_cru","ate":"acaraje_cru","e":1.0,"txt":"acaraje"},
      "fritar":{"n":2,"modelo":"acaraje","tempo":5.0,"margem":3.2,"vira":1,"raio":.07,"oleo":"#D9581A","txt":"dende"},
      "empratar":{"cena":[p("cesta_papel"),p("acaraje_aberto",0,.012,0,0,1.25)]}},
 visual=[p("acaraje_aberto",0,.012,0,0,1.25)],mao=["acaraje_pronto",.7])
# --- sushi
rec("onigiri",S,"japao",24,3,["arroz_sushi","nori","gergelim"],["moldar","empratar","polvilhar"],louca="tabua_sushi",base=["arroz_sushi"],
 lugares={"nori":[0,.0,.030,0]},modelos={"nori":"onigiri_alga"},
 cfg={"moldar":{"n":2,"apertos":3,"faixa":[.48,.68],"de":"arroz_sushi_monte","ate":"onigiri_arroz","e":1.0,"txt":"onigiri"},
      "empratar":{"cena":[p("tabua_sushi"),p("onigiri_arroz",-.055,.030,0,12),p("onigiri_arroz",.055,.030,0,-12)],"ings":["nori"]},
      "polvilhar":{"ing":"gergelim","cor":"#3A2A1E","grao":.0026,"raio":.04,"y":.105,"cena":[p("tabua_sushi"),"@visual"],"modelo":"gergelim_potinho","txt":"gergelim","opcional":1}},
 fixo_lugar={"nori":[-.055,0,.030,12]},copias={"nori":[.11,0,-24]},
 visual=[p("onigiri_arroz",-.055,.030,0,12),p("onigiri_arroz",.055,.030,0,-12),p("@pitadas")],mao=["onigiri_arroz",.7])
rec("hossomaki_pepino",S,"japao",30,3,["arroz_sushi","nori","pepino"],["espalhar","empratar","enrolar","fatiar"],louca="tabua_sushi",base=["arroz_sushi","nori"],
 lugares={"pepino":[0,.025,.017,0]},
 cfg={"espalhar":{**FOLHA,"cena":E1+[p("nori_folha",y=.009)]},"empratar":{"cena":E1+[p("nori_folha",y=.009),"@folha"],"txt":"recheio"},
      "enrolar":{"tipo":"rolo","fundo":.19,"largo":.21,"raio":.017,"cor":"#1F3326","cena":E1+[p("nori_folha",y=.009),"@folha","@montado"]},
      "fatiar":{"pecas":6,"alvo":"rolo","cena":[]}},
 rolo={"raio":.017,"fora":"nori","recheio":["#7CB45A"]},visual=["@pecas",p("wasabi_bolinha",.115,.030,.035),p("gengibre_monte",.112,.030,-.03)],mao=["@peca",1])
rec("nigiri_salmao",S,"japao",36,3,["arroz_sushi","salmao","gengibre"],["fatiar","moldar","empratar"],louca="tabua_sushi",base=["arroz_sushi","salmao"],
 lugares={"gengibre":[.108,-.03,.030,0]},
 cfg={"fatiar":{"pecas":4,"alvo":"salmao","cena":[]},"moldar":{"n":3,"apertos":2,"faixa":[.26,.44],"de":"arroz_sushi_monte","ate":"arroz_sushi_bolinho","e":1.2,"ed":.55,"txt":"nigiri"},
      "empratar":{"cena":[p("tabua_sushi")]+[p("arroz_sushi_bolinho",x,.030,.0,90) for x in(-.08,-.02,.04)]+[p("salmao_fatia",x,.052,.0,90) for x in(-.08,-.02,.04)]}},
 visual=[p("arroz_sushi_bolinho",x,.030,.0,90,1.1) for x in(-.08,-.02,.04)]+[p("salmao_fatia",x,.054,.0,90,1.1) for x in(-.08,-.02,.04)]+[p("wasabi_bolinha",.115,.030,.03)],mao=["@nigiri",1])
rec("sashimi_salmao",S,"japao",36,2,["salmao","gengibre","shoyu"],["fatiar","empratar"],louca="prato_ardosia",base=["salmao"],
 lugares={"gengibre":[.09,-.04,.012,0],"shoyu":[.095,.03,.012,0]},modelos={"shoyu":"tentsuyu_potinho"},
 cfg={"fatiar":{"pecas":6,"alvo":"salmao","cena":[]},"empratar":{"cena":[p("prato_ardosia"),"@fatias"]}},
 visual=["@fatias"],mao=["salmao_fatia",1.1])
rec("temaki_salmao",S,"japao",42,3,["nori","arroz_sushi","salmao","cream_cheese"],["espalhar","empratar","enrolar"],louca="",base=["nori","arroz_sushi"],
 lugares={"salmao":[-.02,.012,.017,0],"cream_cheese":[-.01,-.022,.017,0]},modelos={"salmao":"salmao_fatia"},escalas={"salmao":1.6},
 cfg={"espalhar":{**FOLHA,"meia":1,"cena":E1+[p("nori_folha",y=.009)]},"empratar":{"cena":E1+[p("nori_folha",y=.009),"@folha"],"txt":"recheio"},
      "enrolar":{"tipo":"cone","fundo":.19,"largo":.21,"raio":.03,"cor":"#1F3326","final":"temaki_pronto","cena":E1+[p("nori_folha",y=.009),"@folha","@montado"],"txt":"temaki"}},
 visual=[p("temaki_suporte"),p("temaki_pronto",0,.02,0)],mao=["temaki_pronto",.8],esconde=1)
rec("uramaki_california",S,"japao",56,2,["arroz_sushi","nori","gergelim","kani","abacate","pepino"],["espalhar","polvilhar","empratar","enrolar","fatiar"],louca="tabua_sushi",base=["arroz_sushi","nori"],
 lugares={"kani":[0,.03,.012,0],"abacate":[0,.0,.012,0],"pepino":[0,-.028,.012,0]},
 cfg={"espalhar":{**FOLHA,"cena":E1+[p("nori_folha",y=.009)]},
      "polvilhar":{"ing":"gergelim","cor":"#C99A4B","grao":.003,"raio":.07,"y":.02,"cena":E1+[p("nori_folha",y=.009),"@folha"],"modelo":"gergelim_potinho","txt":"gergelim","opcional":1},
      "empratar":{"cena":E1+[p("nori_folha",y=.010)],"txt":"uramaki","ings":["kani","abacate","pepino"]},
      "enrolar":{"tipo":"rolo","fundo":.19,"largo":.21,"raio":.024,"cor":"#FBF8F0","cena":E1+[p("nori_folha",y=.010),"@montado"]},"fatiar":{"pecas":8,"alvo":"rolo","cena":[]}},
 rolo={"raio":.024,"fora":"arroz","recheio":["#F2603F","#B8CF5E","#7CB45A"]},visual=["@pecas",p("wasabi_bolinha",.118,.030,.035),p("gengibre_monte",.115,.030,-.03)],mao=["@peca",1],esconde=1)
# --- massas
def massa(id,cozinha,preco,peso,ings,passos,ninho,**k): rec(id,M,cozinha,preco,peso,ings,passos,**k)
COZER={"tempo":7.0,"margem":3.2,"solto":"espaguete_solto","cru":"espaguete_cru"}
RALAR={"ing":"pecorino","modelo":"pecorino_pedaco","cor":"#FBEFC4"}
def ninho(m): return {"onde":"prato","ninho":m,"segundos":3.6,"lento":2.6,"rapido":7.0,"txt":"ninho","cena":[p("prato_fundo")]}
rec("espaguete_pomodoro",M,"italia",34,3,["espaguete","molho_pomodoro","pecorino"],["cozer","saltear","ninho","ralar"],louca="prato_fundo",base=["espaguete"],
 cfg={"cozer":COZER,"saltear":{"modo":"fogo","itens":["molho_pomodoro"],"saltos":4,"vaso":"loja:frigideira_grande","comida":["espaguete_solto","ninho_pomodoro"],"txt":"pomodoro"},"ninho":ninho("ninho_pomodoro"),
      "ralar":{**RALAR,"cena":[p("prato_fundo"),p("ninho_pomodoro",0,.014,0)]}},
 visual=[p("ninho_pomodoro",0,.014,0),p("@pitadas")],mao=["@garfo","ninho_pomodoro"])
rec("espaguete_pesto",M,"italia",38,2,["espaguete","pesto","pecorino"],["cozer","saltear","ninho","ralar"],louca="prato_fundo",base=["espaguete"],
 cfg={"cozer":COZER,"saltear":{"modo":"frio","itens":["pesto"],"saltos":4,"vaso":"tigela_asinhas","prato":1,"comida":["espaguete_solto","ninho_pesto"],"txt":"pesto"},"ninho":ninho("ninho_pesto"),
      "ralar":{**RALAR,"cena":[p("prato_fundo"),p("ninho_pesto",0,.014,0)]}},
 visual=[p("ninho_pesto",0,.014,0),p("@pitadas")],mao=["@garfo","ninho_pesto"])
rec("carbonara",M,"italia",52,2,["guanciale","espaguete","gema_pecorino","pecorino"],["dourar","cozer","saltear","ninho","ralar"],louca="prato_fundo",base=["guanciale","espaguete"],
 cfg={"dourar":{"n":4,"modelo":"guanciale_cubo","tempo":4.2,"margem":2.6,"vira":1,"raio":.07,"frigideira":1,"e":1.7,"txt":"guanciale"},"cozer":COZER,
      "saltear":{"modo":"esfria","itens":["gema_pecorino"],"saltos":4,"vaso":"loja:frigideira_grande","comida":["espaguete_solto","ninho_carbonara"],"txt":"carbonara"},"ninho":ninho("ninho_carbonara"),
      "ralar":{**RALAR,"cena":[p("prato_fundo"),p("ninho_carbonara",0,.014,0)]}},
 visual=[p("ninho_carbonara",0,.014,0),p("@pitadas")],mao=["@garfo","ninho_carbonara"])
rec("nhoque_sugo",M,"italia",40,2,["nhoque","molho_pomodoro","pecorino"],["cozer","saltear","ralar"],louca="prato_fundo",base=["nhoque"],
 cfg={"cozer":{"boia":7,"modelo":"nhoque_unidade","e":1.7,"txt":"nhoque"},"saltear":{"modo":"fogo","itens":["molho_pomodoro"],"saltos":3,"vaso":"loja:frigideira_grande","comida":["nhoque_monte","nhoque_monte"],"txt":"pomodoro"},
      "ralar":{**RALAR,"cena":[p("prato_fundo"),p("nhoque_monte",0,.014,0,0,1.1)]}},
 visual=[p("nhoque_monte",0,.014,0,0,1.1),p("@pitadas")],mao=["@garfo","nhoque_unidade"])
rec("lamen",M,"japao",52,2,["macarrao_lamen","caldo_lamen","chashu","ovo_ajitama","nori","cebolinha"],["cozer","concha","empratar"],louca="tigela_sopa",base=["macarrao_lamen","caldo_lamen"],
 lugares={"chashu":[-.028,.022,.066,-20],"ovo_ajitama":[.034,.03,.062,0],"nori":[.052,-.03,.062,0],"cebolinha":[-.004,-.034,.064,0]},modelos={"nori":"nori_quadrado"},copias={"chashu":[-.012,-.03]},
 cfg={"cozer":{**COZER,"tempo":4.6,"margem":2.2,"solto":"lamen_ninho","cru":"lamen_ninho","txt":"lamen"},"concha":{"caldo":"#B8722C"},
      "empratar":{"cena":[p("tigela_sopa"),"@caldo",p("lamen_ninho",0,.040,0,0,1.0)],"ings":["chashu","ovo_ajitama","nori","cebolinha"]}},
 caldo="#B8722C",visual=["@caldo",p("lamen_ninho",0,.040,0,0,1.0)],mao=["@garfo","lamen_ninho"])
# --- wok
rec("arroz_frito",W,"china",36,3,["arroz","camarao","ovo_mexido","ervilha","shoyu"],["saltear","empratar"],louca="prato_raso",base=[],
 cfg={"saltear":{"modo":"wok","itens":["arroz","camarao","ovo_mexido","ervilha","shoyu"],"saltos":6,"vaso":"loja:wok","comida":["arroz_monte","arroz_frito_monte"],"txt":"wok"},
      "empratar":{"cena":[p("prato_raso")],"servir":"arroz_frito_monte","txt":"servir"}},
 visual=[p("arroz_frito_monte",0,.012,0,0,1.15)],mao=["@garfo","arroz_frito_monte"],esconde=1)
rec("yakisoba",W,"china",40,3,["macarrao_yakisoba","carne_tirinhas","brocolis","cenoura","repolho","shoyu"],["saltear","empratar"],louca="",base=[],
 cfg={"saltear":{"modo":"wok","itens":["carne_tirinhas","brocolis","cenoura","repolho","macarrao_yakisoba","shoyu"],"saltos":7,"vaso":"loja:wok","comida":["carne_tirinhas_pronto","yakisoba_monte"],"txt":"wok"},
      "empratar":{"cena":[p("caixinha_yakisoba",e=1.5)],"servir":"yakisoba_monte","txt":"servir","ys":.10}},
 visual=[p("caixinha_yakisoba",e=1.5),p("yakisoba_monte",0,.115,0,0,.8)],mao=["@garfo","yakisoba_monte"],esconde=1)
rec("bibimbap",W,"coreia",52,2,["arroz","bulgogi","espinafre","broto_feijao","cenoura_tirinhas","ovo_bibimbap","gochujang"],["saltear","empratar","regar"],louca="tigela_pedra",base=["arroz"],
 lugares={"bulgogi":[-.036,.026,.070,20],"espinafre":[-.036,-.03,.070,-20],"broto_feijao":[.036,-.03,.070,20],"cenoura_tirinhas":[.036,.026,.070,-20],"ovo_bibimbap":[0,0,.084,0]},escalas={"ovo_bibimbap":.8},
 cfg={"saltear":{"modo":"wok","itens":["bulgogi"],"saltos":4,"vaso":"loja:wok","comida":["bulgogi_monte","bulgogi_monte"],"e":2.0,"txt":"wok"},
      "empratar":{"cena":[p("tigela_pedra"),p("arroz_monte",0,.034,0,0,1.2)],"ings":["bulgogi","espinafre","broto_feijao","cenoura_tirinhas","ovo_bibimbap"]},
      "regar":{"ing":"gochujang","cor":"#B7261B","raio":.056,"y":.092,"cena":["@prato"],"modelo":"gochujang_potinho"}},
 visual=[p("arroz_monte",0,.034,0,0,1.2)],mao=["@colher","#C9502B"])
# --- chef
rec("caldo_verde",C,"portugal",30,2,["batata","couve","paio"],["panela","mexer","concha","empratar"],louca="tigela_sopa",base=[],caldo="#B9C27A",
 lugares={"couve":[-.018,-.012,.058,0],"paio":[.034,.028,.060,0]},copias={"paio":[-.012,.026]},
 cfg={"panela":{"ings":["batata"],"outros":["cenoura","abobora"],"minimo":1},"mexer":{"txt":"bater"},"empratar":{"cena":[p("tigela_sopa"),"@caldo"],"ings":["couve","paio"]}},
 visual=["@caldo"],mao=["@colher","#B9C27A"])
rec("sopa_cebola",C,"franca",36,2,["cebola_sopa","torrada","gruyere"],["mexer","concha","empratar","macarico"],louca="tigela_sopa",base=["cebola_sopa"],caldo="#A5672B",
 lugares={"torrada":[0,.0,.060,10],"gruyere":[0,0,.074,0]},escalas={"torrada":1.7,"gruyere":1.6},
 cfg={"mexer":{"vaso":"loja:frigideira_grande","raio":.13,"liquido":["#F2E3BA","#8A4A1E"],"alto":.016,"pedacos":"cebola_fatiada_monte","segundos":7.0,"lento":1.2,"rapido":4.2,"txt":"cebola"},
      "empratar":{"cena":[p("tigela_sopa"),"@caldo"]},"macarico":{"raio":.056,"y":.098,"cores":["#F2D27A","#B9641E","#2A1710"],"cena":[p("tigela_sopa"),"@caldo","@montado"],"txt":"gratinar"}},
 visual=["@caldo",p("@macarico",y=.099)],mao=["@colher","#A5672B"])
rec("feijoada",C,"brasil",46,3,["feijao_preto","carne_seca","paio","arroz","couve","farofa","laranja"],["panela","mexer","empratar"],louca="prato_raso",base=[],caldo="#2E1A17",
 lugares={"arroz":[-.052,-.05,.010,0],"couve":[.005,.075,.010,0],"farofa":[-.076,.036,.010,0],"laranja":[.10,.03,.012,60]},
 cfg={"panela":{"ings":["feijao_preto","carne_seca","paio"],"outros":["feijao","cenoura"],"minimo":2},"mexer":{"segundos":7.0,"txt":"feijoada"},
      "empratar":{"cena":[p("prato_raso"),p("feijao_preto_monte",.05,.010,-.038,0,1.1)],"ings":["arroz","couve","farofa","laranja"]}},
 visual=[p("feijao_preto_monte",.05,.010,-.038,0,1.1)],mao=["@garfo","feijao_preto_monte"])
rec("frango_curry",C,"india",44,2,["frango_cubo","especiarias","leite_coco","arroz","naan"],["panela","mexer","empratar"],louca="prato_raso",base=[],caldo="#E08A26",
 lugares={"arroz":[-.052,-.045,.010,0],"naan":[-.03,.068,.012,-12]},
 cfg={"panela":{"ings":["especiarias","frango_cubo","leite_coco"],"primeiro":"especiarias","txt":"curry","outros":["frango_cozido","abobora"],"minimo":2},"mexer":{"segundos":6.0,"txt":"curry"},
      "empratar":{"cena":[p("prato_raso"),p("curry_monte",.05,.010,-.02,0,1.05)],"ings":["arroz","naan"]}},
 visual=[p("curry_monte",.05,.010,-.02,0,1.05)],mao=["@garfo","curry_monte"])
rec("moqueca_baiana",C,"brasil",62,2,["vinagrete","peixe_posta","leite_coco","dende","cheiro_verde"],["panela","mexer","verde"],louca="panela_barro",base=[],caldo="#EE9A3A",
 cfg={"panela":{"ings":["vinagrete","peixe_posta","leite_coco","dende"],"outros":["abobora"],"minimo":3},"mexer":{"segundos":5.5,"lento":.7,"rapido":2.3,"txt":"moqueca"},"verde":{"y":.094,"raio":.07}},
 visual=[p("moqueca_caldo"),p("@pitadas")],mao=["@colher","#EE9A3A"])

# --- segunda leva
DOBRA={"dobras":1,"raio":.125,"g":-90}
rec("panquecas",DI,"eua",28,3,["massa_panqueca","manteiga","xarope_bordo"],["fritar","camadas","regar"],louca="prato_sobremesa",base=["massa_panqueca","manteiga"],
 cfg={"fritar":{"n":3,"modelo":"panqueca","tempo":4.4,"margem":2.4,"vira":1,"raio":.095,"chapa":1,"e":.8,"txt":"panqueca"},
      "camadas":{"camadas":["panqueca_pronto","panqueca_pronto","panqueca_pronto","manteiga_cubo"],"altos":[.016,.016,.016,.02],"y":.012,"cena":[p("prato_sobremesa")],"txt":"panqueca"},
      "regar":{"ing":"xarope_bordo","cor":"#B8601C","raio":.045,"y":.064,"cena":["@prato"],"modelo":"xarope_bordo_garrafa","txt":"xarope"}},
 visual=["@camadas"],mao=["@garfo","panqueca_pronto"])
rec("empanada_saltena",F,"argentina",34,3,["massa_empanada","carne_empanada","chimichurri"],["dobrar","pregas","fritar","empratar"],louca="cesta_papel",base=["massa_empanada","carne_empanada"],
 lugares={"chimichurri":[.068,.0,.012,0]},
 cfg={"dobrar":{**DOBRA,"cor":"#F0D9A6","final":"empanada_lisa","ex":1.6,"recheio":[p("recheio_empanada_monte",-.05,.006,0,90,1.5)],"txt":"empanada"},
      "pregas":{"n":8,"de":"empanada_lisa","ate":"empanada_cru","largo":.140,"z0":-.036,"fundo":.070,"e":1.8,"alto":.30,"cor":"#EBCF96","txt":"empanada"},
      "fritar":{"n":2,"modelo":"empanada","tempo":4.4,"margem":2.8,"vira":1,"raio":.055,"fila":1,"oleo":"#D9A03A","e":.95,"txt":"empanada"},
      "empratar":{"cena":[p("cesta_papel"),p("empanada~",-.03,.014,-.030,6,.85),p("empanada~",-.03,.018,.028,-4,.85)]}},
 visual=[p("empanada~",-.03,.014,-.030,6,.85),p("empanada~",-.03,.018,.028,-4,.85)],mao=["empanada_pronto",.6])
rec("ceviche",S,"peru",44,2,["peixe_branco","limao","cebola_roxa","batata_doce","choclo"],["fatiar","moldar","empratar"],louca="prato_fundo",base=["peixe_branco","limao"],
 lugares={"cebola_roxa":[0,-.004,.044,20],"batata_doce":[-.066,.012,.034,70],"choclo":[.064,.012,.034,-20]},
 cfg={"fatiar":{"pecas":6,"alvo":"peixe","bloco":"peixe_branco_bloco","cena":[],"txt":"peixe"},
      "moldar":{"n":3,"apertos":1,"faixa":[.50,.70],"de":"limao_metade","ate":"limao_espremido","e":1.0,"pinga":"#E3EDA0","txt":"limao"},
      "empratar":{"cena":[p("prato_fundo"),p("ceviche_base",0,.014,0)],"ings":["cebola_roxa","batata_doce","choclo"]}},
 visual=[p("ceviche_base",0,.014,0)],mao=["@garfo","ceviche_base"])
rec("souvlaki",DI,"grecia",40,2,["espetinho","oregano_grego","pao_sirio","cebola_roxa","tzatziki"],["polvilhar","fritar","empratar","regar"],louca="prato_raso",base=["espetinho","pao_sirio"],
 lugares={"cebola_roxa":[-.045,.062,.016,10]},
 cfg={"polvilhar":{"ing":"oregano_grego","cor":"#6E8038","grao":.0028,"raio":.062,"y":.033,"cena":[p("espetinho_cru",0,.0,-.026),p("espetinho_cru",0,.0,.026)],"modelo":"oregano_potinho","txt":"oregano"},
      "fritar":{"n":2,"modelo":"espetinho","tempo":4.6,"margem":2.8,"vira":1,"raio":.07,"fila":1,"chapa":1,"txt":"espetinho"},
      "empratar":{"cena":[p("prato_raso"),p("pao_sirio",-.01,.011,.01,0,.92),p("espetinho~",0,.018,-.040,8),p("espetinho~",.005,.018,.004,-5)],"ings":["cebola_roxa"]},
      "regar":{"ing":"tzatziki","cor":"#F6FAF0","raio":.042,"y":.052,"cena":["@prato"],"modelo":"tzatziki_potinho","txt":"tzatziki"}},
 visual=[p("pao_sirio",-.01,.011,.01,0,.92),p("espetinho~",0,.018,-.040,8),p("espetinho~",.005,.018,.004,-5)],mao=["espetinho_pronto",.7])
rec("jiaozi",W,"china",36,3,["massa_jiaozi","carne_jiaozi","shoyu"],["dobrar","pregas","abafar","empratar"],louca="prato_ardosia",base=["massa_jiaozi","carne_jiaozi"],
 lugares={"shoyu":[.095,.02,.012,0]},modelos={"shoyu":"tentsuyu_potinho"},
 cfg={"dobrar":{**DOBRA,"cor":"#F6EBD2","final":"jiaozi_liso","ex":2.7,"recheio":[p("recheio_jiaozi_monte",-.05,.006,0,90,2.2)],"txt":"jiaozi"},
      "pregas":{"n":6,"de":"jiaozi_liso","ate":"jiaozi_cru","largo":.062,"z0":-.007,"fundo":.003,"e":3.0,"alto":.98,"cor":"#F3E4C4","txt":"jiaozi"},
      "abafar":{"n":5,"modelo":"jiaozi","agua":1,"tempo":4.2,"margem":1.8,"alto":.050,"e":.98,"raio":.155,"txt":"jiaozi"},
      "empratar":{"cena":[p("prato_ardosia")]+[p("jiaozi_pronto",-.085+.036*k,.012,-.008+.008*(k%2),78) for k in range(5)]}},
 visual=[p("jiaozi_pronto",-.085+.036*k,.012,-.008+.008*(k%2),78) for k in range(5)],mao=["jiaozi_pronto",.8])
rec("pad_thai",W,"tailandia",44,2,["macarrao_arroz","camarao","ovo_mexido","tamarindo","broto_feijao","limao","amendoim"],["saltear","servir","empratar","polvilhar"],louca="prato_raso",base=[],
 lugares={"broto_feijao":[-.072,.040,.012,25],"limao":[.080,.040,.012,-20]},
 cfg={"saltear":{"modo":"wok","itens":["camarao","ovo_mexido","macarrao_arroz","tamarindo"],"saltos":6,"vaso":"loja:wok","comida":["macarrao_arroz_ninho","padthai_monte"],"txt":"wok"},
      "servir":{"cena":[p("prato_raso")],"servir":"padthai_monte"},
      "empratar":{"cena":[p("prato_raso"),p("padthai_monte",0,.012,-.012,0,1.05)],"ings":["broto_feijao","limao"]},
      "polvilhar":{"ing":"amendoim","opcional":1,"cor":"#D9A45B","grao":.0044,"raio":.05,"y":.068,"cena":["@prato"],"modelo":"amendoim_potinho","txt":"amendoim"}},
 visual=[p("padthai_monte",0,.012,-.012,0,1.05),p("@pitadas")],mao=["@garfo","padthai_monte"])
rec("jollof",C,"africa_ocidental",40,3,["tomate","cebola","especiarias","arroz","banana_terra"],["panela","mexer","abafar","empratar"],louca="prato_raso",base=[],caldo="#D4481C",modelos={"tomate":"tomate_fatia","cebola":"cebola_fatia"},
 lugares={"banana_terra":[.004,.074,.012,0]},
 cfg={"panela":{"ings":["tomate","cebola","especiarias","arroz"],"primeiro":"tomate","ultimo":"arroz","txt":"jollof","outros":["feijao","leite_coco"],"minimo":3},"mexer":{"segundos":6.0,"lento":1.4,"rapido":4.0,"txt":"jollof"},
      "abafar":{"panela":1,"abre":[p("jollof_monte",0,.098,0,0,2.2)],"tempo":4.8,"margem":1.7,"alto":.150,"e":1.10,"raio":.175,"txt":"jollof"},
      "empratar":{"cena":[p("prato_raso"),p("jollof_monte",0,.010,-.022,0,1.15)],"ings":["banana_terra"]}},
 visual=[p("jollof_monte",0,.010,-.022,0,1.15)],mao=["@garfo","jollof_monte"])
rec("pho",M,"vietna",52,2,["macarrao_arroz","caldo_pho","carne_fina","ervas_pho","broto_feijao","limao"],["cozer","empratar","concha"],louca="tigela_sopa",base=["macarrao_arroz","caldo_pho"],
 lugares={"carne_fina":[-.026,.024,.060,-20],"ervas_pho":[.036,.022,.062,10],"broto_feijao":[-.004,-.044,.062,0],"limao":[.052,-.024,.060,30]},escalas={"limao":.7},escalda={"carne_fina":"carne_fina_cozida"},
 cfg={"cozer":{**COZER,"tempo":3.2,"margem":1.8,"solto":"macarrao_arroz_ninho","cru":"macarrao_arroz_ninho","txt":"pho"},
      "empratar":{"cena":[p("tigela_sopa"),p("macarrao_arroz_ninho",0,.034,0,0,1.0)],"ings":["carne_fina","ervas_pho","broto_feijao","limao"],"txt":"pho"},
      "concha":{"caldo":"#D9A65A","cena":[p("macarrao_arroz_ninho",0,.034,0,0,1.0),"@montado"],"txt":"pho"}},
 caldo="#D9A65A",visual=["@caldo",p("macarrao_arroz_ninho",0,.036,0,0,1.0)],mao=["@garfo","macarrao_arroz_ninho"])

# --- terceira leva
rec("quesadilla",DI,"mexico",30,3,["tortilha","queijo_oaxaca","jalapeno"],["virar","empratar","dobrar"],louca="prato_raso",base=["tortilha"],
 lugares={"queijo_oaxaca":[-.048,-.016,.010,80],"jalapeno":[-.044,.048,.012,0]},escalas={"queijo_oaxaca":1.35},
 cfg={"virar":{"n":1,"modelo":"tortilha","fixo":1,"tempo":3.4,"margem":2.4,"vira":1,"raio":0,"chapa":1,"txt":"tortilha","ex":1.6},
      "empratar":{"cena":[p("prato_raso"),p("tortilha",0,.010,0,0,1.62)],"txt":"recheio"},
      "dobrar":{"dobras":1,"raio":.105,"cor":"#EFD08A","final":"quesadilla_dobrada","ex":1.05,"g":-90,"txt":"quesadilla"}},
 visual=[p("quesadilla_dobrada",0,.012,0,-12,1.05)],mao=["quesadilla_dobrada",.55],esconde=1)
rec("tortilla_espanhola",C,"espanha",34,3,["batata_lascas","ovo_batido","aioli"],["mexer","fritar","regar"],louca="prato_raso",base=["batata_lascas","ovo_batido"],
 cfg={"mexer":{"vaso":"loja:frigideira_grande","raio":.118,"liquido":["#FBE08A","#EDB93F"],"alto":.017,"junto":1,"pedacos":"batata_lascas_monte","segundos":5.0,"lento":1.2,"rapido":4.4,"txt":"tortilla"},
      "fritar":{"n":1,"modelo":"tortilla_esp","tempo":5.0,"margem":2.4,"vira":1,"raio":0,"frigideira":1,"e":1.0,"txt":"tortilla"},
      "regar":{"ing":"aioli","cor":"#FBF3D6","raio":.052,"y":.050,"cena":["@prato"],"modelo":"aioli_potinho","txt":"aioli"}},
 visual=[p("tortilla_esp~",0,.012,0)],mao=["@garfo","tortilla_esp_pronto"])
rec("kimbap",S,"coreia",50,2,["arroz_sushi","nori","espinafre","cenoura_tirinhas","danmuji","gergelim"],["espalhar","empratar","enrolar","fatiar","polvilhar"],louca="tabua_sushi",base=["arroz_sushi","nori"],
 lugares={"espinafre":[0,.030,.017,0],"cenoura_tirinhas":[0,.004,.017,0],"danmuji":[0,-.022,.017,0]},modelos={"espinafre":"espinafre_tira","cenoura_tirinhas":"cenoura_tira"},
 cfg={"espalhar":{**FOLHA,"cena":E1+[p("nori_folha",y=.009)]},"empratar":{"cena":E1+[p("nori_folha",y=.009),"@folha"],"ings":["espinafre","cenoura_tirinhas","danmuji"],"txt":"recheio"},
      "enrolar":{"tipo":"rolo","fundo":.19,"largo":.21,"raio":.024,"cor":"#1F3326","cena":E1+[p("nori_folha",y=.009),"@folha","@montado"]},"fatiar":{"pecas":8,"alvo":"rolo","cena":[]},
      "polvilhar":{"ing":"gergelim","cor":"#F1DDB0","grao":.0026,"raio":.075,"y":.078,"cena":[p("tabua_sushi"),"@pecas"],"modelo":"gergelim_potinho","txt":"gergelim","opcional":1}},
 rolo={"raio":.024,"fora":"nori","recheio":["#3F8F3A","#E9812F","#F5D233"]},visual=["@pecas",p("@pitadas")],mao=["@peca",1],esconde=1)
rec("pastel_nata",D,"portugal",28,3,["massa_folhada","creme_nata","canela"],["moldar","macarico","polvilhar"],louca="prato_sobremesa",base=["massa_folhada","creme_nata"],
 cfg={"moldar":{"n":1,"apertos":4,"faixa":[.48,.70],"de":"massa_folhada_rolinho","ate":"nata_forminha","e":1.6,"ed":.62,"txt":"folhada"},
      "macarico":{"raio":.046,"y":.0495,"cores":["#F8DD80","#C9701E","#2A1710"],"manchas":1,"cena":[p("prato_sobremesa"),p("nata_forminha",0,.012,0)],"txt":"nata"},
      "polvilhar":{"ing":"canela","cor":"#8A4A22","grao":.0024,"raio":.036,"y":.052,"cena":[p("prato_sobremesa"),"@prato"],"modelo":"loja:peneirinha","txt":"canela","opcional":1}},
 visual=[p("nata_forminha",0,.012,0),p("@macarico",y=.0495),p("@pitadas")],mao=["nata_forminha",.6])
rec("samosa",F,"india",32,3,["massa_samosa","batata_ervilha","tamarindo"],["dobrar","fritar","empratar"],louca="cesta_papel",base=["massa_samosa","batata_ervilha"],
 lugares={"tamarindo":[.068,.0,.012,0]},
 cfg={"dobrar":{"dobras":2,"raio":.125,"cor":"#F0DDB0","final":"samosa_cru","ex":1.7,"recheio":[p("batata_ervilha_monte",-.05,.006,-.03,90,1.2)],"txt":"samosa"},
      "fritar":{"n":2,"modelo":"samosa","tempo":6.4,"margem":3.0,"vira":1,"raio":.055,"fila":1,"oleo":"#D9A03A","e":1.1,"txt":"samosa"},
      "empratar":{"cena":[p("cesta_papel"),p("samosa~",-.035,.014,-.036,12),p("samosa~",-.030,.016,.034,-20)]}},
 visual=[p("samosa~",-.035,.014,-.036,12),p("samosa~",-.030,.016,.034,-20)],mao=["samosa_pronto",.8])
rec("lomo_saltado",W,"peru",46,2,["carne_tirinhas","cebola_roxa","tomate","shoyu","batata","arroz"],["saltear","servir","empratar"],louca="prato_raso",base=[],
 lugares={"batata":[-.062,.048,.012,30],"arroz":[.064,.044,.012,-20]},modelos={"batata":"fritas_lomo_monte","tomate":"tomate_fatia"},
 cfg={"saltear":{"modo":"wok","itens":["carne_tirinhas","cebola_roxa","tomate","shoyu"],"saltos":6,"vaso":"loja:wok","comida":["carne_tirinhas_pronto","lomo_monte"],"txt":"wok"},
      "servir":{"cena":[p("prato_raso")],"servir":"lomo_monte"},
      "empratar":{"cena":[p("prato_raso"),p("lomo_monte",0,.012,-.034,0,.95)],"ings":["batata","arroz"]}},
 visual=[p("lomo_monte",0,.012,-.034,0,.95)],mao=["@garfo","lomo_monte"])
rec("goi_cuon",S,"vietna",44,2,["papel_arroz","camarao","macarrao_arroz","ervas_pho","amendoim"],["empratar","enrolar","polvilhar"],louca="prato_ardosia",base=["papel_arroz"],
 lugares={"camarao":[-.045,.034,.008,0],"macarrao_arroz":[.0,.030,.006,0],"ervas_pho":[.052,.030,.008,20]},escalas={"macarrao_arroz":.55},copias={"camarao":[.0,-.045]},
 cfg={"empratar":{"cena":[p("papel_arroz",0,.003,0,0,1.05)],"ings":["camarao","macarrao_arroz","ervas_pho"],"txt":"recheio"},
      "enrolar":{"tipo":"rolo","fundo":.21,"largo":.17,"raio":.022,"cor":"#F4F2EA","cena":[p("papel_arroz",0,.003,0,0,1.05),"@montado"],"txt":"goi"},
      "polvilhar":{"ing":"amendoim","cor":"#D9A45B","grao":.0038,"raio":.072,"y":.060,"cena":["@prato"],"modelo":"amendoim_potinho","txt":"amendoim","opcional":1}},
 visual=[p("goi_cuon",-.055,.012,0,12),p("goi_cuon",.0,.012,0,12),p("goi_cuon",.055,.012,0,12),p("@pitadas")],mao=["goi_cuon",.7],esconde=1)
rec("alfajor",D,"argentina",26,3,["biscoito_maicena","doce_leite","coco_ralado"],["camadas","polvilhar"],louca="prato_sobremesa",base=["biscoito_maicena","doce_leite"],
 cfg={"camadas":{"camadas":["alfajor_base","doce_leite_camada","alfajor_base","doce_leite_camada","alfajor_base"],"altos":[.018,.014,.018,.014,.018],"y":.012,"cena":[p("prato_sobremesa")],"txt":"alfajor"},
      "polvilhar":{"ing":"coco_ralado","cor":"#FFFFFF","grao":.0036,"raio":.055,"y":.096,"cena":[p("prato_sobremesa"),"@camadas"],"modelo":"loja:peneirinha","txt":"coco","opcional":1}},
 visual=["@camadas",p("@pitadas")],mao=["alfajor_base",.6])
rec("arroz_manga",D,"tailandia",38,2,["arroz_glutinoso","manga","leite_coco","gergelim"],["moldar","empratar","regar","polvilhar"],louca="prato_sobremesa",base=["arroz_glutinoso"],
 lugares={"manga":[.044,.006,.012,70]},
 cfg={"moldar":{"n":1,"apertos":3,"faixa":[.36,.56],"de":"arroz_glutinoso_bola","ate":"arroz_glutinoso_montinho","e":1.7,"ed":.6,"txt":"glutinoso"},
      "empratar":{"cena":[p("prato_sobremesa"),p("arroz_glutinoso_montinho",-.040,.012,0,80)],"ings":["manga"]},
      "regar":{"ing":"leite_coco","cor":"#FFFFFF","raio":.055,"y":.056,"cena":["@prato"],"modelo":"leite_coco_garrafinha","txt":"coco"},
      "polvilhar":{"ing":"gergelim","cor":"#D9B25E","grao":.0026,"raio":.045,"y":.058,"cena":["@prato"],"modelo":"gergelim_potinho","txt":"gergelim","opcional":1}},
 visual=[p("arroz_glutinoso_montinho",-.040,.012,0,80),p("@pitadas")],mao=["@colher","#FBF8EE"])
B5=[(-.036,.012,-.024),(.036,.012,-.022),(-.022,.012,.030),(.026,.012,.032),(.002,.050,.002)]
rec("loukoumades",F,"grecia",32,3,["massa_loukoumades","mel","nozes"],["espremer","fritar","regar","polvilhar"],louca="prato_sobremesa",base=["massa_loukoumades"],
 cfg={"espremer":{"n":4,"marcas":[.105,.120,.110,.125],"modelo":"loukoumade_cru","bola":1,"oleo":"#D9A03A","txt":"loukoumades"},
      "fritar":{"n":4,"modelo":"loukoumade","tempo":3.8,"margem":2.4,"vira":1,"raio":.075,"oleo":"#D9A03A","e":1.3,"txt":"loukoumades"},
      "regar":{"ing":"mel","cor":"#E8A21D","raio":.05,"y":.078,"cena":["@prato"],"modelo":"mel_pote","txt":"mel"},
      "polvilhar":{"ing":"nozes","cor":"#A9733F","grao":.0040,"raio":.05,"y":.080,"cena":["@prato"],"modelo":"nozes_potinho","txt":"nozes","opcional":1}},
 visual=[p("loukoumade~",x,y,z,40*k,1.3) for k,(x,y,z) in enumerate(B5)]+[p("@pitadas")],mao=["loukoumade_pronto",1.3])
rec("suya",DI,"africa_ocidental",42,2,["espeto_suya","yaji","cebola_roxa","tomate"],["polvilhar","fritar","empratar"],louca="prato_ardosia",base=["espeto_suya"],
 lugares={"cebola_roxa":[-.052,.048,.012,0],"tomate":[.030,.050,.013,0]},modelos={"tomate":"tomate_fatia"},escalas={"tomate":.19},copias={"tomate":[.046,.004]},
 cfg={"polvilhar":{"ing":"yaji","cor":"#C8612B","grao":.0034,"raio":.066,"y":.024,"cena":[p("espeto_suya_cru",0,0,-.050),p("espeto_suya_cru"),p("espeto_suya_cru",0,0,.050)],"modelo":"yaji_potinho","txt":"yaji"},
      "fritar":{"n":3,"modelo":"espeto_suya","tempo":3.6,"margem":2.0,"vira":1,"raio":.06,"fila":1,"chapa":1,"txt":"suya"},
      "empratar":{"cena":[p("prato_ardosia"),p("espeto_suya~",0,.012,-.056,4),p("espeto_suya~",0,.012,-.022,-3),p("espeto_suya~",0,.012,.012,4)],"ings":["cebola_roxa","tomate"]}},
 visual=[p("espeto_suya~",0,.012,-.056,4),p("espeto_suya~",0,.012,-.022,-3),p("espeto_suya~",0,.012,.012,4)],mao=["espeto_suya_pronto",.7])
rec("mac_cheese",M,"eua",38,3,["macarrao_cotovelo","molho_cheddar","farinha_rosca"],["cozer","saltear","polvilhar","macarico"],louca="prato_raso",base=["macarrao_cotovelo"],
 cfg={"cozer":{**COZER,"tempo":5.6,"margem":2.8,"solto":"macarrao_cotovelo_solto","cru":"macarrao_cotovelo_monte","txt":"cotovelo"},
      "saltear":{"modo":"fogo","itens":["molho_cheddar"],"saltos":4,"vaso":"loja:frigideira_grande","comida":["macarrao_cotovelo_solto","mac_cheese_monte"],"txt":"cheddar"},
      "polvilhar":{"ing":"farinha_rosca","cor":"#E0AC5E","grao":.0032,"raio":.058,"y":.060,"cena":[p("prato_raso"),p("travessa_mac",0,.012,0)],"modelo":"loja:peneirinha","txt":"rosca"},
      "macarico":{"raio":.064,"y":.0585,"cores":["#F5B04A","#B9641E","#2A1710"],"manchas":1,"cena":[p("prato_raso"),p("travessa_mac",0,.012,0)],"txt":"gratinar"}},
 visual=[p("travessa_mac",0,.012,0),p("@macarico",y=.0585),p("@pitadas")],mao=["@garfo","mac_cheese_monte"])

TIRAR={"quesadilla":["jalapeno"],"tortilla_espanhola":["aioli"],"kimbap":["gergelim","danmuji"],"pastel_nata":["canela"],"samosa":["tamarindo"],"lomo_saltado":["batata","arroz"],"goi_cuon":["amendoim","ervas_pho"],
 "alfajor":["coco_ralado"],"arroz_manga":["gergelim"],"loukoumades":["nozes","mel"],"suya":["cebola_roxa","tomate"],
 "panquecas":["xarope_bordo"],"empanada_saltena":["chimichurri"],"ceviche":["cebola_roxa","batata_doce","choclo"],"souvlaki":["cebola_roxa","tzatziki"],"jiaozi":["shoyu"],
 "pad_thai":["amendoim","limao","broto_feijao"],"jollof":["banana_terra"],"pho":["limao","broto_feijao","ervas_pho"],"acai_tigela":["banana","morango","granola","mel"],"tapioca_queijo_coco":["coco_ralado"],"tacos_pastor":["abacaxi","cebola_coentro","limao"],"crepe_morango":["creme_avela","morango"],
 "shawarma_frango":["picles_shawarma","salada","toum"],"falafel_pita":["salada","tahine"],"churros_doce_leite":["doce_leite"],"tempura_camarao":["limao","shoyu"],"acaraje":["vinagrete","camarao_seco","vatapa"],
 "onigiri":["gergelim"],"nigiri_salmao":["gengibre"],"sashimi_salmao":["gengibre","shoyu"],"temaki_salmao":["cream_cheese"],"uramaki_california":["pepino","gergelim"],
 "lamen":["nori","cebolinha","ovo_ajitama"],"bibimbap":["gochujang","espinafre","cenoura_tirinhas","broto_feijao"],"caldo_verde":["paio","couve"],"feijoada":["laranja","farofa","couve"],"frango_curry":["naan"],"moqueca_baiana":["cheiro_verde"]}
for k,v in TIRAR.items(): assert set(v)<=set(R[k]["ingredientes"]),k; R[k]["tirar"]=v
def linha(d): return json.dumps(d,ensure_ascii=False,separators=(", ",": "))
o='{\n  "_doc": "Cozinhas do Mundo (GASTRONOMIA.md): estações, ingredientes e pratos que Dados junta ao cardápio, à progressão, aos produtos e ao estoque. ingredientes: estacoes = de quais móveis; preco_liberar 0 = vem com o móvel, senão se libera na aba Melhorias. receitas: passos = fila de minijogos (TelaChef.mini_do_passo); base = sai do estoque ao começar; cfg = ajustes de cada passo; lugares = [x, z, altura, giro] no prato; visual = peças do prato pronto (m modelo, p posição, g giro, e escala; ~ = no ponto que saiu do fogo; @ = desenhado pelo que o jogador fez); mao = o que o cliente leva à boca.",\n'
o+='  "estacoes": {\n'+",\n".join(f'    "{k}": {linha(v)}' for k,v in EST.items())+'\n  },\n'
o+='  "tambem_vem_com": '+linha(TAMBEM)+',\n  "ingredientes": {\n'
o+=",\n".join('    "%s": %s'%(k,linha(dict(estacoes=e,nivel=n,preco_liberar=pl,custo_caixa=cc,unidades_caixa=u,cor=c,modelo=m,tam=t))) for k,(e,n,pl,cc,u,c,m,t) in ING.items())+'\n  },\n  "receitas": {\n'
blocos=[]
for k,v in R.items():
    corpo=[]
    curtos={x:v[x] for x in v if x not in("cfg","visual","lugares")}
    corpo.append(linha(curtos)[1:-1])
    for x in("lugares","visual"):
        if x in v: corpo.append(f'"{x}": '+linha(v[x]))
    corpo.append('"cfg": {\n'+",\n".join(f'        "{a}": {linha(b)}' for a,b in v["cfg"].items())+'\n      }')
    blocos.append(f'    "{k}": {{\n      '+",\n      ".join(corpo)+'\n    }')
o+=",\n".join(blocos)+'\n  }\n}\n'
d=json.loads(o)
used=set(i for r in R.values() for i in r["ingredientes"])
print(len(R),"receitas",len(ING),"ingredientes; sem uso:",[i for i in ING if i not in used],"; fora:",[i for i in used if i not in ING])
open("data/pratos_mundo.json","w").write(o)
