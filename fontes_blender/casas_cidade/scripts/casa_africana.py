import math, random
import bpy, bmesh
from lib import begin_item, CTX, plain, noisy, wood, group, _mat, _cached, rgb
import lib
from cbase import *


def palha(nome, c1, c2):
    def f():
        m, nt, b = _mat(nome)
        tc = nt.nodes.new('ShaderNodeTexCoord')
        mp = nt.nodes.new('ShaderNodeMapping')
        mp.inputs['Scale'].default_value = (18.0, 18.0, 1.2)
        nt.links.new(tc.outputs['Object'], mp.inputs['Vector'])
        nz = nt.nodes.new('ShaderNodeTexNoise')
        nz.inputs['Scale'].default_value = 6.0
        nz.inputs['Detail'].default_value = 10.0
        nt.links.new(mp.outputs[0], nz.inputs['Vector'])
        nz2 = nt.nodes.new('ShaderNodeTexNoise')
        nz2.inputs['Scale'].default_value = 1.5
        nt.links.new(tc.outputs['Object'], nz2.inputs['Vector'])
        mx = nt.nodes.new('ShaderNodeMath')
        mx.operation = 'MULTIPLY'
        nt.links.new(nz.outputs['Fac'], mx.inputs[0])
        nt.links.new(nz2.outputs['Fac'], mx.inputs[1])
        cr = nt.nodes.new('ShaderNodeValToRGB')
        cr.color_ramp.elements[0].position = 0.12
        cr.color_ramp.elements[0].color = rgb(c2)
        cr.color_ramp.elements[1].position = 0.38
        cr.color_ramp.elements[1].color = rgb(c1)
        nt.links.new(mx.outputs[0], cr.inputs['Fac'])
        nt.links.new(cr.outputs['Color'], b.inputs['Base Color'])
        b.inputs['Roughness'].default_value = 0.95
        m['kind'] = 'proc'
        return m
    return _cached(nome, f)


def cone_franja(nome, r0, r1, z0, z1, n, mat, seed, g, amp=0.08, esp=0.05):
    rnd = random.Random(seed)
    bm = bmesh.new()
    segs = 96
    top = []
    bot = []
    bot2 = []
    for i in range(segs):
        t = 2 * math.pi * i / segs
        d = amp * (0.5 + 0.5 * math.sin(t * n + rnd.random())) + rnd.random() * amp * 0.6
        top.append(bm.verts.new((r1 * math.cos(t), r1 * math.sin(t), z1)))
        rr = r0 + rnd.random() * 0.04
        bot.append(bm.verts.new((rr * math.cos(t), rr * math.sin(t), z0 - d)))
        bot2.append(bm.verts.new(((rr - esp) * math.cos(t), (rr - esp) * math.sin(t), z0 - d + esp * 0.8)))
    for i in range(segs):
        j = (i + 1) % segs
        bm.faces.new((bot[i], bot[j], top[j], top[i]))
        bm.faces.new((bot2[i], bot2[j], bot[j], bot[i]))
    me = bpy.data.meshes.new(nome)
    bm.to_mesh(me)
    bm.free()
    o = lib._new(nome, me, (0, 0, 0), (0, 0, 0), g, [mat])
    smooth(o, None)
    return alto(o)


def cabana(g, pre, R, Hw, Rt, Ht, seed, porta_rot=0.0, janela_rot=None):
    barro = noisy('af_barro', '#b98a76', '#9c6f5c', scale=2.2, rough=0.95, bump=0)
    barro_e = noisy('af_barro_e', '#8f6250', '#7a5242', scale=3.0, rough=0.95, bump=0)
    pal = palha('af_palha', '#a7865a', '#5e4630')
    pal2 = palha('af_palha2', '#8f7048', '#4f3a27')
    mad = wood('af_madeira', '#5b4430', '#3a2a1d', axis='Z', grain=4, rough=0.8)
    esc = plain('af_escuro', '#1d1712', 0.9)
    C(pre + 'parede', R, Hw, (0, 0, 0), barro, verts=18, g=g)
    C(pre + 'barra', R + 0.015, 0.45, (0, 0, 0), barro_e, verts=48, g=g, det=True, caps=False)
    prof = [(0.06, Ht + Hw + 0.12), (0.25, Ht + Hw - 0.05), (Rt * 0.55, Hw + Ht * 0.42), (Rt * 0.92, Hw + 0.02), (Rt, Hw - 0.28), (Rt - 0.12, Hw - 0.3), (R - 0.1, Hw - 0.05)]
    lathe(pre + 'teto', prof, (0, 0, 0), pal, segs=18, parent=g, closed=True, sharp=70)
    camadas = 6
    for k in range(camadas):
        f = k / camadas
        r0 = Rt * (1 - f * 0.92) + 0.02
        z0 = Hw - 0.28 + Ht * 1.1 * f * 0.92
        r1 = max(0.08, Rt * (1 - (f + 0.26) * 0.92))
        z1 = Hw - 0.28 + Ht * 1.1 * min(1, (f + 0.26)) * 0.92
        cone_franja(pre + 'franja%d' % k, r0 + 0.04, r1, z0, z1, 23 + k * 3, pal if k % 2 else pal2, seed + k, g, amp=0.1)
    C(pre + 'topo', 0.22, 0.4, (0, 0, Hw + Ht - 0.1), pal2, verts=10, r2=0.05, g=g, det=True)
    gp = group(pre + 'porta_g', (0, 0, 0), (0, 0, porta_rot), parent=g)
    B(pre + 'porta_c', (1.15, 0.3, 2.05), (0, -R + 0.08, 1.02), barro_e, g=gp)
    sp = []
    for i in range(5):
        sp.append(((-0.36 + i * 0.18, -R - 0.08, 0.95), (0.17, 0.04, 1.85), 0))
    T(pre + 'porta_t', sp, tinta('af_porta', '#6a4d33', 0.85), g=gp, jit=0.12, seed=seed)
    B(pre + 'verga', (1.3, 0.12, 0.14), (0, -R - 0.06, 2.0), mad, g=gp, det=True)
    if janela_rot is not None:
        gj = group(pre + 'jan_g', (0, 0, 0), (0, 0, janela_rot), parent=g)
        B(pre + 'jan_c', (0.7, 0.24, 0.6), (0, -R + 0.08, 1.35), barro_e, g=gj)
        B(pre + 'jan_v', (0.5, 0.02, 0.42), (0, -R - 0.05, 1.35), esc, g=gj, det=True)
        for i in range(3):
            B(pre + 'jan_b', (0.04, 0.04, 0.46), (-0.15 + i * 0.15, -R - 0.07, 1.35), mad, g=gj, det=True)


def africana():
    root = begin_item('casa_africana', CTX['bcol'])
    g1 = group('cabana1', (-1.1, 0.4, 0), (0, 0, 0))
    cabana(g1, 'c1_', 2.7, 2.25, 3.55, 3.3, 5, porta_rot=0.0, janela_rot=math.radians(55))
    g2 = group('cabana2', (4.3, 2.9, 0), (0, 0, 0))
    cabana(g2, 'c2_', 1.75, 1.95, 2.45, 2.5, 17, porta_rot=math.radians(-35))
    barro = noisy('af_barro', '#b98a76', '#9c6f5c', scale=2.2, rough=0.95, bump=0)
    B('banco', (1.6, 0.45, 0.4), (-1.4, -2.95, 0.2), barro, rot=(0, 0, 0.12))
    C('pilao', 0.2, 0.65, (1.9, -1.9, 0), wood('af_madeira', '#5b4430', '#3a2a1d', axis='Z', grain=4, rough=0.8), verts=8, r2=0.15)
    return root


ITENS = [('casa_africana', africana, 5000, 1024)]
