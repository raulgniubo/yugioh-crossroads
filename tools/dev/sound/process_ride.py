# (0.93.0) Cuts the Turbo ride's pack into the game's files.
# python3 -I process_ride.py <in dir with pack_ride.mp3> <repo> <listen dir>
# One-off sounds -> audio/sounds/ride_*.ogg (Sfx.play_own finds them). Loops -> audio/ride/<name>.ogg, made seamless
# here: the end is laid over the start where the two waves agree best, so a held engine note has no bump in it.
# Prints, for each engine loop, the note it holds (RideAudio.NOTES): the game bends each loop from that note.
import sys, os, json, subprocess, numpy as np, soundfile as sf
IN, REPO, LISTEN = sys.argv[1], sys.argv[2], sys.argv[3]
SR = 44100
spec = json.load(open(os.path.join(REPO, "tools/dev/sound/sounds.json")))["ride"]
def dec(p):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", p, "-f", "f32le", "-ac", "2", "-ar", str(SR), "-"], capture_output=True).stdout
    return np.frombuffer(raw, dtype=np.float32).reshape(-1, 2).astype(np.float64)
def db(v): return 20 * np.log10(max(v, 1e-9))
def rms(x): return float(np.sqrt(np.mean(np.square(x)))) if len(x) else 0.0
def loud100(x):
    m = x.mean(axis=1); w = int(0.1 * SR)
    if len(m) <= w: return rms(m)
    c = np.cumsum(np.concatenate([[0.0], m * m])); e = (c[w:] - c[:-w]) / w
    return float(np.sqrt(e.max()))
def fade(x, n_in, n_out):
    x = x.copy()
    if n_in > 0: x[:n_in] *= np.linspace(0, 1, n_in)[:, None]
    if n_out > 0: x[-n_out:] *= np.linspace(1, 0, n_out)[:, None]
    return x
def trim(x, thr_db=-50.0, pre=0.004, post=0.05):
    env = np.abs(x).max(axis=1); thr = 10 ** (thr_db / 20)
    idx = np.nonzero(env > thr)[0]
    if len(idx) == 0: return x[:0]
    a = max(0, idx[0] - int(pre * SR)); b = min(len(x), idx[-1] + int(post * SR))
    return x[a:b]
def soft(x, T):
    a = np.abs(x); k = 0.7 * T; over = a > k; y = x.copy()
    y[over] = np.sign(x[over]) * (k + (T - k) * np.tanh((a[over] - k) / (T - k)))
    return y
def write(x, path, q, mp3_too):
    os.makedirs(os.path.dirname(path), exist_ok=True); os.makedirs(os.path.dirname(mp3_too), exist_ok=True)
    tmp = path + ".wav"
    sf.write(tmp, x.mean(axis=1), SR, subtype="PCM_16")          # mono: they play from the runner, not from a place
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", tmp, "-c:a", "libvorbis", "-q:a", str(q), path], check=True)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", tmp, "-c:a", "libmp3lame", "-q:a", "2", mp3_too], check=True)
    os.remove(tmp)
def note(m):
    # the lowest repeat of the wave (one turn of the whole engine cycle), by self-likeness
    m = m - m.mean(); n = 1 << 16; seg = m[len(m) // 2 - n // 2: len(m) // 2 + n // 2] * np.hanning(n)
    ac = np.fft.irfft(np.abs(np.fft.rfft(seg, 2 * n)) ** 2)[:n]; ac /= ac[0]
    lo, hi = int(SR / 120.0), int(SR / 25.0)
    k = lo + int(np.argmax(ac[lo:hi]))
    return SR / k, float(ac[k])
LOUD = {"ride_shift": -18.0, "ride_pop": -15.0, "ride_burst": -12.0, "ride_turbo": -11.0, "ride_crash": -9.5, "ride_wall": -13.0,
        "ride_land": -13.0, "ride_pass": -14.0, "ride_slide": -14.0, "ride_stage": -15.0, "ride_jump": -14.0, "ride_ready": -13.0}
LOOP_RMS = {"ride_eng_idle": -17.0, "ride_eng_low": -17.0, "ride_eng_mid": -17.0, "ride_eng_high": -17.0,
            "ride_screech": -18.0, "ride_scrape": -18.0, "ride_wind": -20.0, "ride_roar": -17.0}
x = dec(os.path.join(IN, "pack_ride.mp3"))
on = int(np.nonzero(np.abs(x[:, 0]) > 0.1)[0][0]); pos = on + int(0.5 * SR)
rep = {}
for name, secs, _p, loops in spec:
    n = int(round((secs + 0.4) * SR)); seg = x[pos:pos + n].copy(); pos += n
    seg[-int(0.07 * SR):] = 0.0
    raw_peak = float(np.abs(seg).max())
    if not loops:
        t = trim(seg, min(-50.0, db(raw_peak) - 38.0))
        if len(t) < int(0.05 * SR): print("EMPTY", name); continue
        t = fade(t, int(0.002 * SR), min(len(t) // 3, int(0.03 * SR)))
        tail = rms(t[-int(0.08 * SR):].mean(axis=1)); cut = tail > loud100(t) * 10 ** (-12 / 20)
        if cut: t = fade(t, 0, min(len(t) // 2, int(0.14 * SR)))
        target = LOUD[name]; T = min(0.63, 10 ** ((target + 12.0) / 20))
        for _i in range(5):
            t = t * (10 ** (target / 20) / max(loud100(t), 1e-6)); t = soft(t, T)
        write(t, os.path.join(REPO, "audio/sounds", name + ".ogg"), 4, os.path.join(LISTEN, name + ".mp3"))
        rep[name] = {"s": round(len(t) / SR, 2), "loud": round(db(loud100(t)), 1), "peak": round(db(np.abs(t).max()), 1), "raw_peak": round(db(raw_peak), 1), "cut": bool(cut)}
    else:
        t = trim(seg, -45.0, 0.0, 0.0)
        t = t[int(0.06 * SR): len(t) - int(0.1 * SR)]          # the very ends are where a made loop is least itself
        F = int(0.22 * SR); L = len(t) - F; m = t.mean(axis=1)
        head = m[:F]; best, at = -2.0, 0
        for d in range(0, int(0.045 * SR), 3):
            tl = m[L - d: L - d + F]
            c = float(np.dot(head, tl) / (np.linalg.norm(head) * np.linalg.norm(tl) + 1e-9))
            if c > best: best, at = c, d
        L -= at
        y = t[:L].copy(); k = np.linspace(0, 1, F)[:, None]
        y[:F] = t[:F] * k + t[L:L + F] * (1 - k)
        if not name.startswith("ride_eng"):
            # tyres and wind come with swells in them; a loop the game turns up and down itself must lie flat
            w2 = int(0.12 * SR); mm0 = y.mean(axis=1); pad = np.concatenate([mm0[-w2:], mm0, mm0[:w2]])
            c = np.cumsum(np.concatenate([[0.0], pad * pad])); env = np.sqrt((c[2 * w2:] - c[:-2 * w2]) / (2 * w2))[:len(mm0)]
            g = np.clip((env.mean() / np.maximum(env, 1e-6)) ** 0.85, 0.3, 3.5)
            y = y * g[:, None]
        y = y * (10 ** (LOOP_RMS[name] / 20) / max(rms(y.mean(axis=1)), 1e-6))
        y = soft(y, 0.7)
        # how even it is: the loudest and quietest quarter second
        w = int(0.25 * SR); mm = y.mean(axis=1); blocks = [db(rms(mm[i:i + w])) for i in range(0, len(mm) - w, w)]
        f, strength = note(mm)
        write(y, os.path.join(REPO, "audio/ride", name[5:] + ".ogg"), 5, os.path.join(LISTEN, name + ".mp3"))
        rep[name] = {"s": round(len(y) / SR, 2), "rms": round(db(rms(mm)), 1), "peak": round(db(np.abs(y).max()), 1), "raw_peak": round(db(raw_peak), 1),
                     "seam_likeness": round(best, 3), "range_db": round(max(blocks) - min(blocks), 1), "cycle_hz": round(f, 2), "cycle_strength": round(strength, 2)}
for k, v in rep.items(): print(k, v)
json.dump(rep, open(os.path.join(LISTEN, "report.json"), "w"), indent=1)
