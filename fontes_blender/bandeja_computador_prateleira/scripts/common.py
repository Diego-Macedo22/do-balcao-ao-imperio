import math, random
from lib import *

P = math.pi


def steel():
    return plain('Inox', '#c9ccd0', 0.22, 1.0)


def chrome():
    return plain('Cromado', '#e6e8ea', 0.08, 1.0)


def black_metal():
    return plain('Metal preto', '#1c1c1e', 0.45, 0.6)


def brass():
    return plain('Latão', '#d6a75a', 0.22, 1.0)


def ceramic(c='#f3efe8', name=None):
    return plain(name or f'Cerâmica {c}', c, 0.25, coat=0.4)


def cup(name, loc, r=0.04, h=0.08, mat=None, parent=None, handle=True, saucer=False):
    prof = [(0.0, 0.0), (r * 0.7, 0.0), (r * 0.78, 0.004), (r * 0.95, h * 0.5), (r, h), (r * 0.93, h), (r * 0.86, h * 0.5), (r * 0.66, 0.008), (0.0, 0.008)]
    m = mat or ceramic()
    g = group(name, loc, parent=parent)
    lathe(name + '_corpo', prof, mat=m, segs=24, parent=g)
    if handle:
        tube(name + '_alca', [(r * 0.95, 0, h * 0.75), (r * 1.45, 0, h * 0.62), (r * 1.4, 0, h * 0.3), (r * 0.9, 0, h * 0.25)], r * 0.12, mat=m, parent=g)
    if saucer:
        lathe(name + '_pires', [(0, 0), (r * 1.7, 0.004), (r * 1.9, 0.012), (r * 1.8, 0.014), (r * 1.4, 0.008), (0, 0.006)], (0, 0, -0.012), m, 24, parent=g)
    return g


def takeaway_cup(name, loc, r=0.04, h=0.12, body=None, lid=None, parent=None):
    g = group(name, loc, parent=parent)
    lathe(name + '_copo', [(0, 0), (r * 0.72, 0), (r, h), (0, h)], mat=body or plain('Copo papel verde', '#6bb83a', 0.5), segs=24, parent=g)
    lathe(name + '_tampa', [(0, h), (r * 1.06, h), (r * 1.08, h + 0.008), (r * 0.9, h + 0.016), (r * 0.5, h + 0.02), (0, h + 0.02)], mat=lid or plain('Tampa branca', '#f2f2ee', 0.35), segs=24, parent=g)
    return g


def bottle(name, loc, r=0.037, h=0.3, mat=None, label=None, cap=None, parent=None, kind='wine'):
    g = group(name, loc, parent=parent)
    if kind == 'wine':
        prof = [(0, 0), (r, 0.0), (r, h * 0.62), (r * 0.82, h * 0.7), (r * 0.42, h * 0.78), (r * 0.36, h * 0.97), (r * 0.4, h), (0, h)]
    else:
        prof = [(0, 0), (r, 0), (r, h * 0.7), (r * 0.55, h * 0.82), (r * 0.4, h * 0.95), (0, h)]
    lathe(name + '_vidro', prof, mat=mat or plain('Vidro garrafa verde', '#1f3a22', 0.12, coat=0.6), segs=20, parent=g)
    if label:
        cyl(name + '_rotulo', r * 1.01, h * 0.22, (0, 0, h * 0.25), label, 20, bev=0, parent=g, caps=False)
    if cap:
        cyl(name + '_capsula', r * 0.42, h * 0.1, (0, 0, h * 0.92), cap, 16, bev=0.001, parent=g)
    return g


def canister(name, loc, r=0.06, h=0.18, mat=None, lid=None, parent=None, knob=True):
    g = group(name, loc, parent=parent)
    m = mat or steel()
    lathe(name + '_corpo', [(0, 0), (r * 0.96, 0), (r, 0.006), (r, h), (0, h)], mat=m, segs=28, parent=g)
    lathe(name + '_tampa', [(0, h), (r * 1.04, h), (r * 1.04, h + 0.02), (r * 0.95, h + 0.03), (0, h + 0.032)], mat=lid or m, segs=28, parent=g)
    if knob:
        sphere(name + '_pegador', r * 0.18, (0, 0, h + 0.04), lid or m, 12, 8, parent=g)
    return g


def pitcher(name, loc, r=0.045, h=0.11, parent=None):
    g = group(name, loc, parent=parent)
    lathe(name + '_corpo', [(0, 0), (r, 0), (r * 1.02, h * 0.55), (r * 0.82, h), (r * 0.76, h), (r * 0.92, h * 0.55), (r * 0.9, 0.006), (0, 0.006)], mat=steel(), segs=24, parent=g)
    tube(name + '_alca', [(-r * 0.95, 0, h * 0.85), (-r * 1.6, 0, h * 0.7), (-r * 1.5, 0, h * 0.25), (-r * 0.95, 0, h * 0.2)], r * 0.1, mat=steel(), parent=g)
    return g


def wine_glass(name, loc, r=0.04, h=0.2, parent=None):
    m = glass('Vidro', '#ffffff')
    pr = [(0, 0), (r * 0.85, 0), (r * 0.8, 0.004), (r * 0.12, 0.01), (r * 0.08, h * 0.45), (r * 0.6, h * 0.55), (r, h * 0.78), (r * 0.92, h), (r * 0.88, h), (r * 0.94, h * 0.78), (r * 0.56, h * 0.57), (0, h * 0.5)]
    return lathe(name, pr, loc, m, 28, parent=parent, sharp=None)


def tumbler(name, loc, r=0.035, h=0.1, parent=None, mat=None):
    pr = [(0, 0), (r * 0.9, 0), (r, h), (r * 0.92, h), (r * 0.84, 0.012), (0, 0.012)]
    return lathe(name, pr, loc, mat or glass('Vidro', '#ffffff'), 28, parent=parent)


def mason_jar(name, loc, r=0.04, h=0.12, parent=None, lid=True):
    g = group(name, loc, parent=parent)
    pr = [(0, 0), (r * 0.92, 0), (r, 0.01), (r, h * 0.78), (r * 0.82, h * 0.9), (r * 0.82, h), (r * 0.76, h), (r * 0.76, h * 0.9), (r * 0.93, h * 0.78), (r * 0.93, 0.012), (0, 0.01)]
    lathe(name + '_vidro', pr, mat=glass('Vidro', '#ffffff'), segs=28, parent=g, sharp=None)
    if lid:
        cyl(name + '_tampa', r * 0.86, h * 0.1, (0, 0, h * 0.92), steel(), 24, parent=g)
    return g


def plate(name, loc, r=0.13, mat=None, parent=None):
    pr = [(0, 0), (r * 0.6, 0), (r * 0.66, 0.006), (r * 0.92, 0.016), (r, 0.024), (r * 0.98, 0.027), (r * 0.9, 0.022), (r * 0.64, 0.012), (0, 0.011)]
    return lathe(name, pr, loc, mat or ceramic(), 40, parent=parent, sharp=None)


def pot(name, loc, r=0.1, h=0.12, mat=None, parent=None, taper=0.78, rim=True):
    pr = [(0, 0), (r * taper, 0), (r, h)]
    if rim:
        pr += [(r * 1.06, h), (r * 1.06, h + h * 0.12), (r * 0.96, h + h * 0.12)]
    else:
        pr += [(r * 0.93, h)]
    pr += [(r * 0.9, h * 0.85), (0, h * 0.85)]
    return lathe(name, pr, loc, mat or plain('Terracota', '#b5653d', 0.8), 28, parent=parent)


def plant_tuft(name, loc, n=40, L=0.12, W=0.035, spread=0.12, up=0.6, mat=None, seed=1, parent=None, height=0.05, droop=0.0, rot=(0, 0, 0)):
    rnd = random.Random(seed)
    pl = []
    for i in range(n):
        a = rnd.random() * math.tau
        rr = spread * math.sqrt(rnd.random()) * 0.5
        z = height * rnd.random()
        out = Vector((math.cos(a), math.sin(a), 0))
        d = (out * (1 - up) + Vector((0, 0, up + rnd.uniform(-0.15, 0.25) - droop))).normalized()
        pl.append(((rr * math.cos(a), rr * math.sin(a), z), d, (math.cos(a + 1.6), math.sin(a + 1.6), 0.3), rnd.uniform(0.7, 1.15)))
    return scatter(name, pl, L=L, W=W, mat=mat or leafmat('Folha', '#5d8f3a', '#2f5a24'), loc=loc, parent=parent, seed=seed, rot=rot)


def potted_plant(name, loc, r=0.08, h=0.1, pmat=None, n=40, L=0.1, W=0.035, up=0.55, seed=1, parent=None, lmat=None, spread=None):
    g = group(name, loc, parent=parent)
    pot(name + '_vaso', (0, 0, 0), r, h, pmat, parent=g)
    cyl(name + '_terra', r * 0.9, 0.01, (0, 0, h * 0.82), plain('Terra', '#3b2a1e', 0.95), 24, bev=0, parent=g)
    plant_tuft(name + '_folhas', (0, 0, h * 0.85), n, L, W, spread or r * 1.6, up, lmat, seed, g)
    return g


def fern(name, loc, n=9, length=0.9, mat=None, seed=3, parent=None, up=0.5, leaflet=0.07):
    rnd = random.Random(seed)
    pl = []
    for i in range(n):
        a = i * math.tau / n + rnd.uniform(-0.2, 0.2)
        out = Vector((math.cos(a), math.sin(a), 0))
        upv = up + rnd.uniform(-0.15, 0.15)
        L = length * rnd.uniform(0.75, 1.0)
        steps = 22
        prev = Vector((0, 0, 0))
        for k in range(steps):
            t = k / steps
            pos = out * (L * t) + Vector((0, 0, L * (upv * t - 0.55 * t * t)))
            nxt = out * (L * (t + 1 / steps)) + Vector((0, 0, L * (upv * (t + 1 / steps) - 0.55 * (t + 1 / steps) ** 2)))
            d = (nxt - pos).normalized()
            side = d.cross(Vector((0, 0, 1))).normalized()
            s = (1 - t) ** 0.6 * 0.9 + 0.1
            for sg in (1, -1):
                ld = (side * sg * 0.85 + d * 0.5).normalized()
                pl.append((tuple(pos), tuple(ld), tuple(d), s))
    return scatter(name, pl, L=leaflet, W=leaflet * 0.28, fold=0.2, mat=mat or leafmat('Samambaia', '#6f9a3f', '#36602a'), loc=loc, parent=parent, seed=seed)


def ivy_wall(name, loc, w, h, n=300, mat=None, seed=5, parent=None, L=0.06, rot=(0, 0, 0), depth=0.05):
    rnd = random.Random(seed)
    pl = []
    for i in range(n):
        x = rnd.uniform(-w / 2, w / 2)
        z = rnd.uniform(0, h)
        a = rnd.uniform(0, math.tau)
        d = Vector((math.cos(a) * 0.6, -0.5, math.sin(a) * 0.6 - 0.3)).normalized()
        pl.append(((x, -rnd.uniform(0, depth), z), d, (0, -1, 0.2), rnd.uniform(0.7, 1.2)))
    return scatter(name, pl, L=L, W=L * 0.55, fold=0.15, mat=mat or leafmat('Hera', '#4f7d32', '#26461d'), loc=loc, parent=parent, seed=seed, rot=rot)


def trailing(name, loc, strands=8, length=0.8, mat=None, seed=7, parent=None, L=0.06, spread=0.15):
    rnd = random.Random(seed)
    pl = []
    for s in range(strands):
        a = rnd.uniform(0, math.tau)
        base = Vector((math.cos(a) * spread, math.sin(a) * spread, 0))
        out = Vector((math.cos(a), math.sin(a), 0))
        ln = length * rnd.uniform(0.5, 1.1)
        k = int(ln / 0.035)
        for i in range(k):
            t = i / max(k - 1, 1)
            p = base + out * (0.12 * math.sin(t * 2.5)) + Vector((rnd.uniform(-0.02, 0.02), rnd.uniform(-0.02, 0.02), -ln * t))
            b = rnd.uniform(0, math.tau)
            d = Vector((math.cos(b), math.sin(b), rnd.uniform(-0.6, 0.3))).normalized()
            pl.append((tuple(p), tuple(d), (0, 0, 1), rnd.uniform(0.6, 1.1)))
    return scatter(name, pl, L=L, W=L * 0.6, fold=0.2, mat=mat or leafmat('Folha pendente', '#5f9440', '#2d5520'), loc=loc, parent=parent, seed=seed)


def bulb(name, loc, r=0.035, parent=None, mat=None, kind='globe'):
    if kind == 'edison':
        pr = [(0, 0), (r * 0.5, 0.0), (r * 0.55, r * 0.5), (r, r * 1.6), (r * 0.9, r * 2.4), (r * 0.5, r * 2.8), (0, r * 2.9)]
        return lathe(name, pr, (loc[0], loc[1], loc[2] - r * 2.9), mat or emit('Lâmpada quente', '#ffb35a', 12), 20, parent=parent, sharp=None)
    return sphere(name, r, loc, mat or emit('Lâmpada quente', '#ffb35a', 12), 16, 10, parent=parent)


def cord(name, top, bottom, r=0.004, parent=None, mat=None):
    return tube(name, [top, bottom], r, mat=mat or black_metal(), bez=False, res=1, parent=parent)


def espresso(name, loc, body, accent, top=None, groups=2, w=0.75, d=0.5, h=0.45, cups=True, parent=None):
    g = group(name, loc, parent=parent)
    st = steel()
    box(name + '_base', (w, d, 0.1), (0, 0, 0.05), accent, 0.01, parent=g)
    box(name + '_corpo', (w, d * 0.75, h - 0.12), (0, d * 0.12, 0.1 + (h - 0.12) / 2), body, 0.02, 3, parent=g)
    box(name + '_tampo', (w * 1.01, d * 0.8, 0.03), (0, d * 0.1, h), top or st, 0.006, parent=g)
    box(name + '_frente', (w * 0.92, 0.01, h * 0.35), (0, -d * 0.26, h * 0.65), st, 0.003, parent=g)
    box(name + '_bandeja', (w * 0.8, d * 0.3, 0.025), (0, -d * 0.3, 0.115), st, 0.004, parent=g)
    for i in range(groups):
        x = (i - (groups - 1) / 2) * w * 0.42
        cyl(name + f'_grupo{i}', 0.04, 0.06, (x, -d * 0.24, h * 0.5), st, 24, parent=g)
        cyl(name + f'_porta_filtro{i}', 0.035, 0.03, (x, -d * 0.24, h * 0.44), chrome(), 24, parent=g)
        tube(name + f'_cabo{i}', [(x, -d * 0.28, h * 0.455), (x, -d * 0.42, h * 0.44), (x, -d * 0.52, h * 0.43)], 0.012, mat=black_metal(), parent=g)
        cyl(name + f'_botao{i}', 0.014, 0.02, (x, -d * 0.27, h * 0.82), black_metal(), 16, rot=(P / 2, 0, 0), parent=g)
    for s in (-1, 1):
        tube(name + f'_vaporizador{s}', [(s * w * 0.44, -d * 0.2, h * 0.6), (s * w * 0.47, -d * 0.32, h * 0.5), (s * w * 0.46, -d * 0.36, h * 0.25)], 0.006, mat=chrome(), parent=g)
    cyl(name + '_manometro', 0.035, 0.015, (0, -d * 0.27, h * 0.83), chrome(), 24, rot=(P / 2, 0, 0), parent=g)
    cyl(name + '_mostrador', 0.03, 0.004, (0, -d * 0.284, h * 0.83), plain('Mostrador', '#f4f1e8', 0.3), 24, bev=0, rot=(P / 2, 0, 0), parent=g)
    if cups:
        for i in range(5):
            cup(name + f'_xicara{i}', ((i - 2) * w * 0.17, d * 0.08 + (i % 2) * 0.08, h + 0.015), 0.03, 0.05, parent=g, handle=False)
    return g


def pendant_dome(name, loc, r=0.2, h=0.12, mat=None, inner=None, drop=0.8, parent=None, kind='dome'):
    g = group(name, loc, parent=parent)
    if kind == 'dome':
        pr = [(0.02, h), (r * 0.25, h * 0.98), (r * 0.6, h * 0.8), (r * 0.9, h * 0.35), (r, 0), (r * 0.98, 0), (r * 0.88, h * 0.33), (r * 0.58, h * 0.77), (r * 0.24, h * 0.95), (0.02, h * 0.96)]
    elif kind == 'cone':
        pr = [(0.025, h), (r * 0.2, h), (r, 0), (r * 0.97, 0), (r * 0.18, h * 0.97), (0.025, h * 0.97)]
    else:
        pr = [(0.02, h), (r, h), (r, 0), (r * 0.94, 0), (r * 0.94, h * 0.96), (0.02, h * 0.96)]
    o = lathe(name + '_cupula', pr, mat=mat or plain('Cúpula branca', '#f2f0ea', 0.35), segs=40, parent=g, sharp=None)
    cyl(name + '_bocal', 0.025, 0.05, (0, 0, h - 0.01), black_metal(), 16, parent=g)
    bulb(name + '_lampada', (0, 0, h * 0.35), min(r * 0.3, 0.04), parent=g)
    cord(name + '_fio', (0, 0, h + drop), (0, 0, h + 0.03), parent=g)
    cyl(name + '_canopla', 0.05, 0.02, (0, 0, h + drop), black_metal(), 24, parent=g)
    return g


def stool_legs(name, top_z, r_top, r_bot, n=4, rr=0.012, mat=None, ring=None, parent=None, a0=P / 4):
    for i in range(n):
        a = a0 + i * math.tau / n
        tube(name + f'_perna{i}', [(r_top * math.cos(a), r_top * math.sin(a), top_z), (r_bot * math.cos(a), r_bot * math.sin(a), 0.0)], rr, mat=mat or black_metal(), bez=False, res=1, parent=parent)
    if ring:
        z, rad = ring
        rr2 = r_top + (r_bot - r_top) * (1 - z / top_z)
        torus(name + '_aro', rr2, rr * 0.9, (0, 0, z), mat or black_metal(), 40, 8, parent=parent)


def glass_case(n, W=0.8, D=0.5, H=0.45, frame=None, floor=None, shelves=(0.2,), goods=True, seed=3, parent=None):
    frame = frame or black_metal()
    gl = glass('Vidro vitrine', '#eef6f4', 0.01)
    g = group(n, (0, 0, 0), parent=parent)
    box(n + '_base', (W, D, 0.04), (0, 0, 0.02), frame, 0.004, parent=g)
    box(n + '_piso', (W - 0.03, D - 0.03, 0.006), (0, 0, 0.043), floor or plain('Branco interno', '#f7f6f2', 0.5), 0, parent=g)
    yb = D / 2
    ry = D * 0.75
    arc = [(yb - 0.12 - ry * math.cos(a) + 0.0, 0.04 + (H - 0.04) * math.sin(a)) for a in [i * (P / 2) / 16 for i in range(17)]]
    arc = [(max(-yb, y), z) for y, z in arc]
    sheet_x(n + '_vidro_curvo', arc, -W / 2 + 0.01, W / 2 - 0.01, mat=gl, thick=0.006, parent=g)
    box(n + '_tampo', (W, 0.12, 0.02), (0, yb - 0.06, H + 0.01), frame, 0.003, parent=g)
    box(n + '_fundo', (W - 0.02, 0.008, H - 0.04), (0, yb - 0.004, 0.04 + (H - 0.04) / 2), gl, 0, parent=g)
    box(n + '_luz', (W - 0.08, 0.03, 0.005), (0, yb - 0.06, H - 0.003), emit('Luz vitrine', '#fff4dc', 14), 0, parent=g)
    side = [(arc[0][0], 0.04), (yb, 0.04), (yb, H)] + arc[::-1][:-1]
    for s in (-1, 1):
        extrude_profile(n + f'_lateral{s}', side, 0.01, (s * (W / 2 - 0.005) - 0.005, 0, 0), gl, rot=(P / 2, 0, P / 2), bev=0, parent=g)
        tube(n + f'_friso{s}', [(s * (W / 2 - 0.004), p[0], p[1]) for p in arc], 0.006, mat=frame, bez=False, res=1, parent=g)
    rnd = random.Random(seed)
    cols = ['#c77a3a', '#e8c27a', '#7a4a2a', '#f0e0c0', '#b5563a', '#d9a05b', '#f2d6d0']
    levels = [0.046] + list(shelves)
    for zz in shelves:
        box(n + f'_prateleira{zz}', (W - 0.04, D * 0.55, 0.006), (0, yb - D * 0.3, zz), gl, 0.001, parent=g)
    if goods:
        for li, zz in enumerate(levels):
            cnt = max(3, int(W / 0.14))
            for i in range(cnt):
                x = -W / 2 + 0.08 + i * (W - 0.16) / (cnt - 1)
                yy = yb - D * (0.35 if li else 0.45)
                c = rnd.choice(cols)
                k = rnd.random()
                if k < 0.4:
                    lathe(n + f'_doce{li}_{i}', [(0, 0), (0.045, 0), (0.05, 0.02), (0.045, 0.04), (0.02, 0.045), (0, 0.045)], (x, yy, zz), plain(f'Doce {c}', c, 0.55), 20, parent=g)
                elif k < 0.7:
                    torus(n + f'_donut{li}_{i}', 0.035, 0.017, (x, yy, zz + 0.017), plain(f'Doce {c}', c, 0.5), 24, 10, parent=g)
                else:
                    box(n + f'_fatia{li}_{i}', (0.07, 0.09, 0.06), (x, yy, zz + 0.03), plain(f'Doce {c}', c, 0.55), 0.01, parent=g)
    return g
