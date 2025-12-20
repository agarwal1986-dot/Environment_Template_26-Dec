
import numpy as np

def make_80_features(ohlcv: np.ndarray) -> np.ndarray:
    assert ohlcv.ndim == 2 and ohlcv.shape[1] >= 5
    o,h,l,c,v = (ohlcv[:,0], ohlcv[:,1], ohlcv[:,2], ohlcv[:,3], ohlcv[:,4])
    ret = np.diff(c, prepend=c[0]) / (c + 1e-8)
    spread = (h - l) / (c + 1e-8)
    feats = []
    feats += [np.mean(ret), np.std(ret), np.max(ret), np.min(ret), np.median(ret),
              np.mean(spread), np.std(spread), np.max(spread), np.min(spread), np.median(spread)]
    for w in [5,10,20]:
        rr = rolling_stats(ret, w)
        ss = rolling_stats(spread, w)
        feats += rr + ss
    feats += [np.mean(v), np.std(v), np.max(v), np.min(v), np.median(v)]
    f = np.array(feats, dtype=np.float32)
    if f.size < 80:
        f = np.pad(f, (0,80-f.size))
    else:
        f = f[:80]
    return f

def rolling_stats(x: np.ndarray, w: int) -> list:
    if x.size < w:
        return [0.0]*5
    win = x[-w:]
    return [float(np.mean(win)), float(np.std(win)), float(np.max(win)), float(np.min(win)), float(np.median(win))]
