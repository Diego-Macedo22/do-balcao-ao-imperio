import numpy as np, cv2, math, json, sys
seg = np.load('out/osm_seg.npy').astype(float)
im = cv2.imread('ref/osm_copa_z17.png')
rgb = im[:, :, ::-1].astype(int)
r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
sal = ((r > 225) & (g > 120) & (g < 185) & (b > 110) & (b < 185)).astype(np.uint8) * 255
sal[:46] = 0; sal[:, 1490:] = 0; sal[745:] = 0
ys, xs = np.nonzero(sal)
sel = (xs > 820) & (ys > 150)
A = np.vstack([xs[sel], np.ones(sel.sum())]).T
a, c = np.linalg.lstsq(A, ys[sel], rcond=None)[0]
print('atlantica y = %.4f x + %.2f' % (a, c), sel.sum())
L = []
for x1, y1, x2, y2 in seg:
    ang = math.atan2(y2 - y1, x2 - x1)
    if ang < 0: ang += math.pi
    if ang >= math.pi: ang -= math.pi
    nx, ny = -math.sin(ang), math.cos(ang)
    rho = x1 * nx + y1 * ny
    L.append([ang, rho, x1, y1, x2, y2, math.hypot(x2 - x1, y2 - y1)])
L.sort(key=lambda t: -t[6])
cl = []
for s in L:
    for c_ in cl:
        da = abs(s[0] - c_['ang']); da = min(da, math.pi - da)
        if da < math.radians(4):
            nx, ny = -math.sin(c_['ang']), math.cos(c_['ang'])
            rr = s[2] * nx + s[3] * ny; rr2 = s[4] * nx + s[5] * ny
            if abs(rr - c_['rho']) < 9 and abs(rr2 - c_['rho']) < 9:
                c_['pts'] += [(s[2], s[3]), (s[4], s[5])]
                c_['w'] += s[6]
                break
    else:
        cl.append({'ang': s[0], 'rho': s[1], 'pts': [(s[2], s[3]), (s[4], s[5])], 'w': s[6]})
res = []
vis = im.copy()
for i, c_ in enumerate(cl):
    P = np.array(c_['pts'])
    mean = P.mean(0)
    u, s_, vt = np.linalg.svd(P - mean)
    d = vt[0]
    t = (P - mean) @ d
    p1 = mean + d * t.min(); p2 = mean + d * t.max()
    res.append({'id': i, 'p1': p1.tolist(), 'p2': p2.tolist(), 'ang': math.degrees(math.atan2(d[1], d[0])) % 180, 'len': float(t.max() - t.min())})
    cv2.line(vis, tuple(map(int, p1)), tuple(map(int, p2)), (0, 0, 255), 2)
    cv2.putText(vis, str(i), tuple(map(int, (p1 + p2) / 2)), cv2.FONT_HERSHEY_SIMPLEX, 0.6, (255, 0, 0), 2)
x0, x1 = 800, 1490
cv2.line(vis, (x0, int(a * x0 + c)), (x1, int(a * x1 + c)), (0, 140, 0), 3)
cv2.imwrite('out/osm_linhas.png', vis)
json.dump({'linhas': res, 'atlantica': [a, c]}, open('out/osm_linhas.json', 'w'), indent=1)
for r_ in res: print(r_['id'], '%.1f' % r_['ang'], '%.0f' % r_['len'], [round(v) for v in r_['p1'] + r_['p2']])
