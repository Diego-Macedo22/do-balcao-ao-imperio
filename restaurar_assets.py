"""Restaura os assets binarios (.glb/.png/.wav) a partir dos .b64 em assets_binarios/.
Motivo: a ferramenta de envio da Marin ao GitHub so aceita texto.
Uso: python3 restaurar_assets.py [--tudo]  (na raiz do projeto)
So escreve o que falta ou o que chegou num .b64 mais novo que o arquivo do jogo (pela data do commit):
um pacote antigo nao desfaz um modelo refeito depois nem traz de volta um arquivo apagado de proposito. --tudo escreve por cima mesmo assim (menos os sons).
Som que ja existe em assets/ nunca e sobrescrito: os atuais saem de fontes_audio/gerar.py (ver AUDIO.md)."""
import base64, pathlib, subprocess, sys
root = pathlib.Path(__file__).resolve().parent


def git(*args):
    try:
        return subprocess.run(["git", "-c", "core.quotepath=off", *args], cwd=root, capture_output=True, text=True,
            encoding="utf-8", check=True).stdout.splitlines()
    except (OSError, subprocess.CalledProcessError):
        return []


def datas():
    """caminho -> data do ultimo commit que mexeu nele (um git log so, do mais novo pro mais velho)."""
    d, t = {}, 0
    for l in git("log", "--format=@%ct", "--name-only", "-m", "--first-parent", "--", "assets", "assets_binarios"):
        if l.startswith("@"):
            t = int(l[1:])
        elif l:
            d.setdefault(l, t)
    # pacote que chegou e ainda nao tem commit conta como o mais novo de todos
    for l in git("status", "--porcelain", "-uall", "--", "assets_binarios"):
        d[l[3:].strip('"')] = float("inf")
    return d


d, no_git = datas(), set(git("ls-files", "assets"))
tudo, novos, ficaram = "--tudo" in sys.argv, 0, 0
for p in sorted((root / "assets_binarios").rglob("*.b64")):
    rel = p.relative_to(root / "assets_binarios").as_posix()[:-4]
    dest = root / rel
    dados = base64.decodebytes(p.read_bytes())
    mais_novo = d.get(p.relative_to(root).as_posix(), float("inf")) > d.get(rel, -1)
    if dest.exists():
        if dest.read_bytes() == dados:
            continue
        if dest.suffix in (".wav", ".ogg", ".mp3") or not (tudo or (d and mais_novo)):
            ficaram += 1
            continue
    elif d and rel not in no_git and not (tudo or mais_novo):
        ficaram += 1  # foi apagado de proposito depois que o pacote chegou
        continue
    dest.parent.mkdir(parents=True, exist_ok=True)
    dest.write_bytes(dados)
    novos += 1
    print("restaurado", rel)
print(f"assets prontos: {novos} restaurados, {ficaram} mantidos (o do jogo e mais novo que o pacote)")
