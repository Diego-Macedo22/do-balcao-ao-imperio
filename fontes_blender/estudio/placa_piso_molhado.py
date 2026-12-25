"""Placa de piso molhado (modelo do Duet, não tem .blend): põe a arte em português e desespelha o verso.

O verso usava o mesmo U da frente, e visto de trás o texto saía ao contrário. Aqui o U dele vira 1-U.
Rodar uma vez em cima do modelo original (rodar de novo não estraga: confere antes):
  python3 fontes_blender/estudio/placa_piso_molhado.py <BebasNeue.woff2>
Fonte da arte: Bebas Neue (OFL, pacote npm @fontsource/bebas-neue). Depois: godot --headless --import
"""
import io, json, struct, sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFont

PASTA = Path(__file__).resolve().parents[2] / "assets/modelos/ferramentas"
GLB = PASTA / "placa_piso_molhado.glb"
PNG = PASTA / "placa_piso_molhado_placa_piso_molhado.png"
PRETO = (6, 8, 14)


def escrever(img, fonte, texto, faixa, largura, altura):
    """Apaga a faixa (y0, y1) e escreve o texto no meio dela, cabendo em largura x altura."""
    y0, y1 = faixa
    fundo = tuple(int(v) for v in np.median(np.asarray(img)[y0:y0 + 8].reshape(-1, 3), axis=0))
    d = ImageDraw.Draw(img)
    d.rectangle([0, y0, img.width, y1], fill=fundo)
    f = ImageFont.truetype(fonte, 600)
    x0, t0, x1, t1 = f.getbbox(texto)
    m = Image.new("L", (x1 - x0, t1 - t0))
    ImageDraw.Draw(m).text((-x0, -t0), texto, font=f, fill=255)
    alto = min(altura, round(m.height * largura / m.width * 1.12))  # até 12% mais alta que a fonte: lê melhor de longe
    m = m.resize((largura, alto), Image.LANCZOS)
    img.paste(PRETO, ((img.width - largura) // 2, (y0 + y1 - alto) // 2), m)


def main():
    b = GLB.read_bytes()
    n = struct.unpack("<I", b[12:16])[0]
    j = json.loads(b[20:20 + n])
    dados = bytearray(b[28 + n:])
    vistas = [bytearray(dados[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]]) for v in j["bufferViews"]]

    img = Image.open(PNG).convert("RGB")
    escrever(img, sys.argv[1], "CUIDADO", (130, 480), 930, 280)
    escrever(img, sys.argv[1], "PISO MOLHADO", (1800, 2150), 990, 240)
    s = io.BytesIO()
    img.save(s, "PNG", optimize=True)
    PNG.write_bytes(s.getvalue())
    vistas[j["images"][0]["bufferView"]] = bytearray(s.getvalue())

    def ler(i):
        a = j["accessors"][i]
        ini = a.get("byteOffset", 0)
        return np.frombuffer(vistas[a["bufferView"]], "<f4", a["count"] * (3 if a["type"] == "VEC3" else 2), ini).reshape(a["count"], -1)

    for m in j["meshes"]:
        for p in m["primitives"]:
            if j["materials"][p["material"]]["name"] != "arte_placa":
                continue
            pos, nor, uv = (ler(p["attributes"][k]) for k in ("POSITION", "NORMAL", "TEXCOORD_0"))
            # quem olha a face vê +X à direita na frente (normal +Z) e à esquerda no verso (normal -Z)
            certo = np.sign(nor[:, 2].mean())
            if np.sign(np.corrcoef(pos[:, 0], uv[:, 0])[0, 1]) != certo:
                uv[:, 0] = 1.0 - uv[:, 0]
                print("desespelhado:", m["name"])

    saida = bytearray()
    for v, d in zip(j["bufferViews"], vistas):
        saida += b"\0" * (-len(saida) % 4)
        v["byteOffset"], v["byteLength"] = len(saida), len(d)
        saida += d
    saida += b"\0" * (-len(saida) % 4)
    j["buffers"][0]["byteLength"] = len(saida)
    t = json.dumps(j, separators=(",", ":"), ensure_ascii=False).encode()
    t += b" " * (-len(t) % 4)
    GLB.write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(t) + len(saida)) + struct.pack("<I4s", len(t), b"JSON") + t
                    + struct.pack("<I4s", len(saida), b"BIN\0") + saida)


main()
