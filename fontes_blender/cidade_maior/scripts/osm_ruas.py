import cv2, numpy as np, sys
im = cv2.imread(sys.argv[1])
rgb = im[:, :, ::-1].astype(int)
r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
branco = (r > 250) & (g > 250) & (b > 250)
amarelo = (abs(r - 247) < 8) & (abs(g - 250) < 8) & (abs(b - 191) < 14)
salmao = (r > 220) & (g > 120) & (g < 175) & (b > 120) & (b < 175)
m = (branco | amarelo | salmao).astype(np.uint8) * 255
m[:46, :] = 0
m[:, 1490:] = 0
m[740:, :] = 0
m[40:90, 0:280] = 0
cv2.imwrite(sys.argv[2] + '_mask.png', m)
k = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (5, 5))
m2 = cv2.morphologyEx(m, cv2.MORPH_CLOSE, k)
m2 = cv2.morphologyEx(m2, cv2.MORPH_OPEN, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (5, 5)))
cv2.imwrite(sys.argv[2] + '_mask2.png', m2)
lines = cv2.HoughLinesP(m2, 1, np.pi / 360, 120, minLineLength=110, maxLineGap=25)
vis = im.copy()
out = []
for l in lines.reshape(-1, 4):
    x1, y1, x2, y2 = map(int, l)
    out.append((x1, y1, x2, y2))
    cv2.line(vis, (x1, y1), (x2, y2), (0, 0, 255), 2)
cv2.imwrite(sys.argv[2] + '_hough.png', vis)
np.save(sys.argv[2] + '_seg.npy', np.array(out))
print(len(out))
