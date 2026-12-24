"""Ilustrações 2D do passaporte gastronômico: ícone do app Cardápio e quatro medalhas de conquista.
Desenho em SVG, pintado pelo Chrome e reduzido a 256 px. A moeda e a fita das medalhas são as das que já existem
(mediana das dez antigas, com o miolo repintado), pra ficarem idênticas.
Uso: python fontes_blender/estudio/arte_passaporte.py [ids...]   (precisa de google-chrome, numpy e Pillow)"""
import os, subprocess, sys, tempfile
import numpy as np
from PIL import Image

RAIZ = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
UI = os.path.join(RAIZ, "assets/ui")
TMP = tempfile.mkdtemp()
TRACO = "#6B2A10"          # o contorno marrom das medalhas
ANTIGAS = ["cinquenta_clientes", "dez_perfeitos", "dia_sem_queimar", "freguesia", "louca_brilhando", "pizzaiolo", "preparado", "primeira_pizza", "primeiro_perfeito", "tres_metas"]


def pontos(p):
    return " ".join(f"{x:.2f},{y:.2f}" for x, y in p)


def estrela(cx, cy, r, extra="", gira=0, dentro=.50):
    a = np.radians(-90 + gira) + np.arange(10) * np.pi / 5
    k = np.where(np.arange(10) % 2 == 0, r, r * dentro)
    P = pontos(zip(cx + k * np.cos(a), cy + k * np.sin(a)))
    return (f'<polygon points="{P}" fill="{TRACO}" stroke="{TRACO}" stroke-width="{r * .34:.2f}" stroke-linejoin="round"/>'
            f'<polygon points="{P}" fill="url(#ouro)" stroke="url(#ouro)" stroke-width="{r * .12:.2f}" stroke-linejoin="round" {extra}/>'
            f'<path d="M{cx - r * .30:.2f},{cy - r * .10:.2f} L{cx - r * .05:.2f},{cy - r * .62:.2f}" stroke="#FFF6CF" stroke-width="{r * .13:.2f}" stroke-linecap="round" opacity=".9"/>')


def brilho(cx, cy, r, cor="#FFF3D6"):
    return f'<path d="M{cx},{cy - r} Q{cx + r * .14},{cy - r * .14} {cx + r},{cy} Q{cx + r * .14},{cy + r * .14} {cx},{cy + r} Q{cx - r * .14},{cy + r * .14} {cx - r},{cy} Q{cx - r * .14},{cy - r * .14} {cx},{cy - r}Z" fill="{cor}"/>'


def recorte(cx, cy, r, n=14, fundo=.10):
    t = np.linspace(0, 2 * np.pi, 20 * n, endpoint=False)
    k = r * (1 - fundo + fundo * np.abs(np.sin(n * t / 2)) ** .7)
    return pontos(zip(cx + k * np.cos(t), cy + k * np.sin(t)))


def talher(nome, transf, traco=TRACO, esp=3.4):
    """Garfo ou faca em pé, cabeça pra cima, 126 de altura, centro na origem: contorno por baixo e prata por cima."""
    return (f'<g transform="{transf}"><use href="#{nome}" stroke="{traco}" stroke-width="{esp}" stroke-linejoin="round" fill="{traco}"/><use href="#{nome}" fill="url(#prata)"/>'
            f'<use href="#{nome}_det"/></g>')


DEFS = '''<defs>
<linearGradient id="prata" x1="0" x2="1"><stop offset="0" stop-color="#AEB9C2"/><stop offset=".4" stop-color="#FAFCFD"/><stop offset="1" stop-color="#9AA7B2"/></linearGradient>
<linearGradient id="ouro" x1="0" x2="0" y1="0" y2="1"><stop offset="0" stop-color="#FFE98A"/><stop offset=".55" stop-color="#FFC530"/><stop offset="1" stop-color="#F0930F"/></linearGradient>
<linearGradient id="cabo" x1="0" x2="1"><stop offset="0" stop-color="#8A431C"/><stop offset=".45" stop-color="#D0803C"/><stop offset="1" stop-color="#7A3714"/></linearGradient>
<linearGradient id="pagE" x1="0" x2="1"><stop offset="0" stop-color="#FFF8E6"/><stop offset=".7" stop-color="#FCEBC9"/><stop offset="1" stop-color="#D9B582"/></linearGradient>
<linearGradient id="pagD" x1="0" x2="1"><stop offset="0" stop-color="#D9B582"/><stop offset=".25" stop-color="#FCEBC9"/><stop offset="1" stop-color="#FFF8E6"/></linearGradient>
<radialGradient id="mar" cx=".36" cy=".30" r=".78"><stop offset="0" stop-color="#A6E0F7"/><stop offset=".5" stop-color="#4FA6DB"/><stop offset="1" stop-color="#22619F"/></radialGradient>
<linearGradient id="terra" x1="0" x2="0" y1="0" y2="1"><stop offset="0" stop-color="#A5D65A"/><stop offset="1" stop-color="#4C9A34"/></linearGradient>
<radialGradient id="louca" cx=".38" cy=".30" r=".85"><stop offset="0" stop-color="#FFFFFF"/><stop offset=".65" stop-color="#F6EBDD"/><stop offset="1" stop-color="#D8BFA2"/></radialGradient>
<radialGradient id="fundo_prato" cx=".45" cy=".60" r=".65"><stop offset="0" stop-color="#FFFFFF"/><stop offset="1" stop-color="#E9D8C3"/></radialGradient>
<filter id="somb" x="-30%" y="-30%" width="160%" height="170%"><feGaussianBlur stdDeviation="2.2"/></filter>
<g id="garfo"><rect x="-10" y="-64" width="4.6" height="28" rx="2.3"/><rect x="-2.3" y="-64" width="4.6" height="28" rx="2.3"/><rect x="5.4" y="-64" width="4.6" height="28" rx="2.3"/>
<path d="M-10,-42 H10 V-38 Q10,-25 3.4,-22 L2.8,10 Q5.4,30 5.4,50 Q5.4,62 0,62 Q-5.4,62 -5.4,50 Q-5.4,30 -2.8,10 L-3.4,-22 Q-10,-25 -10,-38Z"/></g>
<g id="garfo_det"><path d="M0,20 Q-1.4,36 -1.4,50" stroke="#FFFFFF" stroke-width="1.6" stroke-linecap="round" fill="none" opacity=".8"/></g>
<g id="faca"><path d="M-4.4,12 V-56 Q-4,-66 1.6,-64 Q10,-52 10,-28 Q10,-4 4.6,12Z"/><path d="M-4.4,12 H4.6 Q6.4,34 5.6,52 Q5.4,62 0,62 Q-5.4,62 -5.6,52 Q-6,34 -4.4,12Z"/></g>
<g id="faca_det"><path d="M-4.4,12 H4.6 Q6.4,34 5.6,52 Q5.4,62 0,62 Q-5.4,62 -5.6,52 Q-6,34 -4.4,12Z" fill="url(#cabo)"/><circle cy="26" r="1.5" fill="#FFE2A8"/><circle cy="44" r="1.5" fill="#FFE2A8"/></g>
</defs>'''


def globo():
    s = f'<ellipse cx="129" cy="195" rx="40" ry="6" fill="#A85A08" opacity=".35" filter="url(#somb)"/>'
    s += talher("garfo", "translate(128,146) rotate(-42) scale(1.12)") + talher("faca", "translate(128,146) rotate(42) scale(1.12)")
    s += '<g transform="translate(128,146) scale(1.17) translate(-128,-146)">'
    s += f'<clipPath id="g"><circle cx="128" cy="146" r="37"/></clipPath><circle cx="128" cy="146" r="38.6" fill="{TRACO}"/><circle cx="128" cy="146" r="37" fill="url(#mar)"/>'
    terra = ("M96,126 Q104,112 120,110 Q130,111 126,118 Q133,122 126,128 Q120,130 119,136 Q112,140 108,136 Q100,140 95,134Z", "M116,140 Q126,138 134,145 Q142,150 136,158 Q131,164 130,173 Q126,182 121,176 Q120,164 114,156 Q110,146 116,140Z",
             "M138,114 Q150,112 160,122 Q168,132 164,138 Q156,134 154,140 Q148,142 146,134 Q138,130 142,124 Q136,120 138,114Z", "M152,146 Q160,142 167,146 Q168,160 158,168 Q150,164 152,156 Q148,150 152,146Z")
    s += '<g clip-path="url(#g)">' + "".join(f'<path d="{d}" fill="url(#terra)" stroke="#2F6E2A" stroke-width="1.4" stroke-linejoin="round"/>' for d in terra)
    s += '<path d="M92,150 A37,37 0 0 0 164,160 A44,40 0 0 1 92,150Z" fill="#123F73" opacity=".28"/></g><path d="M101,132 Q106,118 118,114" stroke="#FFFFFF" stroke-width="4" stroke-linecap="round" fill="none" opacity=".75"/>'
    return s + "</g>" + brilho(185, 170, 7) + brilho(74, 176, 5)


def livro(cx, cy, k, capa, capa2, traco, gira=0):
    """Livro aberto visto de cima: capa, miolo e duas páginas abauladas (92 x 78 antes da escala)."""
    e = lambda x: f"M0,-34 C{-14 * x},-44 {-34 * x},-43 {-48 * x},-38 V38 C{-34 * x},33 {-14 * x},33 0,42 Z"
    return (f'<g transform="translate({cx},{cy}) rotate({gira}) scale({k})"><path d="M0,-32 C-14,-42 -36,-42 -54,-36 V46 C-36,40 -14,40 0,48 C14,40 36,40 54,46 V-36 C36,-42 14,-42 0,-32Z" fill="{capa}" stroke="{traco}" stroke-width="3" stroke-linejoin="round"/>'
            f'<path d="M-54,42 C-36,36 -14,36 0,44 C14,36 36,36 54,42 V46 C36,40 14,40 0,48 C-14,40 -36,40 -54,46Z" fill="{capa2}"/>'
            f'<path d="{e(1)}" transform="translate(0,3)" fill="#E2C08E" stroke="{traco}" stroke-width="1.6"/><path d="{e(-1)}" transform="translate(0,3)" fill="#E2C08E" stroke="{traco}" stroke-width="1.6"/>'
            f'<path d="{e(1)}" fill="url(#pagE)" stroke="{traco}" stroke-width="1.6" stroke-linejoin="round"/><path d="{e(-1)}" fill="url(#pagD)" stroke="{traco}" stroke-width="1.6" stroke-linejoin="round"/>')


def passaporte():
    s = f'<ellipse cx="128" cy="192" rx="56" ry="6" fill="#A85A08" opacity=".35" filter="url(#somb)"/>' + livro(128, 145, 1.16, "#B5303C", "#8A1E2C", TRACO, -5)
    def selo(x, y, r, c, c2, gira=0):
        return (f'<g transform="rotate({gira} {x} {y})"><polygon points="{recorte(x, y, r, 12, .14)}" fill="{c}" stroke="{c2}" stroke-width="{r * .09:.2f}" stroke-linejoin="round"/>'
                f'<circle cx="{x}" cy="{y}" r="{r * .66:.2f}" fill="none" stroke="#FFF3DC" stroke-width="{r * .10:.2f}"/>')
    s += selo(-25, -2, 20, "#E4482C", "#9E2412", -10) + '<g transform="translate(-25,-2) scale(.165)" fill="#FFF3DC"><use href="#garfo" x="-14" stroke="#FFF3DC" stroke-width="3"/><use href="#faca" x="15" stroke="#FFF3DC" stroke-width="2"/></g></g>'
    for x, y, c, c2 in ((14, -20, "#2F7FC0", "#1B5288"), (34, -20, "#4FA03C", "#2C6A22"), (14, 14, "#8B55B0", "#5C327C"), (34, 13, "#F0A01C", "#A8620A")):
        s += selo(x, y, 9.6, c, c2, x) + f'<circle cx="{x}" cy="{y}" r="3" fill="#FFF3DC"/></g>'
    return s + "</g>" + brilho(128, 90, 7) + brilho(92, 202, 4)


def tres_estrelas():
    s = f'<ellipse cx="128" cy="196" rx="46" ry="6" fill="#A85A08" opacity=".35" filter="url(#somb)"/>'
    s += talher("garfo", "translate(70,150) scale(.74)", esp=4) + talher("faca", "translate(186,150) scale(.74)", esp=4)
    s += f'<circle cx="128" cy="148" r="47.6" fill="{TRACO}"/><circle cx="128" cy="148" r="46" fill="url(#louca)"/><circle cx="128" cy="148" r="40" fill="none" stroke="#E4572E" stroke-width="2.4"/><circle cx="128" cy="148" r="31" fill="url(#fundo_prato)" stroke="#DCC6AC" stroke-width="1.2"/>'
    s += '<path d="M91,132 Q98,114 116,108" stroke="#FFFFFF" stroke-width="3.4" stroke-linecap="round" fill="none"/>'
    return s + estrela(106, 154, 17, gira=-12) + estrela(150, 154, 17, gira=12) + estrela(128, 138, 23) + brilho(178, 100, 6) + brilho(80, 100, 6)


def festa():
    cores = [("#E8452C", "#A82814"), ("#2F8FC4", "#1B5F8C"), ("#57A83E", "#2F7022"), ("#FFF3DC", "#D9BC8C"), ("#9A56B4", "#653080")]
    def varal(x0, y0, x1, y1, desce, n, w, h, k0):
        B = lambda t: np.array([(1 - t) ** 2 * x0 + 2 * t * (1 - t) * (x0 + x1) / 2 + t * t * x1, (1 - t) ** 2 * y0 + 2 * t * (1 - t) * ((y0 + y1) / 2 + desce) + t * t * y1])
        s = ""
        for i in range(n):
            t = (i + .5) / n
            p, d = B(t), B(t + .01) - B(t - .01)
            c, e = cores[(i + k0) % 5]
            s += (f'<g transform="translate({p[0]:.2f},{p[1]:.2f}) rotate({np.degrees(np.arctan2(d[1], d[0])) * .7:.1f})"><path d="M{-w / 2},0 H{w / 2} V{h} L0,{h * .70} L{-w / 2},{h}Z" fill="{c}" stroke="{TRACO}" stroke-width="2" stroke-linejoin="round"/>'
                  f'<path d="M{w * .12},1 H{w / 2 - 1} V{h - 3} L{w * .12},{h * .74}Z" fill="{e}" opacity=".45"/><path d="M{-w * .34},4 V{h * .62}" stroke="#FFFFFF" stroke-width="2" stroke-linecap="round" opacity=".55"/></g>')
        cord = f'<path d="M{x0},{y0} Q{(x0 + x1) / 2},{(y0 + y1) / 2 + desce} {x1},{y1}" fill="none" stroke-linecap="round" '
        return s + cord + f'stroke="{TRACO}" stroke-width="4.6"/>' + cord + 'stroke="#F6DDA8" stroke-width="2"/>'
    s = '<g opacity=".28" filter="url(#somb)" transform="translate(3,5)">' + "".join(f'<rect x="{x}" y="{y}" width="18" height="24" fill="#8A4A08"/>' for x, y in ((74, 112), (96, 122), (119, 126), (142, 122), (164, 112), (82, 158), (107, 170), (132, 170), (156, 158))) + "</g>"
    s += varal(64, 116, 192, 116, 26, 5, 20, 28, 0) + varal(68, 154, 188, 154, 30, 4, 22, 30, 3)
    for x, y, r, c in ((112, 100, 24, "#E8452C"), (146, 102, -20, "#2F8FC4"), (92, 104, 60, "#57A83E"), (164, 98, 40, "#9A56B4"), (128, 92, 10, "#FFF3DC"), (128, 206, 30, "#57A83E"), (106, 204, -30, "#2F8FC4"), (150, 204, 15, "#E8452C")):
        s += f'<rect x="{x - 3}" y="{y - 2}" width="6.4" height="4" rx="1" fill="{c}" stroke="{TRACO}" stroke-width=".9" transform="rotate({r} {x} {y})"/>'
    return f'<g transform="translate(128,146) scale(1.13) translate(-128,-150)">{s}</g>'


def app_cardapio():
    """Mesmo bloco dos outros apps: quadrado de 183 com beiço embaixo, brilho em cima e faísca creme."""
    q = 'x="36" y="{}" width="183" height="{}" rx="44"'
    traco = "#5A1C22"
    s = ('<linearGradient id="bl" x1="0" x2="0" y1="0" y2="1"><stop offset="0" stop-color="#D0687A"/><stop offset=".35" stop-color="#BE5064"/><stop offset="1" stop-color="#AC4055"/></linearGradient>'
         '<linearGradient id="bo" x1="0" x2="0" y1="0" y2="1"><stop offset="0" stop-color="#E58E9B"/><stop offset=".5" stop-color="#C55A6C"/><stop offset="1" stop-color="#8E2C40"/></linearGradient>')
    s += f'<rect {q.format(43, 183)} fill="#4A1820" opacity=".28" filter="url(#somb)"/><rect {q.format(38, 183)} fill="#86293B"/><rect {q.format(38, 178)} fill="url(#bo)"/><rect x="42" y="43" width="171" height="167" rx="38" fill="url(#bl)"/>'
    s += '<path d="M50,86 Q50,51 86,50 H170" stroke="#F3B4BC" stroke-width="3" stroke-linecap="round" fill="none" opacity=".55"/>'
    s += '<ellipse cx="128" cy="184" rx="72" ry="13" fill="#6E1E30" opacity=".5"/>'
    s += livro(122, 120, 1.24, "#2F7F8C", "#1E5663", traco, -3)
    # página esquerda: pratinho desenhado; direita: linhas do cardápio
    s += '<circle cx="-25" cy="-12" r="15.5" fill="#E9CFA4"/><circle cx="-25" cy="-12" r="13.4" fill="#FFFDF6" stroke="#E4572E" stroke-width="2"/><path d="M-34,-10 Q-32,-19 -25,-19 Q-17,-19 -16,-10 Q-25,-4 -34,-10Z" fill="#EFA12C"/><circle cx="-25" cy="-15" r="3.6" fill="#D93A1E"/><path d="M-24,-18 q4,-4 7,-1 q-3,4 -7,1Z" fill="#4C9A34"/>'
    for y, w in ((11, 30), (18, 24), (25, 28)):
        s += f'<path d="M-40,{y} q15,-4 {w},-1" stroke="#C99A62" stroke-width="3" stroke-linecap="round" fill="none"/>'
    s += '<path d="M12,-28 q12,-3 26,-1" stroke="#B5475A" stroke-width="5" stroke-linecap="round" fill="none"/>'
    for y in (-16, -7, 2):
        s += f'<path d="M9,{y} q9,-3 18,-3" stroke="#C99A62" stroke-width="3" stroke-linecap="round" fill="none"/><circle cx="39" cy="{y - 2.6}" r="2.6" fill="#E4572E"/>'
    s += "</g>"
    # pratinho na frente com macarrão, e o garfo em pé do lado
    s += f'<ellipse cx="170" cy="177" rx="35" ry="19" fill="{traco}"/><ellipse cx="170" cy="174.5" rx="33.4" ry="17.4" fill="url(#louca)"/><ellipse cx="170" cy="173.5" rx="28" ry="13.6" fill="none" stroke="#E4572E" stroke-width="2.2"/><ellipse cx="170" cy="174" rx="22" ry="10" fill="url(#fundo_prato)"/>'
    s += f'<path d="M151,174 Q151,154 170,153 Q189,154 189,174 Q170,184 151,174Z" fill="#F2B03A" stroke="{traco}" stroke-width="2.2"/>'
    for d in ("M154,171 Q170,181 186,170", "M154,165 Q168,175 187,164", "M159,159 Q172,168 184,160"):
        s += f'<path d="{d}" stroke="#C97812" stroke-width="1.8" fill="none" stroke-linecap="round"/>'
    s += f'<path d="M157,161 Q160,149 171,150 Q184,150 184,161 Q179,166 175,162 Q170,168 165,162 Q160,166 157,161Z" fill="#DB3E20" stroke="{traco}" stroke-width="1.6"/><path d="M169,152 q3,-10 14,-8 q-3,10 -14,8Z M170,152 q-9,-9 -14,-3 q5,7 14,3Z" fill="#58A83A" stroke="#2C6422" stroke-width="1.2"/>'
    s += talher("garfo", "translate(82,152) rotate(-16) scale(.82)", traco, 4)
    return s + brilho(200, 68, 8, "#FFE6CF") + brilho(188, 57, 3, "#FFE6CF") + brilho(200, 128, 6, "#FFE6CF") + brilho(192, 141, 3.4, "#FFE6CF")


def pinta(nome, corpo):
    svg = os.path.join(TMP, nome + ".html")
    png = os.path.join(TMP, nome + ".png")
    open(svg, "w").write(f'<body style="margin:0;background:transparent"><svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 256 256" style="display:block">{DEFS}{corpo}</svg>')
    subprocess.run(["google-chrome", "--headless", "--no-sandbox", "--disable-gpu", "--hide-scrollbars", "--default-background-color=00000000", "--window-size=1024,1024", "--screenshot=" + png, "file://" + svg],
                   check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=60)
    im = Image.open(png).convert("RGBA").convert("RGBa").resize((256, 256), Image.LANCZOS)      # reduz com alfa pré-multiplicado
    return im.convert("RGBA")


def moeda():
    """Fita e moeda sem desenho: mediana das medalhas antigas (alinhadas pelo topo da fita) e miolo repintado."""
    ims = []
    for n in ANTIGAS:
        im = Image.open(os.path.join(UI, "icones/interface", f"conquista_{n}.png")).convert("RGBA")
        a = np.asarray(im, float)
        m = a[:, :, 3] > 128
        ys = np.where(m.any(1))[0][0]
        faixa = np.where(m[190:225].any(0))[0]          # abaixo do rolo de macarrão da pizzaiolo não há sobra lateral
        ims.append(np.roll(np.roll(a, 7 - ys, 0), round(128 - (faixa[0] + faixa[-1]) / 2), 1))
    base = np.median(ims, 0)
    y, x = np.mgrid[0:256, 0:256]
    r = np.hypot(x - 128, y - 145)
    t = np.clip(np.hypot(x - 116, y - 118) / 100, 0, 1)[..., None]
    ouro = np.array([255, 232, 138]) * (1 - t) + np.array([246, 184, 62]) * t
    k = np.clip((80 - r) / 5, 0, 1)[..., None]
    base[:, :, :3] = base[:, :, :3] * (1 - k) + ouro * k
    base[:, :, 3] = np.where(r < 80, 255, base[:, :, 3])
    return Image.fromarray(base.clip(0, 255).astype(np.uint8))


MEDALHAS = {"volta_ao_mundo": globo, "cinco_selos": passaporte, "mestre_cuca": tres_estrelas, "dia_tematico": festa}
if __name__ == "__main__":
    ids = sys.argv[1:]
    if not ids or "app_cardapio" in ids:
        pinta("app", app_cardapio()).save(os.path.join(UI, "pc/app_cardapio.png"), optimize=True)
    for n, f in MEDALHAS.items():
        if not ids or n in ids:
            im = moeda()
            im.alpha_composite(pinta(n, f()))
            im.save(os.path.join(UI, "icones/interface", f"conquista_{n}.png"), optimize=True)
