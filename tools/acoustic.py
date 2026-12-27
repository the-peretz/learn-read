"""Experimental time-warped log-mel comparison. Thresholds require speaker validation."""
import numpy as np

def features(signal):
    if len(signal) < 800 or len(signal) > 16000 * 181:
        return None
    x = np.asarray(signal, dtype=np.float32)
    frames = np.lib.stride_tricks.sliding_window_view(x, 400)[::320]
    rms = np.sqrt(np.mean(frames**2, axis=1))
    if not np.isfinite(rms).all() or rms.max() < 0.004:
        return None
    voiced = frames[rms > max(0.002, rms.max() * 0.05)]
    if len(voiced) < 5 or len(voiced) > 2250:
        return None
    spec = abs(np.fft.rfft(voiced * np.hanning(400), 512))**2
    edges = np.geomspace(750, 8000, 26) - 700
    bins = np.arange(257) * 16000 / 512
    filters = np.stack([np.maximum(0, np.minimum((bins-a)/(b-a), (c-bins)/(c-b)))
                        for a,b,c in zip(edges, edges[1:], edges[2:])])
    mel = np.log(1e-7 + spec @ filters.T)
    mel -= mel.mean(axis=1, keepdims=True)
    mel -= 0.7 * mel.mean(axis=0, keepdims=True)
    return mel / np.maximum(1e-8, np.linalg.norm(mel, axis=1, keepdims=True))

def compare(audio, reference):
    x, y = features(audio), features(reference)
    if x is None or y is None or not 0.45 <= len(x)/len(y) <= 2.5:
        return "unknown"
    costs = np.maximum(0, 1 - x @ y.T)
    n, m = costs.shape
    prev = np.full(m+1, np.inf)
    prev[0] = 0
    for i, row in enumerate(costs, 1):
        cur = np.full(m+1, np.inf)
        center = int(i*m/n)
        window = max(8, int(m*.27))
        for j in range(max(1, center-window), min(m, center+window)+1):
            cur[j] = row[j-1] + min(prev[j-1], prev[j]+.03, cur[j-1]+.03)
        prev = cur
    distance = prev[m]/max(n,m)
    return "match" if distance < .24 else "near" if distance < .29 else "unknown"
