import numpy as np
LA = 2000.0 * np.pi          # pano period in px (1000 px per radian)
NA, NM = 4096, 1536          # pano grid
DA = LA / NA                 # px per sample
M0 = -200.0                  # M of row 0 (M grows upward: mercator of elevation, px)
SLOPE = 0.27                 # streaks rise to the right: dM/dA
def synth(seed, Lp, Ln, p, slope=SLOPE):
    rng = np.random.default_rng(seed)
    kx = np.fft.fftfreq(NA, d=DA) * 2 * np.pi
    ky = np.fft.fftfreq(NM, d=DA) * 2 * np.pi
    KX, KY = np.meshgrid(kx, ky)
    th = np.arctan(slope)
    kp = KX * np.cos(th) + KY * np.sin(th)
    kn = -KX * np.sin(th) + KY * np.cos(th)
    P = 1.0 / (1.0 + (Lp * kp) ** 2 + (Ln * kn) ** 2) ** p
    P[0, 0] = 0
    w = rng.normal(size=(NM, NA)) + 1j * rng.normal(size=(NM, NA))
    g = np.fft.ifft2(w * np.sqrt(P)).real
    return g / g.std()
_cache = {}
def fields():
    if not _cache:
        _cache['a'] = synth(11, 64.0, 13.0, 2.0)
        _cache['b'] = synth(23, 120.0, 25.0, 2.0)
        _cache['wx'] = synth(5, 13.0, 9.0, 2.5, 0.0)
        _cache['wy'] = synth(6, 13.0, 9.0, 2.5, 0.0)
    return _cache
def sample(g, A, M):
    x = (A % LA) / DA
    y = (M - M0) / DA
    x0 = np.floor(x).astype(int); y0 = np.floor(y).astype(int)
    fx = x - x0; fy = y - y0
    x0 %= NA; x1 = (x0 + 1) % NA
    y0 %= NM; y1 = (y0 + 1) % NM
    return (g[y0, x0] * (1 - fx) + g[y0, x1] * fx) * (1 - fy) + (g[y1, x0] * (1 - fx) + g[y1, x1] * fx) * fy
# gaussian value -> tone units (quantiles of the traced map: P(T>=1..4) = .72 .52 .35 .265)
GQ = np.array([-3.0, -0.50, -0.16, 0.14, 0.42, 0.62, 3.0])
TQ = np.array([-4.0, 0.5, 1.5, 2.5, 3.5, 4.6, 4.6])
def smooth(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)
def tone_field(az, tane, veq):
    """az radians, tan(elevation), v_eq rows -> continuous tone value S (T = round(S))."""
    f = fields()
    A = az * 1000.0
    M = 1000.0 * np.arcsinh(tane)
    wx = sample(f['wx'], A, M) * 3.5
    wy = sample(f['wy'], A, M) * 3.5
    e = np.degrees(np.arctan(tane))
    w = smooth(e, 22.0, 58.0)
    g = ((1 - w) * sample(f['a'], A + wx, M + wy) + w * sample(f['b'], A + wx, M + wy)) / np.sqrt((1 - w) ** 2 + w ** 2)
    S = np.interp(g, GQ, TQ)
    S = S - 7.0 * smooth(veq, 126.0, 158.0) - 7.0 * smooth(e, 52.0, 61.0)
    return S
