"""Makes the umbrellas' own sounds (sfx/cut_*.wav, paper_*.wav, slice_*.wav) from noise and a few tones.
Run from the project folder: python tools/make_sounds.py   (needs numpy). Nothing here is a recording."""
import wave
import numpy as np

RATE = 44100
rng = np.random.default_rng(7)


def time(seconds):
    return np.arange(int(RATE * seconds)) / RATE


def swept(noise, centre, width):
    """Noise through a band whose middle moves: a state-variable filter, sample by sample."""
    low = band = 0.0
    out = np.empty_like(noise)
    f = 2 * np.sin(np.pi * np.clip(centre, 40, 9000) / (2 * RATE))
    for i, x in enumerate(noise):
        for _ in range(2):
            high = x - low - width * band
            band += f[i] * high
            low += f[i] * band
        out[i] = band
    return out


def bump(t, at, rise, fall):
    return np.where(t < at, np.exp(-((t - at) / rise) ** 2), np.exp(-(t - at) / fall))


def save(name, x, peak=0.89):
    x = x - x.mean()
    n = int(RATE * 0.012)
    x[-n:] *= np.linspace(1, 0, n) ** 2
    x[:32] *= np.linspace(0, 1, 32)
    x = np.tanh(x / np.abs(x).max() * 1.25)
    x = x / np.abs(x).max() * peak
    with wave.open("sfx/%s.wav" % name, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes((x * 32767).astype("<i2").tobytes())
    print(name, "%.2f s" % (len(x) / RATE))


def cut(name, low, high, long, flutter):
    """An edge through air, and wound paper fluttering after it."""
    t = time(long)
    peak = 0.055
    path = low + (high - low) * bump(t, peak, 0.030, 0.050)
    air = swept(rng.normal(size=t.size), path, 0.55) * bump(t, peak, 0.026, 0.045)
    paper = swept(rng.normal(size=t.size), np.full(t.size, 950.0), 0.9)
    paper *= bump(t, peak + 0.02, 0.03, 0.060) * (0.35 + 0.65 * np.maximum(np.sin(2 * np.pi * flutter * t * (1 - 0.7 * t)), 0) ** 2)
    steel = sum(a * np.sin(2 * np.pi * f * t + p) for f, a, p in ((3270, 1, 0), (4910, 0.6, 1), (6730, 0.35, 2)))
    steel *= bump(t, peak, 0.008, 0.050)
    save(name, air / np.abs(air).max() + 0.38 * paper / np.abs(paper).max() + 0.045 * steel)


def opens(name, long, deep, thump, flutter):
    """An umbrella snapping open: the ribs click, the paper drums once, then settles."""
    t = time(long)
    body = np.sin(2 * np.pi * np.cumsum(deep * (0.55 + 0.75 * np.exp(-t / 0.035))) / RATE) * np.exp(-t / 0.055) * (1 - np.exp(-t / 0.002))
    drum = swept(rng.normal(size=t.size), 420 + 1900 * np.exp(-t / 0.030), 0.7) * np.exp(-t / 0.040) * (1 - np.exp(-t / 0.0015))
    tail = swept(rng.normal(size=t.size), np.full(t.size, 700.0), 1.0) * np.exp(-t / (long * 0.28)) * np.maximum(np.sin(2 * np.pi * flutter * t), 0) ** 2
    clicks = np.zeros(t.size)
    for k in range(8):
        i = int(RATE * (0.004 + 0.0045 * k + 0.0015 * rng.random()))
        n = int(RATE * 0.004)
        clicks[i:i + n] += rng.normal(size=n) * np.exp(-np.arange(n) / (RATE * 0.0007)) * (0.6 + 0.4 * rng.random())
    save(name, thump * body + 0.95 * drum / np.abs(drum).max() + 0.30 * tail / np.abs(tail).max() + 0.22 * clicks / np.abs(clicks).max())


def slice_(name, ring):
    """The edge going through something soft: a short bright tear over the usual thud."""
    t = time(0.17)
    tear = swept(rng.normal(size=t.size), 5200 * np.exp(-t / 0.050) + 900, 0.6) * np.exp(-t / 0.026) * (1 - np.exp(-t / 0.0008))
    steel = sum(a * np.sin(2 * np.pi * ring * f * t) for f, a in ((1, 1), (1.51, 0.6), (2.27, 0.4))) * np.exp(-t / 0.045)
    save(name, tear / np.abs(tear).max() + 0.10 * steel)


cut("cut_01", 600, 3900, 0.30, 46)
cut("cut_02", 520, 3300, 0.32, 41)
cut("cut_03", 680, 4500, 0.29, 52)
cut("cut_wide", 380, 2500, 0.46, 34)
opens("paper_01", 0.30, 120, 0.85, 40)
opens("paper_02", 0.32, 108, 0.85, 36)
opens("paper_great", 0.60, 72, 1.25, 26)
slice_("slice_01", 2900)
slice_("slice_02", 3350)
slice_("slice_03", 2600)


# ---------------------------------------------------------------- the Guardian: silver and thunder
def zap(name, long, bite):
    """Lightning at arm's length: a tear made of a hundred small cracks."""
    t = time(long)
    cracks = np.zeros(t.size)
    at = 0.0
    while at < long * 0.8:
        i, n = int(RATE * at), int(RATE * rng.uniform(0.0015, 0.006))
        n = min(n, t.size - i)
        cracks[i:i + n] += rng.normal(size=n) * np.exp(-np.arange(n) / (n * 0.3)) * np.exp(-at / (long * 0.32)) * rng.uniform(0.4, 1.0)
        at += rng.exponential(0.0055) + 0.0008
    hum = np.sign(np.sin(2 * np.pi * 118 * t + 3 * np.sin(2 * np.pi * 31 * t))) * np.exp(-t / (long * 0.25)) * 0.16
    x = swept(cracks, np.full(t.size, bite), 0.8)
    save(name, x / np.abs(x).max() + hum, 0.8)


def thunder(name, long, deep, crack):
    """The clap, then the sky rolling away."""
    t = time(long)
    clap = swept(rng.normal(size=t.size), 300 + 4200 * np.exp(-t / 0.035), 0.9) * np.exp(-t / 0.075) * (1 - np.exp(-t / 0.0006))
    lumps = np.interp(t, np.linspace(0, long, int(long * 11) + 2), rng.uniform(0.15, 1.0, int(long * 11) + 2))
    roll = swept(rng.normal(size=t.size), deep * (0.6 + 0.9 * np.exp(-t / 0.3)), 0.7) * np.exp(-t / (long * 0.33)) * lumps * (1 - np.exp(-t / 0.012))
    drop = np.sin(2 * np.pi * np.cumsum(38 + 90 * np.exp(-t / 0.07)) / RATE) * np.exp(-t / (long * 0.16))
    save(name, crack * clap / np.abs(clap).max() + 0.95 * roll / np.abs(roll).max() + 0.85 * drop)


def dome(name, low, long, thump):
    """A blow on a great silver bowl."""
    t = time(long)
    ring = sum(a * np.sin(2 * np.pi * low * f * t + p) * np.exp(-t / (long * d)) for f, a, d, p in
               ((1, 1, 0.34, 0), (1.008, 0.7, 0.30, 1), (1.52, 0.55, 0.22, 2), (2.13, 0.45, 0.15, 0.4), (2.91, 0.30, 0.10, 1.4), (4.07, 0.22, 0.06, 2.2), (6.3, 0.14, 0.03, 0.9)))
    body = np.sin(2 * np.pi * np.cumsum(62 + 120 * np.exp(-t / 0.02)) / RATE) * np.exp(-t / 0.07)
    tick = rng.normal(size=t.size) * np.exp(-t / 0.0025)
    save(name, (ring / np.abs(ring).max() + thump * body + 0.25 * tick) * (1 - np.exp(-t / 0.0008)))


def breath(name, long):
    """The air drawn in under the dome, until it shuts."""
    t = time(long)
    k = t / long
    air = swept(rng.normal(size=t.size), 260 + 1900 * k ** 2.2 + 120 * np.sin(2 * np.pi * (5 + 9 * k) * t), 0.42) * k ** 1.4 * np.where(k > 0.94, (1 - k) / 0.06, 1)
    moan = np.sin(2 * np.pi * np.cumsum(70 + 130 * k ** 2) / RATE) * k ** 1.2 * np.where(k > 0.94, (1 - k) / 0.06, 1)
    save(name, air / np.abs(air).max() + 0.40 * moan, 0.75)


# ---------------------------------------------------------------- the Shrine Maiden: glass, petals, small voices
def glass(t, f, fall, at=0.0):
    s = np.maximum(t - at, 0)
    return np.where(t >= at, (np.sin(2 * np.pi * f * s + 1.6 * np.sin(2 * np.pi * f * 3.01 * s) * np.exp(-s / (fall * 0.18))) + 0.35 * np.sin(2 * np.pi * f * 2 * s)) * np.exp(-s / fall) * (1 - np.exp(-s / 0.002)), 0)


def light(name, note):
    """A small light leaves the lantern."""
    t = time(0.34)
    puff = swept(rng.normal(size=t.size), 900 + 2600 * np.exp(-t / 0.05), 0.6) * np.exp(-t / 0.045) * (1 - np.exp(-t / 0.004))
    save(name, glass(t, note, 0.075) + 0.55 * glass(t, note * 1.4983, 0.10, 0.045) + 0.40 * puff / np.abs(puff).max(), 0.7)


def bloom(name, root, steps, gap, long):
    """A flower opens: a handful of notes going up, and petals."""
    t = time(long)
    x = sum(glass(t, root * 2 ** (n / 12), 0.20 + 0.03 * k, gap * k) * (0.7 + 0.3 * k / len(steps)) for k, n in enumerate(steps))
    petals = swept(rng.normal(size=t.size), np.full(t.size, 3000.0), 0.8) * np.exp(-((t - long * 0.30) / (long * 0.22)) ** 2) * (0.4 + 0.6 * np.maximum(np.sin(2 * np.pi * 23 * t), 0))
    save(name, x / np.abs(x).max() + 0.16 * petals / np.abs(petals).max(), 0.8)


def yes(name):
    """A small umbrella that has changed its mind."""
    t = time(0.36)
    x = np.zeros(t.size)
    for at, f0, f1, long in ((0.0, 520, 760, 0.10), (0.13, 700, 1180, 0.16)):
        s = np.clip((t - at) / long, 0, 1)
        f = f0 + (f1 - f0) * s
        x += np.where((t > at) & (t < at + long), np.sin(np.pi * s) ** 0.6, 0) * (np.sin(2 * np.pi * np.cumsum(f) / RATE) + 0.4 * np.sin(4 * np.pi * np.cumsum(f) / RATE) + 0.2 * np.sin(6 * np.pi * np.cumsum(f) / RATE))
    save(name, x, 0.6)


zap("zap_01", 0.24, 4200)
zap("zap_02", 0.20, 5200)
zap("zap_03", 0.28, 3500)
thunder("thunder_01", 0.95, 150, 0.9)
thunder("thunder_02", 1.10, 125, 0.9)
thunder("thunder_big", 2.10, 110, 1.2)
breath("breath_in", 0.86)
dome("dome_01", 196, 0.85, 0.9)
dome("dome_02", 174, 1.00, 1.0)
light("light_01", 1318)
light("light_02", 1480)
light("light_03", 1175)
bloom("bloom_01", 659, (0, 4, 7, 12), 0.045, 0.70)
bloom("bloom_02", 523, (0, 4, 7, 9, 12, 16), 0.060, 1.15)
yes("friend_yes")


# ---------------------------------------------------------------- the drummer: skins, hoops and mallets
def skin(t, f, fall, drop=0.9):
    """A drum's skin: it is tight when struck and sinks to its note; the overtones of a round skin, not of a string."""
    bend = 1 + drop * np.exp(-t / 0.030)
    x = np.zeros(t.size)
    for ratio, a, d in ((1.0, 1.0, 1.0), (1.594, 0.50, 0.55), (2.136, 0.30, 0.40), (2.296, 0.22, 0.34), (2.918, 0.13, 0.24)):
        x += a * np.sin(2 * np.pi * np.cumsum(f * ratio * bend) / RATE) * np.exp(-t / (fall * d))
    return x


def stroke(t, bright):
    """The mallet's head: felt on hide, and the wood behind it."""
    felt = swept(rng.normal(size=t.size), 260 + bright * np.exp(-t / 0.012), 0.8) * np.exp(-t / 0.022)
    return felt / np.abs(felt).max()


def drum(name, note, long, bright, second=0.0):
    t = time(long)
    x = skin(t, note, long * 0.30) + 0.55 * stroke(t, bright)
    if second:
        s = np.maximum(t - second, 0)
        x += np.where(t >= second, 0.55 * skin(s, note * 1.26, long * 0.22) + 0.30 * stroke(s, bright), 0)
    room = np.zeros(t.size)
    for k in range(14):  # the air round the drum answers
        i = int(RATE * (0.019 + 0.017 * k + 0.006 * rng.random()))
        room[i:] += x[:t.size - i] * 0.34 * np.exp(-k / 5.0) * rng.choice((-1, 1))
    save(name, np.tanh(1.4 * (x + 0.5 * room)))


def drum_roll(name, long):
    """The sticks run round the rim, quicker and louder, until the blow falls."""
    t = time(long)
    x = np.zeros(t.size)
    at = 0.0
    while at < long - 0.02:
        k = at / long
        i = int(RATE * at)
        s = t[:t.size - i]
        hit = skin(s, 128 + 60 * k, 0.06, 0.4) + 0.5 * stroke(s, 2600)
        x[i:] += hit * (0.16 + 0.84 * k ** 1.6)
        at += 0.110 - 0.070 * k
    save(name, x * np.where(t > long - 0.03, (long - t) / 0.03, 1), 0.8)


drum("drum_slam", 112, 1.30, 3000)   # the game plays them slower, so they sound an octave below this
drum("drum_far", 86, 2.00, 900, 0.30)
drum_roll("drum_windup", 0.95)


# ---------------------------------------------------------------- the first glyph: Rain
def splash(name, long, bright, drops):
    """A foot or a blow into a puddle: a slap of water, then drops that fall back, each a small bubble that rises in pitch."""
    t = time(long)
    slap = swept(rng.normal(size=t.size), 420 + bright * np.exp(-t / 0.045), 0.8) * np.exp(-t / 0.050) * (1 - np.exp(-t / 0.002))
    spray = swept(rng.normal(size=t.size), np.full(t.size, 3600.0), 0.9) * bump(t, 0.05, 0.03, long * 0.22)
    x = slap / np.abs(slap).max() + 0.30 * spray / np.abs(spray).max()
    for k in range(drops):
        at = 0.045 + (long - 0.16) * (k + 0.7 * rng.random()) / drops
        s = np.maximum(t - at, 0)
        f = 520 + 900 * rng.random()
        x += (0.42 - 0.26 * k / drops) * np.sin(2 * np.pi * np.cumsum(f * (1 + 5.5 * s)) / RATE) * np.exp(-s / 0.020) * (1 - np.exp(-s / 0.001))
    save(name, x, 0.8)


splash("splash_01", 0.46, 2300, 6)
splash("splash_02", 0.38, 1700, 4)
