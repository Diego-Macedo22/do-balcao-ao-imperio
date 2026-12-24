"""Ícones dos pratos novos: os modelos de pratos.py na câmera, luz e adesivo de icones.py.
Uso (Blender como módulo): python fontes_blender/estudio/icones_pratos.py [ids...]"""
import os, sys, tempfile
import bpy
import numpy as np
import icones
import pratos
from base import Modelo, linear, contorno
from icones import S, u, INCL
from pratos import Domo, Junta, bola, mistura, TOMATE

P = "produtos/lanchonete/"
L = "loja/lanchonete/"
TMP = tempfile.mkdtemp()
A = os.path.join(TMP, "")


# --- apoios que só existem no ícone --------------------------------------------------------------
def apoio(id, **kw):
    return Modelo(id, A + id + ".glb", {"caldo": (kw.pop("cor", "#D98A2B"), 0.0, .16, None)}, sombra=.5, alcance=.04, **kw)


def sopa():
    """Caldo dourado com legumes boiando (dentro da tigela_sopa)."""
    m = apoio("sopa", chao=False)
    m.torno("caldo", [(.0865, .054), (.080, .0565), (0, .0565)], lados=34, lim=60)
    r = np.random.default_rng(4)
    pos = [(rho * .072, t) for rho, t in Domo(1, 1, 1).espalha(17, 1.0, 3)]
    for k, (q, t) in enumerate(pos):
        x, z, g = q * np.cos(t), q * np.sin(t), r.uniform(0, 90)
        if k % 4 == 0:       # rodela de cenoura
            m.cilindro("atlas", .0135, .008, (x, .0535, z), lados=14, ch=.0015, seg=1, cor="#E8661A")
            m.cilindro("atlas", .0060, .0085, (x, .0535, z), lados=10, ch=0, cor="#F59A45")
        elif k % 4 == 1:     # batata em cubo
            m.caixa("atlas", (.017, .014, .017), (x, .0575, z), ch=.003, rot=(8, g, 6), cor="#F2D089")
        elif k % 4 == 2:     # abóbora em cubo
            m.caixa("atlas", (.016, .013, .015), (x, .0575, z), ch=.003, rot=(-6, g, 8), cor="#EE8A1E")
        else:
            m.caixa("atlas", (.020, .012, .014), (x, .0580, z), ch=.0045, rot=(5, g, -6), cor="#F3DDB4")
    j = Junta()
    for q, t in Domo(1, 1, 1).espalha(22, 1.0, 9):
        a = t + .9
        j.poe(*bola(.0048, .0012, .0026, 6, 1), "#3F8A2C", (q * .074 * np.cos(a), .0600 if q < .8 else .0575, q * .074 * np.sin(a)), pratos.giro(0, np.degrees(a) * 2, 0))
    j.solta(m, lim=60)
    m.exportar()


def molho():
    """Tigelinha de barbecue."""
    m = apoio("molho", cor="#5E1A0C")
    n = 34
    m.torno("atlas", [(0, 0), (.026, 0), (.029, .003), (.0405, .030), (.0415, .034), (.0395, .0355), (.0372, .033), (.0355, .027)], lados=n, cor="#F0DFC2", lim=50)
    m.torno("atlas", [(.0372, .0215), (.0400, .0285)], lados=n, cor=TOMATE)
    m.torno("caldo", [(.0368, .0290), (.030, .0305), (0, .0305)], lados=n, lim=80)
    pts = [(.0055 * a * np.cos(a * 1.9), .0305 + .0012 * (4.3 - a), .0055 * a * np.sin(a * 1.9)) for a in np.linspace(.35, 4.3, 34)]
    m.tubo("caldo", pts, np.interp(np.linspace(0, 1, 34), [0, .15, .85, 1], [.0032, .0044, .0036, .0010]), lados=8, tom=1.6)
    m.exportar()


def colher():
    """A colher de pau de frente e deitada na diagonal, mais gordinha pra ler em 40 px."""
    m = apoio("colher", chao=False)
    m.acab["madeira"] = ("#D29A5E", 0.0, .55, "madeira_fina")
    pratos._colher(m)
    a = np.radians(60)
    R = np.array([[-1, 0, 0], [0, np.sin(a), np.cos(a)], [0, np.cos(a), -np.sin(a)]])
    for p in m.pecas:
        p["P"] = ((p["P"] @ R.T - [0, .15, 0]) * [1.75, 1, 1.75]) @ pratos.giro(0, 0, -38).T
    m.exportar()


ASINHAS = [((-.052, .020, .0), 20, 0), ((.050, .030, .0), -35, 15), ((.000, -.050, .0), 80, 0), ((-.045, -.045, .016), -50, 10), ((.052, -.035, .014), 40, -12), ((.004, .010, .030), 5, 8), ((-.010, .052, .012), 100, 0)]


def asinhas(esc, dz=.012, lugar=(0, 0, 0), k=1.0):
    return [(P + "asinha_pronto.glb", tuple(np.array([x, y, z + dz]) * esc * k + lugar), (12, incl, g), esc * k) for (x, y, z), g, incl in ASINHAS]


# posições na régua do Blender (x, −z, y)
PRATOS = {
    "tilapia": u(P + "tilapia_pronto.glb", (26, 0, 14)), "bacon_tira": u(P + "bacon_tira_pronto.glb", (24, 0, 24)), "prato_raso": u(P + "prato_raso.glb", (12, 0, 0)),
    "tigela_sopa": u(P + "tigela_sopa.glb"), "arroz": u(P + "arroz_monte.glb"), "feijao": u(P + "feijao_monte.glb"), "farofa": u(P + "farofa_monte.glb"),
    "salada": u(P + "salada_monte.glb", (16, 0, 0)), "bife": u(P + "bife_pronto.glb", INCL), "ovo_frito": u(P + "ovo_frito.glb", (18, 0, 10)),
    "limao": u(P + "limao_metade.glb", (14, 0, 0)), "cenoura": u(P + "cenoura_inteira.glb", (20, 0, 28)), "batata_sopa": u(P + "batata_inteira.glb", (0, 0, 15)),
    "abobora": u(P + "abobora_pedaco.glb", (0, 0, -24)), "frango_cozido": u(P + "frango_cozido.glb", (16, 0, 10)), "macarrao": u(P + "macarrao_punhado.glb", (16, 0, 0)),
    "cheiro_verde": u(P + "cheiro_verde.glb", (18, 0, 0)), "molho_bbq_asinha": u(A + "molho.glb"),
}
INTERFACE = {
    "prato_sopa": [(P + "tigela_sopa.glb", (0, 0, 0), (0, 0, 0), 1), (A + "sopa.glb", (0, 0, 0), (0, 0, 0), 1)],
    "prato_peixe": [(P + "prato_raso.glb", (0, 0, 0), (0, 0, 0), 1), (P + "tilapia_pronto.glb", (.004, -.022, .010), (6, 0, 10), 1.0),
                    (P + "limao_metade.glb", (.075, .058, .012), (22, 0, -20), 1.15), (P + "salada_monte.glb", (-.055, .066, .008), (6, 0, 10), .95)],
    "prato_bacon": [(P + "cesta_papel.glb", (0, 0, 0), (0, 0, 0), 1)] + [(P + "bacon_tira_pronto.glb", (x, y, z), (a, 0, g), .74)
                    for x, y, z, a, g in ((-.006, .030, .016, 14, 9), (.006, .000, .016, 14, -5), (-.004, -.030, .014, 10, 7))],
    "prato_pf": [(P + "prato_raso.glb", (0, 0, 0), (0, 0, 0), 1), (P + "arroz_monte.glb", (-.066, .045, .008), (0, 0, 0), 1), (P + "feijao_monte.glb", (.052, .064, .009), (0, 0, 0), 1),
                 (P + "farofa_monte.glb", (-.006, .000, .008), (0, 0, 0), .9), (P + "bife_pronto.glb", (.058, -.036, .010), (4, 0, -12), 1), (P + "ovo_frito.glb", (.066, -.032, .031), (5, 0, 0), .95),
                 (P + "salada_monte.glb", (-.052, -.054, .010), (6, 0, 0), 1)],
    "prato_asinhas_molho": [(P + "tigela_asinhas.glb", (0, 0, 0), (0, 0, 0), 1)] + asinhas(1.0, .042, k=1.25),
    "acao_mexer": [(S + "girar", (0, 0, 0), (0, 0, 0), 1), (A + "colher.glb", (0, -.55, 0), (0, 0, 0), 7.6)],
    "acao_sacudir": [(P + "tigela_asinhas.glb", (0, 0, -.42), (0, 0, 0), 7.6)] + asinhas(7.6, .042, (0, 0, -.42), 1.25) +
                    [(S + "seta_esq", (-1.42, -.3, 0), (0, 0, 0), .62), (S + "seta_dir", (1.42, -.3, 0), (0, 0, 0), .62)],
}


def cor_do_estudio(arq, novos):
    """base.py grava a cor de vértice em sRGB (é como o jogo lê); aqui ela volta pra linear e multiplica a cor do material."""
    if arq.startswith(S):
        return
    for o in novos:
        if o.type != "MESH" or not o.data.color_attributes:
            continue
        ca = o.data.color_attributes[0]
        c = np.empty(len(ca.data) * 4, np.float32)
        ca.data.foreach_get("color", c)
        c = c.reshape(-1, 4)
        if "asinha" not in arq:
            c[:, :3] = np.where(c[:, :3] <= .04045, c[:, :3] / 12.92, ((np.clip(c[:, :3], 0, 1) + .055) / 1.055) ** 2.4)
        ca.data.foreach_set("color", c.ravel())
        for m in o.data.materials:
            nt = m.node_tree
            b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
            e = b.inputs["Base Color"]
            if any(n.type in ("VERTEX_COLOR", "ATTRIBUTE") for n in nt.nodes):
                continue
            mix = nt.nodes.new("ShaderNodeMix"); mix.data_type, mix.blend_type = "RGBA", "MULTIPLY"
            mix.inputs[0].default_value = 1
            v = nt.nodes.new("ShaderNodeVertexColor"); v.layer_name = ca.name
            if e.is_linked:
                nt.links.new(e.links[0].from_socket, mix.inputs[6])
            else:
                mix.inputs[6].default_value = e.default_value
            nt.links.new(v.outputs[0], mix.inputs[7])
            nt.links.new(mix.outputs[2], e)


def melado(arq, novos):
    """Asinha passada no barbecue: escurece pro vermelho-tijolo e fica brilhando."""
    if "asinha_pronto" not in arq:
        return
    for o in novos:
        for m in (o.data.materials if o.type == "MESH" else ()):
            nt = m.node_tree
            b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
            e = b.inputs["Base Color"]
            mix = nt.nodes.new("ShaderNodeMix"); mix.data_type, mix.blend_type = "RGBA", "MULTIPLY"
            mix.inputs[0].default_value = 1
            if e.is_linked:
                nt.links.new(e.links[0].from_socket, mix.inputs[6])
            else:
                mix.inputs[6].default_value = e.default_value
            mix.inputs[7].default_value = (.80, .30, .16, 1)
            nt.links.new(mix.outputs[2], e)
            for l in list(b.inputs["Roughness"].links):
                nt.links.remove(l)
            b.inputs["Roughness"].default_value = .22


if __name__ == "__main__":
    icones.AO_IMPORTAR += [cor_do_estudio, melado]
    sopa(); molho(); colher()
    for pasta, grupo in (("ingredientes", PRATOS), ("interface", INTERFACE)):
        for n, pecas in grupo.items():
            if len(sys.argv) < 2 or n in sys.argv[1:]:
                icones.render(n, pecas, os.path.join(icones.RAIZ, "assets/ui/icones", pasta, n + ".png"))
