"""Os textos da cidade viva, do estacionamento e do drive-thru nos três idiomas -> data/textos/vida_*.json.
    python3 fontes_dados/vida_textos.py"""
import json

T = {
    # --- Opções
    "pausa_vida": ("Movimento na rua: {qual}", "Street life: {qual}", "Movimiento en la calle: {qual}"),
    "vida_dens_auto": ("Automático", "Automatic", "Automático"),
    "vida_dens_baixa": ("Baixo", "Low", "Bajo"),
    "vida_dens_media": ("Médio", "Medium", "Medio"),
    "vida_dens_alta": ("Alto", "High", "Alto"),
    # --- Gente
    "vida_cumprimentar": ("Cumprimentar", "Say hi", "Saludar"),
    "vida_oi_dia_1": ("Opa, bom te ver!", "Hey, good to see you!", "¡Hola, qué gusto verte!"),
    "vida_oi_dia_2": ("Tudo joia por aí?", "All good over there?", "¿Todo bien por ahí?"),
    "vida_oi_dia_3": ("Qualquer hora passo na loja!", "I'll drop by the shop sometime!", "¡Un día de estos paso por la tienda!"),
    "vida_oi_pet_1": ("Pode fazer carinho, ele adora!", "You can pet him, he loves it!", "¡Puedes acariciarlo, le encanta!"),
    "vida_oi_pet_2": ("Quem passeia quem, hein?", "Who's walking who, huh?", "¿Quién pasea a quién, eh?"),
    "vida_oi_pet_3": ("Hoje ele quis vir por aqui.", "Today he wanted to come this way.", "Hoy quiso venir por aquí."),
    "vida_oi_praia_1": ("Que dia lindo, né?", "What a lovely day, right?", "Qué día tan lindo, ¿no?"),
    "vida_oi_praia_2": ("A água está uma delícia!", "The water is lovely!", "¡El agua está deliciosa!"),
    "vida_oi_praia_3": ("Só mais um pouquinho de sol...", "Just a little more sun...", "Solo un poquito más de sol..."),
    "vida_oi_noite_1": ("Boa noite! Indo pra casa.", "Good evening! Heading home.", "¡Buenas noches! Voy a casa."),
    "vida_oi_noite_2": ("A rua fica bonita de noite.", "The street looks pretty at night.", "La calle se ve linda de noche."),
    "vida_oi_noite_3": ("Até amanhã!", "See you tomorrow!", "¡Hasta mañana!"),
    # --- Praia
    "vida_convidar": ("Convidar pra conhecer a loja", "Invite them to the shop", "Invitar a conocer la tienda"),
    "vida_convite_sim_1": ("Bora! A gente vai andando.", "Let's go! We'll walk over.", "¡Vamos! Vamos caminando."),
    "vida_convite_sim_2": ("Boa, já estava com fome de sair daqui!", "Nice, we were ready for a break!", "¡Genial, ya queríamos un cambio!"),
    "vida_convite_nao_1": ("Hoje não, a areia está boa demais.", "Not today, the sand is too good.", "Hoy no, la arena está muy buena."),
    "vida_convite_nao_2": ("Acabamos de chegar! Outro dia.", "We just got here! Another day.", "¡Acabamos de llegar! Otro día."),
    "vida_convite_aviso": ("{n} pessoas da praia estão indo pra sua loja", "{n} people from the beach are heading to your shop", "{n} personas de la playa van hacia tu tienda"),
    "vida_altinha_entrar": ("Entrar na altinha", "Join the ball circle", "Entrar en la ronda de pelota"),
    "vida_altinha_vai": ("Fique no anel!", "Stand on the ring!", "¡Ponte en el anillo!"),
    "vida_altinha_fim": ("Altinha: {n} toques (recorde: {r})", "Ball circle: {n} touches (best: {r})", "Ronda de pelota: {n} toques (récord: {r})"),
    "vida_altinha_recorde": ("Altinha: {n} toques, seu novo recorde!", "Ball circle: {n} touches, your new best!", "Ronda de pelota: {n} toques, ¡tu nuevo récord!"),
    "vida_altinha_convite": ("Você joga demais! Bora lanchar na sua loja?", "You're great! Shall we stop by your shop?", "¡Juegas genial! ¿Vamos a tu tienda?"),
    "peca_bebedouro_pet": ("Cantinho pet (água e ração)", "Pet corner (water and food)", "Rincón para mascotas (agua y comida)"),
    "peca_casinha_pet": ("Casinha de cachorro", "Dog house", "Casita de perro"),
    "evo_a_altinha": ("Altinha na praia", "Beach ball circle", "Ronda de pelota en la playa"),
    "evo_a_convite_praia": ("Convidar gente da praia", "Inviting people from the beach", "Invitar gente de la playa"),
    # --- Bichos
    "vida_pet_bebeu_1": ("Até o cachorro foi bem atendido!", "Even the dog got good service!", "¡Hasta al perro lo atendieron bien!"),
    "vida_pet_bebeu_2": ("Tinha água pra ele! Que cuidado.", "They had water for him! How thoughtful.", "¡Tenían agua para él! Qué detalle."),
    "vida_carinho_cachorro": ("Fazer carinho no cachorro", "Pet the dog", "Acariciar al perro"),
    "vida_carinho_gato": ("Fazer carinho no gato", "Pet the cat", "Acariciar al gato"),
    "vida_cao_segue": ("Au! Au! (ele gostou de você)", "Woof! Woof! (he likes you)", "¡Guau! ¡Guau! (le caes bien)"),
    "vida_cao_feliz": ("Au!", "Woof!", "¡Guau!"),
    "vida_gato_ronrona": ("Prrrr...", "Prrrr...", "Prrrr..."),
    "legenda_latido": ("[Latido]", "[Barking]", "[Ladrido]"),
    "legenda_miado": ("[Miado]", "[Meow]", "[Maullido]"),
}

if __name__ == "__main__":
    for i, idioma in enumerate(("ptbr", "en", "es")):
        with open(f"data/textos/vida_{idioma}.json", "w") as f:
            f.write(json.dumps({k: v[i] for k, v in T.items()}, ensure_ascii=False, indent=1) + "\n")
    print(len(T), "textos")
