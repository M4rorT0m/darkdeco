import re, numpy as np
from matplotlib.path import Path
SRC = r'C:/code/darkdeco/regions/sky.gd'
def load_old():
    txt = open(SRC, encoding='utf-8').read()
    tv = [float(x) for x in re.search(r'const TONE_V := \[(.*?)\]', txt).group(1).split(',')]
    tones_blk = re.search(r'const TONES := \[\n(.*?)\n\]', txt, re.S).group(1)
    tones = [re.findall(r'"([0-9a-f]{6})"', line) for line in tones_blk.strip().split('\n')]
    rings_blk = re.search(r'const RINGS := \[\n(.*?)\n\]', txt, re.S).group(1)
    rings = []
    for line in rings_blk.strip().split('\n'):
        nums = [float(x) for x in line.strip().strip(',').strip('[]').split(',')]
        rings.append((int(nums[0]), int(nums[1]), np.array(nums[2:]).reshape(-1, 2)))
    return tv, tones, rings
def raster_old(rings, u0=256, u1=676, v0=0, v1=135, ss=1):
    us = u0 + (np.arange((u1 - u0) * ss) + 0.5) / ss
    vs = v0 + (np.arange((v1 - v0) * ss) + 0.5) / ss
    U, V = np.meshgrid(us, vs)
    pts = np.stack([U.ravel(), V.ravel()], 1)
    T = np.zeros(len(pts), int)
    for tone, layer, p in rings:
        m = Path(p).contains_points(pts)
        T[m] = tone
    return T.reshape(U.shape)
def hex2rgb(h):
    return np.array([int(h[i:i+2], 16) for i in (0, 2, 4)], float)
