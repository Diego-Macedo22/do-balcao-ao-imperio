"""Ícones dos ingredientes de Cozinhas do Mundo, lote D: os modelos de pratos_mundo_d.py na câmera, luz e adesivo de icones.py.
Uso (Blender como módulo): python fontes_blender/estudio/icones_mundo_d.py [i/n | ids...]"""
import os, sys
import numpy as np
import icones
import icones_pratos
import pratos_mundo_d as d
from icones import u
from icones_mundo_b import tres          # também desliga a compensação de luz e aponta pra pasta temporária
from pratos import Junta

A = icones_pratos.A
SAIDA = os.path.join(icones.RAIZ, "assets/ui/icones/ingredientes")


def danmuji_pedaco():
    """O rabanete em conserva encurtado, com o corte aparecendo, e três rodelas."""
    m = d.comida("danmuji_pedaco", .22, alcance=.02, sombra=.45)
    n, R = 26, .017
    P, F = d.b.gira([(0, 0), (R * .93, 0), (R, .0015), (R, .046), (R * .93, .0475), (0, .0475)], n); P, F = d.b.por_fora(P, F)
    j = Junta(); T = d.giro(0, 0, 90)
    j.poe(P, F, np.array([d.mistura("#FFE978", "#F2C200", d.suave(.6 * R, R, np.hypot(p[0], p[2]))) for p in P]), np.array([.040, R, -.022]), d.giro(0, 38, 0) @ T)
    for k, (x, z, g) in enumerate(((-.016, .012, 16), (-.026, .017, 10), (-.036, .022, 2))):
        d.fatia(j, d.roda(R, R, n), .0045, [(1, "#F2C200", 0), (.90, "#FFDF4A", 0), (.55, "#FFEC8E", 0)], "#E0AE00", (x + .018, .0045 * k * .55, z), d.giro(0, 0, -g))
    j.solta(m, lim=50); m.exportar()


APOIOS = [danmuji_pedaco]
P = lambda n: A + n + ".glb"
ICONES = {
    "queijo_oaxaca": u(P("queijo_oaxaca_monte"), (8, 0, 0)), "jalapeno": u(P("jalapeno_rodelas"), (24, 0, 0)), "ovo_batido": u(P("ovo_batido_tigela")),
    "batata_lascas": u(P("batata_lascas_monte"), (8, 0, 0)), "aioli": u(P("aioli_potinho")), "danmuji": u(P("danmuji_pedaco"), (0, 0, 0)),
    "massa_folhada": [(P("massa_folhada_rolinho"), (-.030, .012, 0), (10, 0, 0), 1), (P("massa_folhada_rolinho"), (.030, .004, 0), (10, 0, 60), 1), (P("massa_folhada_rolinho"), (.0, -.040, 0), (16, 0, 130), 1)],
    "creme_nata": u(P("creme_nata_tigela")), "canela": u(P("canela_potinho")),
    "massa_samosa": [(P("samosa_disco"), (-.018, .012, 0), (10, 0, 0), 1), (P("samosa_disco"), (.018, -.004, .006), (14, 0, 60), 1), (P("samosa_cru"), (.030, -.022, .014), (0, 0, 16), .95)],
    "batata_ervilha": u(P("batata_ervilha_monte"), (8, 0, 0)),
    "papel_arroz": [(P("papel_arroz"), (-.030, .014, 0), (16, 0, 0), 1), (P("papel_arroz"), (.030, -.006, .010), (20, 0, 20), 1)],
    "biscoito_maicena": tres(P("alfajor_base"), [(-.034, .012, 0, 0), (.034, .010, 0, 40), (.0, -.030, .019, 80)], (10, 0, 0)),
    "arroz_glutinoso": u(P("arroz_glutinoso_montinho"), (4, 0, 0)), "manga": u(P("manga_fatias_monte"), (14, 0, 10)), "massa_loukoumades": u(P("massa_loukoumades_tigela")), "nozes": u(P("nozes_potinho")),
    "espeto_suya": [(P("espeto_suya_cru"), (-.004, .026, 0), (14, 0, 34), 1), (P("espeto_suya_cru"), (.004, -.026, .004), (14, 0, 34), 1)], "yaji": u(P("yaji_potinho")),
    "macarrao_cotovelo": u(P("macarrao_cotovelo_monte"), (8, 0, 0)), "molho_cheddar": u(P("cheddar_potinho")),
}

if __name__ == "__main__":
    icones.AO_IMPORTAR.append(icones_pratos.cor_do_estudio)
    args, ids = sys.argv[1:], list(ICONES)
    if args and "/" in args[0]:
        i, n = map(int, args[0].split("/")); ids = ids[i::n]
    elif args:
        ids = args
    usados = {os.path.basename(p[0])[:-4] for n in ids for p in ICONES[n]}
    for f in d.TODOS + APOIOS:
        if f.__name__ in usados:
            f()
    for n in ids:
        try:
            icones.render(n, ICONES[n], os.path.join(SAIDA, n + ".png"))
        except Exception as e:
            print("FALHOU", n, repr(e)[:200], file=sys.stderr)
