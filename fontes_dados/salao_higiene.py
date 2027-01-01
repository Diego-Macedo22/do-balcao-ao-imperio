"""A esterilização do salão: a estação, o serviço "esterilizar" (trabalho da casa, sem freguês) e os textos. Quem chama é o salao.py.
Referência: a orientação sanitária no Brasil é autoclave com o instrumento lavado, embalado em papel grau cirúrgico e conferido pelo
indicador; estufa é calor seco (ciclo longo, e muita vigilância municipal nem aceita) e cabine de UV/LED só endurece gel: não esteriliza."""


def montar(R, servico, estacao):
    estacao("est_esterilizacao", [1.8, 1.55, .85], 620, ("Estação de esterilização", "Sterilizing station", "Estación de esterilización"), [], nivel=8, charme=8)
    R.M["est_esterilizacao"]["cru"] = True  # os kits da vitrine e a autoclave são nós que o jogo mexe
    servico("esterilizar", "est_esterilizacao", 0, 0, [["hig_lavar", {}], ["hig_envelope", {}], ["hig_autoclave", {}], ["hig_tira", {}]], None,
            ("Esterilizar os kits", "Sterilize the kits", "Esterilizar los kits"),
            ("Lavar, embalar, passar na autoclave e conferir a setinha. Kit lacrado vale ponto com o freguês.", "Wash, pouch, run the autoclave and check the little arrow. A sealed kit wins customers over.", "Lavar, embolsar, pasar por el autoclave y revisar la flechita. El kit sellado suma con el cliente."),
            ("Alicate limpo é amizade longa.", "A clean nipper makes for a long friendship.", "Alicate limpio, amistad larga."), quem="casa", xp=22)
    for k, v, d in [
        ("hig_lavar", ("Separar e lavar", "Sort and wash", "Separar y lavar"), ("Leve um usado pra cuba. O envelope lacrado já está limpo: deixe lá.", "Take a used tool to the basin. The sealed pouch is already clean: leave it.", "Lleva un usado a la cuba. El sobre sellado ya está limpio: déjalo ahí.")),
        ("hig_envelope", ("Embalar e selar", "Pouch and seal", "Embolsar y sellar"), ("Ponha o instrumento dentro do envelope.", "Put the tool inside the pouch.", "Pon el instrumento dentro del sobre.")),
        ("hig_autoclave", ("Arrumar a bandeja", "Load the tray", "Ordenar la bandeja"), ("Lado a lado, sem um tapar o outro: o vapor precisa passar.", "Side by side, never on top of each other: steam has to get through.", "Lado a lado, sin taparse: el vapor tiene que pasar.")),
        ("hig_tira", ("Conferir a setinha", "Check the arrow", "Revisar la flechita"), ("Seta escura vai pra vitrine. Seta rosa ou envelope rasgado volta.", "Dark arrow goes to the cabinet. Pink arrow or a torn pouch goes back.", "Flecha oscura va a la vitrina. Flecha rosa o sobre roto, vuelve.")),
    ]:
        R.texto("mini_of_" + k, v)
        R.texto(f"mini_of_{k}_dica", d)
    for k, v in {
        "mini_of_hig_lavar_escova": ("Esfregue as manchas com a escova.", "Scrub the stains with the brush.", "Frota las manchas con el cepillo."),
        "mini_of_hig_envelope_selar": ("Corra o dedo pela aba, devagar, de um lado ao outro.", "Slide along the flap, slowly, from side to side.", "Recorre la solapa despacio, de lado a lado."),
        "mini_of_hig_autoclave_ciclo": ("Escolher o ciclo", "Pick the cycle", "Elegir el ciclo"),
        "mini_of_hig_autoclave_ciclo_dica": ("Tudo aqui está dentro de envelope. Qual ciclo serve?", "Everything in here is pouched. Which cycle fits?", "Todo aquí está en sobres. ¿Qué ciclo sirve?"),
        "mini_of_hig_autoclave_rodando_dica": ("Vapor sob pressão: é ele que esteriliza.", "Steam under pressure does the sterilizing.", "Vapor a presión: eso es lo que esteriliza."),
        "mini_of_hig_autoclave_soltar": ("Soltar a pressão", "Release the pressure", "Soltar la presión"),
        "mini_of_hig_autoclave_soltar_dica": ("Segure a válvula até o ponteiro zerar. Só então abra.", "Hold the valve until the needle hits zero. Only then open.", "Mantén la válvula hasta que la aguja llegue a cero. Recién ahí abre."),
        "hig_ja_limpo": ("Esse já está limpo!", "That one's already clean!", "¡Ese ya está limpio!"),
        "hig_devagar": ("Devagar, senão abre!", "Slower, or it won't hold!", "¡Más despacio o se abre!"),
        "hig_tapou": ("Um em cima do outro não!", "Not on top of each other!", "¡Uno encima de otro no!"),
        "hig_espirrou": ("Ainda tem pressão!", "Still under pressure!", "¡Todavía hay presión!"),
        "hig_olhe_seta": ("Olhe a setinha!", "Look at the arrow!", "¡Mira la flechita!"),
        "hig_bt_fechar": ("Fechar a porta", "Close the door", "Cerrar la puerta"),
        "hig_bt_abrir": ("Abrir a porta", "Open the door", "Abrir la puerta"),
        "hig_ciclo_embalado": ("Embalado\n121 °C · 20 min", "Pouched\n121 °C · 20 min", "Embolsado\n121 °C · 20 min"),
        "hig_ciclo_rapido": ("Sem envelope\n134 °C · 3 min", "Unwrapped\n134 °C · 3 min", "Sin sobre\n134 °C · 3 min"),
        "hig_ciclo_secar": ("Só secar\n30 min", "Dry only\n30 min", "Solo secar\n30 min"),
        "hig_ciclo_nao_rapido": ("Esse é pra peça solta!", "That's for loose tools!", "¡Ese es para piezas sueltas!"),
        "hig_ciclo_nao_secar": ("Secar não esteriliza!", "Drying won't sterilize!", "¡Secar no esteriliza!"),
        "hig_guardar": ("Vitrine", "Cabinet", "Vitrina"),
        "hig_refazer": ("De novo", "Redo", "De nuevo"),
        "hig_estoque": ("Kits lacrados: {n}   ·   usados: {u}", "Sealed kits: {n}   ·   used: {u}", "Kits sellados: {n}   ·   usados: {u}"),
        "hig_nada": ("Nenhum kit usado por enquanto. Cada serviço de cutícula gasta um.", "No used kits right now. Each cuticle service uses one.", "Ningún kit usado por ahora. Cada servicio de cutícula gasta uno."),
        "hig_prontos": ("Kits lacrados", "Sealed kits", "Kits sellados"),
        "hig_kit_ok": ("✔ Kit lacrado à mão ({n})", "✔ Sealed kit at hand ({n})", "✔ Kit sellado a mano ({n})"),
        "hig_kit_falta": ("Sem kit lacrado: a nota vai cair", "No sealed kit: the rating will drop", "Sin kit sellado: la nota va a bajar"),
        "hig_sem_kit": ("O freguês reparou: o alicate não saiu de um envelope lacrado. Esterilize os kits usados!", "The customer noticed the nipper didn't come from a sealed pouch. Sterilize the used kits!", "El cliente notó que el alicate no salió de un sobre sellado. ¡Esteriliza los kits usados!"),
        "hig_ultimo": ("Só resta um kit lacrado no salão.", "Only one sealed kit left in the salon.", "Queda un solo kit sellado en el salón."),
        "lab_kits": ("Kits de instrumentos", "Instrument kits", "Kits de instrumentos"),
        "lab_kits_usados": ("Todos usados", "All used", "Todos usados"),
        "lab_kits_limpos": ("Todos lacrados", "All sealed", "Todos sellados"),
    }.items():
        R.texto(k, v)
