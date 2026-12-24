"""Paredes e pisos da reforma, na paleta da DIRECAO_ARTE.md.
Parede: papel de padrão discreto em cima, meia-cana de madeira, lambri pintado e rodapé, com a sombra de contato
(forro e chão) já na textura. Porta e janela de entrega usam a MESMA textura, então não sobra remendo liso.
Uso: ~/ferr/bl/bin/python fontes_blender/estudio/paredes_piso.py   (depois: godot --headless --import)"""
import math, os, shutil, sys, tempfile
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

RAIZ = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
DEST = os.path.join(RAIZ, "assets/modelos/construcao")
AMOSTRA = os.path.join(RAIZ, "assets/ui/reforma")
W, H, K = 512, 1536, 2  # 1 m x 3 m; K = desenha no dobro e reduz (borda lisa)
PX = W * K  # px por metro


def rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def mistura(a, b, k):
    return tuple(int(round(x + (y - x) * k)) for x, y in zip(a, b))


PINTURAS = {  # base, motivo, 2º tom do motivo, lambri, madeira, desenho
    "creme_cozy": ("#F7EBD6", "#9DB39A", "#E39A7C", "#8FA88C", "#A9683E", "ramo"),
    "creme": ("#F8EEDC", "#EEDDBF", "#E6CFA8", "#F1E4CC", "#A9683E", "listra"),
    "pessego": ("#F9DCC4", "#F0BE9C", "#E59A78", "#E8A78A", "#8F5636", "losango"),
    "menta": ("#DCEBDD", "#A9CDB4", "#7FB096", "#7FB49B", "#9C6540", "ramo"),
    "ceu": ("#DCE9F0", "#AFCBDD", "#7FA8C4", "#6F9CB8", "#9C6540", "pontos"),
    "lilas": ("#E7DFEE", "#C6B6D8", "#A48FC0", "#9C8ABB", "#8A5A45", "losango"),
    "rosa_pastel": ("#F8E0DF", "#E9B3B4", "#D98A90", "#D79AA0", "#8F5636", "pontos"),
}


def motivo(d, tipo, base, c1, c2, y1):
    """Padrão de baixo contraste: enriquece de perto e vira um tom só de longe (não cintila)."""
    b, a, z = rgb(base), mistura(rgb(base), rgb(c1), 0.60), mistura(rgb(base), rgb(c2), 0.62)
    if tipo == "listra":
        for i in range(4):
            d.rectangle([i * PX / 4, 0, i * PX / 4 + PX / 8, y1], fill=mistura(b, rgb(c1), 0.75))
            for lado in (0, PX / 8):
                d.rectangle([i * PX / 4 + lado - 2, 0, i * PX / 4 + lado + 2, y1], fill=mistura(b, rgb(c2), 0.7))
        return
    n = 4
    passo = PX / n
    for lin in range(-1, int(y1 / passo) + 2):
        for col in range(-1, n + 1):
            x, y = (col + (0.5 if lin % 2 else 0)) * passo, lin * passo
            r = passo * 0.24
            if tipo == "pontos":
                d.ellipse([x - r * .32, y - r * .32, x + r * .32, y + r * .32], fill=a)
                for k in range(6):
                    t = k * math.pi / 3
                    d.ellipse([x + math.cos(t) * r * .8 - r * .1, y + math.sin(t) * r * .8 - r * .1,
                               x + math.cos(t) * r * .8 + r * .1, y + math.sin(t) * r * .8 + r * .1], fill=z)
            elif tipo == "losango":
                for q, c in ((1.5, a), (1.32, b), (0.5, z)):
                    d.polygon([(x, y - r * q * 1.3), (x + r * q * .8, y), (x, y + r * q * 1.3), (x - r * q * .8, y)], fill=c)
            else:  # ramo: talo curvo com pares de folhas e uma florzinha na ponta
                s = 1 if (lin + col) % 2 else -1
                pts = [(x + s * r * .35 * math.sin(t * 2.2), y + r * (1.1 - 2.2 * t)) for t in np.linspace(0, 1, 14)]
                d.line(pts, fill=a, width=5, joint="curve")
                for i in (2, 5, 8):
                    for lado in (-1, 1):
                        fx, fy = pts[i]
                        ang = -math.pi / 2 + lado * 0.95
                        for u in np.linspace(0, 1, 12):
                            raio = r * .17 * math.sin(math.pi * min(1, u * .92 + .06))
                            px_, py_ = fx + math.cos(ang) * r * .62 * u, fy + math.sin(ang) * r * .62 * u
                            d.ellipse([px_ - raio, py_ - raio, px_ + raio, py_ + raio], fill=a)
                fx, fy = pts[-1]
                for k in range(5):
                    t = k * math.tau / 5 - math.pi / 2
                    d.ellipse([fx + math.cos(t) * r * .2 - r * .16, fy + math.sin(t) * r * .2 - r * .16,
                               fx + math.cos(t) * r * .2 + r * .16, fy + math.sin(t) * r * .2 + r * .16], fill=z)
                d.ellipse([fx - r * .1, fy - r * .1, fx + r * .1, fy + r * .1], fill=mistura(b, rgb("#F2B33D"), .8))


def veio(w, h, semente, forca=1.0):
    """Veio de madeira que se repete na largura: ruído muito esticado + anéis. Devolve -1..1."""
    r = np.random.default_rng(semente)
    y, x = np.mgrid[0:h, 0:w]
    u = x / w * math.tau
    curva = sum(r.uniform(.4, 1) / k * np.sin(k * u + r.uniform(0, 6)) for k in (1, 2, 3))
    v = np.zeros((h, w))
    for f, a in ((0.05, .5), (0.13, .35), (0.33, .22)):
        v += a * np.sin(y * f * math.tau / 4 + curva * r.uniform(1.2, 2.6) + r.uniform(0, 6))
    fio = r.normal(size=(h, 1)) * .30 + np.repeat(r.normal(size=(h, w // 64 + 1)), 64, 1)[:, :w] * .10
    return np.clip((v + fio) * forca, -1, 1)


def relevo(im, caixa, cor, dentro, larg=9):
    """Almofada do lambri: chanfro claro em cima/esquerda e escuro embaixo/direita (luz do forro)."""
    d = ImageDraw.Draw(im)
    x0, y0, x1, y1 = caixa
    cla, esc = mistura(cor, (255, 255, 255), .30), mistura(cor, (40, 25, 20), .30)
    d.polygon([(x0, y0), (x1, y0), (x1 - larg, y0 + larg), (x0 + larg, y0 + larg)], fill=esc)
    d.polygon([(x0, y0), (x0 + larg, y0 + larg), (x0 + larg, y1 - larg), (x0, y1)], fill=mistura(cor, (40, 25, 20), .16))
    d.polygon([(x0, y1), (x1, y1), (x1 - larg, y1 - larg), (x0 + larg, y1 - larg)], fill=cla)
    d.polygon([(x1, y0), (x1, y1), (x1 - larg, y1 - larg), (x1 - larg, y0 + larg)], fill=mistura(cor, (255, 255, 255), .15))
    d.rectangle([x0 + larg, y0 + larg, x1 - larg, y1 - larg], fill=dentro)


def parede(nome):
    base, c1, c2, lambri, mad, tipo = PINTURAS[nome]
    w, h = W * K, H * K
    m = lambda metros: h - metros * PX  # altura (m) -> linha
    im = Image.new("RGB", (w, h), rgb(base))
    d = ImageDraw.Draw(im)
    motivo(d, tipo, base, c1, c2, m(0.98))
    # lambri: 2 painéis por metro
    L, M = rgb(lambri), rgb(mad)
    d.rectangle([0, m(0.98), w, h], fill=L)
    for i in range(2):
        x0 = (i + .5) * w / 2
        relevo(im, (x0 - w * .19, m(0.86), x0 + w * .19, m(0.22)), L, mistura(L, (255, 255, 255), .07), 12)
    # meia-cana e rodapé de madeira
    for topo, base_y in ((0.995, 0.925), (0.125, 0.0)):
        a, b = int(m(topo)), int(m(base_y))
        v = veio(w, b - a, int(topo * 1000))
        faixa = np.array(M)[None, None, :] * (1 + v[..., None] * .10)
        t = np.linspace(0, 1, b - a)[:, None, None]
        faixa *= 1.16 - .34 * t
        im.paste(Image.fromarray(np.clip(faixa, 0, 255).astype("uint8")), (0, a))
        d = ImageDraw.Draw(im)
        d.rectangle([0, a, w, a + 4], fill=mistura(M, (255, 235, 200), .45))
    arr = np.asarray(im).astype(float)
    alt = (h - np.arange(h)) / PX  # metros do chão
    luz = np.ones(h)
    luz *= 1 - .20 * np.exp(-alt / .10)               # chão
    luz *= 1 - .16 * np.exp(-(3.0 - alt) / .22)       # forro
    sob = (.925 - alt)
    luz *= 1 - .22 * np.exp(-np.clip(sob, 0, 9) / .035) * (sob > 0)  # sombra da meia-cana
    sob = (alt - .125)
    luz *= 1 - .12 * np.exp(-np.clip(sob, 0, 9) / .03) * (sob > 0)
    pincel = np.random.default_rng(3).normal(size=(h // 8, w // 8))
    pincel = np.asarray(Image.fromarray(pincel.astype("float32")).resize((w, h), Image.BICUBIC)).copy()
    pincel[:, -64:] = pincel[:, -64:] * np.linspace(1, 0, 64) + pincel[:, :64][:, ::-1] * np.linspace(0, 1, 64)
    arr = arr * luz[:, None, None] * (1 + pincel[..., None] * .006)
    return Image.fromarray(np.clip(arr, 0, 255).astype("uint8")).resize((W, H), Image.LANCZOS)


def fachada():
    """Lado de fora: tijolinho pintado de creme e, embaixo, barrado de pastilha azul-petróleo (briga bem com o
    letreiro vermelho e amarelo, e o papel de parede deixa de aparecer na rua)."""
    r = np.random.default_rng(21)
    y, x = np.mgrid[0:H, 0:W].astype(float)
    alt = (H - y) / W
    # tijolo aparelhado 25 x 7,5 cm
    fila = np.floor(alt / .075)
    ux = (x / W + (fila % 2) * .125) % 1.0
    col = np.floor(ux / .25)
    bx, by = (ux % .25), (alt % .075)
    junta = np.minimum(np.minimum(bx, .25 - bx), np.minimum(by, .075 - by))
    tom = r.uniform(-1, 1, (64, 4))[fila.astype(int) % 64, col.astype(int)]
    cor = np.array(rgb("#EFE0C6"))[None, None] * (1 + tom[..., None] * np.array([.018, .026, .04]))
    cor *= (1 - .17 * np.exp(-junta / .0045))[..., None]
    cor *= (1 + .05 * np.exp(-((by - .066) / .004) ** 2))[..., None]
    # pastilha 5 x 5 cm
    pc = np.floor(x / W / .05).astype(int) % 20
    pf = np.floor(alt / .05).astype(int)
    px_, py_ = (x / W) % .05, alt % .05
    j = np.minimum(np.minimum(px_, .05 - px_), np.minimum(py_, .05 - py_))
    t = r.uniform(-1, 1, (24, 20))[pf % 24, pc]
    past = np.array(rgb("#35737F"))[None, None] * (1 + t[..., None] * np.array([.16, .11, .09]))
    past *= (1 + .16 * np.exp(-((py_ - .043) / .003) ** 2))[..., None]
    past = np.where((j < .0022)[..., None], np.array(rgb("#C9C3B4"))[None, None] * .82, past)
    cor = np.where((alt < .85)[..., None], past, cor)
    # pingadeira e luz
    pd = (alt >= .85) & (alt < .90)
    cor = np.where(pd[..., None], np.array(rgb("#D9C8A8"))[None, None] * (.86 + 5.0 * (alt - .85))[..., None], cor)
    luz = (1 - .28 * np.exp(-alt / .12)) * (1 - .18 * np.exp(-np.clip(.85 - alt, 0, 9) / .03) * (alt < .85))
    return Image.fromarray(np.clip(cor * luz[..., None], 0, 255).astype("uint8"))


PISOS = {"madeira_clara": ("#C9995F", .13), "madeira_escura": ("#80502F", .16)}


def piso(nome):
    """Assoalho 1024²: 8 réguas desencontradas, cada uma com tom e veio próprios, junta chanfrada."""
    cor, var = PISOS[nome]
    n, N = 8, 1024
    r = np.random.default_rng(5 if nome == "madeira_clara" else 9)
    out = np.zeros((N, N, 3))
    hr = N // n
    for i in range(n):
        corte = int((i * 0.381966 % 1) * N)
        for parte, (x0, comp) in enumerate(((corte, N),)):  # régua de 1 m x 12,5 cm
            v = veio(comp, hr, 100 * i + parte + 7, 1.0)
            tom = 1 + r.uniform(-.5, .5) * var
            matiz = np.array([1, 1 + r.uniform(-.025, .025), 1 + r.uniform(-.06, .06)])
            faixa = np.array(rgb(cor))[None, None] * tom * matiz * (1 + v[..., None] * np.array([.055, .075, .10]))
            y, x = np.mgrid[0:hr, 0:comp]
            borda = np.minimum(np.minimum(y, hr - 1 - y), np.minimum(x, comp - 1 - x))
            faixa *= (1 - .42 * np.exp(-borda / 1.6))[..., None]
            faixa *= (1 + .10 * np.exp(-((y - 5) / 2.0) ** 2))[..., None]
            out[i * hr:(i + 1) * hr, (np.arange(comp) + x0) % N] = faixa
    return Image.fromarray(np.clip(out, 0, 255).astype("uint8"))


ALVO = ("verga_m", "baixo_m", "cima_m", "lado_esq_m", "lado_dir_m")  # partes lisas que imitavam a parede


def main():
    import bpy
    tmp = tempfile.mkdtemp()

    def trocar(glb, imagem, nome_mat, alvo=None, bruto=.85):
        """Reabre o .glb da peça e troca só o material/UV das partes de parede (alvo) ou tudo."""
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bpy.ops.import_scene.gltf(filepath=glb)
        img = bpy.data.images.load(imagem)
        img.name = nome_mat
        mat = bpy.data.materials.new(nome_mat)
        mat.use_nodes = True
        bsdf = mat.node_tree.nodes["Principled BSDF"]
        bsdf.inputs["Roughness"].default_value = bruto
        tex = mat.node_tree.nodes.new("ShaderNodeTexImage")
        tex.image = img
        mat.node_tree.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
        trocou = 0
        for ob in [o for o in bpy.data.objects if o.type == "MESH"]:
            for i, s in enumerate(ob.material_slots):
                if alvo is not None and not (s.material and s.material.name.split(".")[0] in alvo):
                    continue
                s.material = mat
                trocou += 1
                if alvo is None:
                    continue
                uv = ob.data.uv_layers.active.data
                for pol in ob.data.polygons:
                    if pol.material_index != i:
                        continue
                    nz = ob.matrix_world.to_3x3() @ pol.normal
                    for li in pol.loop_indices:
                        p = ob.matrix_world @ ob.data.vertices[ob.data.loops[li].vertex_index].co
                        u = p.x if abs(nz.x) < .7 else p.y
                        uv[li].uv = (u + .5, min(max(p.z / 3.0, .001), .999))
        if trocou:
            bpy.ops.export_scene.gltf(filepath=glb, export_format="GLB", export_image_format="AUTO", export_apply=True)
        return trocou

    for nome in PINTURAS if "--pisos" not in sys.argv else []:
        im = parede(nome)
        f = os.path.join(tmp, "parede_%s.png" % nome)
        im.save(f, optimize=True)
        im.crop((0, 512, 512, 1024 + 512)).resize((256, 512)).crop((0, 128, 256, 384)).save(os.path.join(AMOSTRA, "amostra_parede_%s.png" % nome))
        print(nome, trocar(os.path.join(DEST, "parede_%s.glb" % nome), f, "parede_" + nome))
        for peca in ("parede_porta_", "janela_entrega_"):
            g = os.path.join(DEST, peca + nome + ".glb")
            if not os.path.exists(g):  # a creme_cozy usava a porta da creme
                shutil.copy(os.path.join(DEST, peca + "creme.glb"), g)
            print("  ", peca + nome, trocar(g, f, "parede_" + nome, alvo=ALVO))
    f = os.path.join(tmp, "parede_fachada.png")
    fachada().save(f, optimize=True)
    g = os.path.join(DEST, "parede_fachada.glb")
    shutil.copy(os.path.join(DEST, "parede_creme.glb"), g)
    print("fachada", trocar(g, f, "parede_fachada"))
    for nome in PISOS:
        im = piso(nome)
        f = os.path.join(tmp, "piso_%s.png" % nome)
        im.save(f, optimize=True)
        im.resize((256, 256)).save(os.path.join(AMOSTRA, "amostra_piso_%s.png" % nome))
        print(nome, trocar(os.path.join(DEST, "piso_%s.glb" % nome), f, "piso_" + nome, bruto=.62))


if "--ver" in sys.argv:
    fs = [parede(n).resize((256, 768)) for n in PINTURAS] + [piso(n).resize((384, 384)) for n in PISOS]
    s = Image.new("RGB", (256 * 7 + 384, 768))
    for i in range(7):
        s.paste(fs[i], (256 * i, 0))
    s.paste(fs[7], (1792, 0)); s.paste(fs[8], (1792, 384))
    s.save(sys.argv[-1])
else:
    main()
