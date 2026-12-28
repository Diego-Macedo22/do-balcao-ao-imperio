"""O que as malhas da "cidade viva" têm em comum: ler .glb, juntar tudo numa malha só (cor no vértice, sem textura)
e gravar um .glb com várias malhas. O shader (src/vida/*.gdshader) lê o membro no UV e o eixo dele no UV2, então
gente, bicho e carro se mexem sem esqueleto: uma multidão inteira é um punhado de MultiMesh."""
import json, pathlib, struct
import numpy as np

RAIZ = pathlib.Path(__file__).resolve().parents[2]
SAIDA = RAIZ / "assets/modelos/vida"
TIPOS = {5126: "<f4", 5125: "<u4", 5123: "<u2", 5121: "u1"}
LARG = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


class Glb:
    def __init__(self, caminho):
        b = pathlib.Path(caminho).read_bytes()
        n = struct.unpack("<I", b[12:16])[0]
        self.j, self.b = json.loads(b[20:20 + n]), b[28 + n:]

    def ler(self, i):
        a = self.j["accessors"][i]
        v = self.j["bufferViews"][a["bufferView"]]
        t, k = np.dtype(TIPOS[a["componentType"]]), LARG[a["type"]]
        ini = v.get("byteOffset", 0) + a.get("byteOffset", 0)
        passo = v.get("byteStride", 0)
        if passo and passo != t.itemsize * k:
            r = np.stack([np.frombuffer(self.b, t, k, ini + q * passo) for q in range(a["count"])])
        else:
            r = np.frombuffer(self.b, t, a["count"] * k, ini).reshape(-1, k)
        if a.get("normalized"):
            r = r / np.iinfo(t).max
        return r

    def bytes_da(self, vista):
        v = self.j["bufferViews"][vista]
        return self.b[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]]


def srgb(c):
    c = np.clip(c, 0, 1)
    return np.where(c <= .0031308, c * 12.92, 1.055 * c ** (1 / 2.4) - .055)


def hexa(c):
    return "#%02X%02X%02X" % tuple(int(round(float(x) * 255)) for x in c[:3])


def gravar(caminho, malhas, material=None):
    """malhas: {nome: dict(P, N, C (sRGB 0..1), UV, UV2)} por canto de triângulo; vértices iguais são juntados."""
    buf, vistas, acess, meshes, nos = bytearray(), [], [], [], []

    def por(a, alvo, tipo, comp, **extra):
        while len(buf) % 4:
            buf.append(0)
        vistas.append({"buffer": 0, "byteOffset": len(buf), "byteLength": a.nbytes, "target": alvo})
        buf.extend(a.tobytes())
        acess.append({"bufferView": len(vistas) - 1, "componentType": comp, "count": len(a), "type": tipo, **extra})
        return len(acess) - 1

    for nome, m in malhas.items():
        n = len(m["P"])
        cor = np.concatenate([np.round(np.clip(m["C"][:, :3], 0, 1) * 255), np.full((n, 1), 255)], 1)
        junto = np.concatenate([np.round(m["P"], 4), np.round(m["N"], 2), cor, np.round(m["UV"], 4), np.round(m["UV2"], 4)], 1).astype(np.float32)
        u, inv = np.unique(junto, axis=0, return_inverse=True)
        nor = u[:, 3:6] / np.maximum(np.linalg.norm(u[:, 3:6], axis=1, keepdims=True), 1e-6)
        P = u[:, :3].astype("<f4")
        at = {"POSITION": por(P, 34962, "VEC3", 5126, min=P.min(0).tolist(), max=P.max(0).tolist()),
              "NORMAL": por(nor.astype("<f4"), 34962, "VEC3", 5126),
              "COLOR_0": por(u[:, 6:10].astype("u1"), 34962, "VEC4", 5121, normalized=True),
              "TEXCOORD_0": por(u[:, 10:12].astype("<f4"), 34962, "VEC2", 5126),
              "TEXCOORD_1": por(u[:, 12:14].astype("<f4"), 34962, "VEC2", 5126)}
        ind = por(inv.reshape(-1).astype("<u2" if len(u) < 65536 else "<u4"), 34963, "SCALAR", 5123 if len(u) < 65536 else 5125)
        meshes.append({"name": nome, "primitives": [{"attributes": at, "indices": ind, **({"material": 0} if material else {})}]})
        nos.append({"name": nome, "mesh": len(meshes) - 1})
        print(f"  {nome}: {n // 3} triângulos, {len(u)} vértices")
    j = {"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": list(range(len(nos)))}], "nodes": nos, "meshes": meshes,
         "accessors": acess, "bufferViews": vistas, "buffers": [{"byteLength": len(buf)}]}
    if material:
        j["materials"] = [{"name": material, "pbrMetallicRoughness": {"metallicFactor": 0.0, "roughnessFactor": 0.75}}]
    t = json.dumps(j, separators=(",", ":")).encode()
    t += b" " * (-len(t) % 4)
    buf.extend(b"\0" * (-len(buf) % 4))
    caminho = pathlib.Path(caminho)
    caminho.parent.mkdir(parents=True, exist_ok=True)
    caminho.write_bytes(struct.pack("<4sIIII", b"glTF", 2, 28 + len(t) + len(buf), len(t), 0x4E4F534A) + t
                        + struct.pack("<II", len(buf), 0x004E4942) + bytes(buf))
    print("->", caminho, len(buf) // 1024, "KB")
