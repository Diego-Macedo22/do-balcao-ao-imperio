#!/usr/bin/env python3
"""Corta o pacote do jogo em pedaços que o navegador guarda (web/carga.js junta de novo).

    python3 web/pedacos.py <pasta do site> <arquivo.pck> <arquivo.wasm>

- Arquivo repetido entra uma vez só: a mesma textura vinha até 41 vezes, uma por modelo. No .pck várias entradas podem
  apontar pro mesmo lugar, e o motor nem percebe.
- Cada pedaço tem o nome do que ele contém. Saiu versão nova? O que não mudou já está no aparelho e não é baixado de novo.
- As divisões caem sempre nos mesmos arquivos (pelo nome deles): mexer num arquivo só troca o pedaço dele.
Escreve <arquivo>.json (a lista) e p/<sha>.gz; o .pck enxuto toma o lugar do original (serve de reserva pra navegador antigo).
"""
import hashlib, json, os, struct, sys, zlib
from concurrent.futures import ProcessPoolExecutor

ALINHA = 32
MINIMO, MAXIMO = 700_000, 5_000_000


def ler(caminho):
    b = open(caminho, "rb").read()
    magia, versao, _a, _b, _c, marcas = struct.unpack_from("<4s5I", b, 0)
    assert magia == b"GDPC" and versao in (3, 4) and not marcas & 1, "pacote de formato desconhecido"
    base, dire = struct.unpack_from("<QQ", b, 24)
    assert marcas & 2, "base relativa esperada"
    p = dire
    n, = struct.unpack_from("<I", b, p)
    p += 4
    arquivos = []
    for _ in range(n):
        t, = struct.unpack_from("<I", b, p)
        nome = b[p + 4:p + 4 + t]
        p += 4 + t
        ofs, tam = struct.unpack_from("<QQ", b, p)
        md5 = b[p + 16:p + 32]
        fl, = struct.unpack_from("<I", b, p + 32)
        p += 36
        arquivos.append((nome, base + ofs, tam, md5, fl))
    return b, base, arquivos


def montar(caminho):
    """Devolve [bytes de cada pedaço], na ordem do arquivo novo."""
    b, base, arquivos = ler(caminho)
    arquivos.sort(key=lambda a: a[0])
    cabeca = bytearray(b[:base])
    dados, atual = [], bytearray()
    onde, pos, economia = {}, base, 0
    entradas = []
    for nome, ofs, tam, md5, fl in arquivos:
        chave = (tam, hashlib.sha1(b[ofs:ofs + tam]).digest())
        if tam and chave in onde:
            entradas.append((nome, onde[chave], tam, md5, fl))
            economia += tam
            continue
        # divisão pelo nome do arquivo: a mesma em toda versão
        if len(atual) >= MAXIMO or (len(atual) >= MINIMO and zlib.crc32(nome) % 5 == 0):
            dados.append(bytes(atual))
            atual = bytearray()
        onde[chave] = pos - base
        entradas.append((nome, pos - base, tam, md5, fl))
        trecho = b[ofs:ofs + tam]
        trecho += b"\0" * (-tam % ALINHA)
        atual += trecho
        pos += len(trecho)
    dados.append(bytes(atual))
    dire = bytearray(struct.pack("<I", len(entradas)))
    for nome, ofs, tam, md5, fl in entradas:
        dire += struct.pack("<I", len(nome)) + nome + struct.pack("<QQ", ofs, tam) + md5 + struct.pack("<I", fl)
    struct.pack_into("<QQ", cabeca, 24, base, pos)
    print("pacote: %.1f MB -> %.1f MB (%.1f MB repetidos)" % (len(b) / 1e6, (pos + len(dire)) / 1e6, economia / 1e6))
    return [bytes(cabeca)] + dados + [bytes(dire)]


def apertar(x):
    c = zlib.compressobj(9, zlib.DEFLATED, 31)
    return c.compress(x) + c.flush()


def gravar(pasta, nome, partes):
    os.makedirs(pasta + "/p", exist_ok=True)
    with ProcessPoolExecutor() as ex:
        gz = list(ex.map(apertar, partes))
    lista = []
    for cru, z in zip(partes, gz):
        h = hashlib.sha256(cru).hexdigest()[:20]
        with open("%s/p/%s.gz" % (pasta, h), "wb") as f:
            f.write(z)
        lista.append([h, len(cru), len(z)])
    total = sum(x[1] for x in lista)
    json.dump({"total": total, "baixa": sum(x[2] for x in lista), "partes": lista}, open("%s/%s.json" % (pasta, nome), "w"), separators=(",", ":"))
    print("%s: %d pedaços, %.1f MB, %.1f MB pra baixar" % (nome, len(lista), total / 1e6, sum(x[2] for x in lista) / 1e6))


if __name__ == "__main__":
    pasta, pck, wasm = sys.argv[1:4]
    partes = montar("%s/%s" % (pasta, pck))
    with open("%s/%s" % (pasta, pck), "wb") as f:
        for x in partes:
            f.write(x)
    gravar(pasta, pck, partes)
    w = open("%s/%s" % (pasta, wasm), "rb").read()
    gravar(pasta, wasm, [w[i:i + 4_000_000] for i in range(0, len(w), 4_000_000)])
