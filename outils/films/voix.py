"""Voix des films : Supertonic 3 (Supertone, OpenRAIL-M) par sherpa-onnx, sans aucun effet robotisant.

Modèle à décompresser dans $VOIX : sherpa-onnx-supertonic-3-tts-int8-2026-05-11 (versions « tts-models » de k2-fsa/sherpa-onnx).
Voix 0 à 4 : femmes ; 5 à 9 : hommes.
"""
import os
import numpy as np
import sherpa_onnx as so
D = os.path.join(os.environ.get("VOIX", "/tmp/voix"), "sherpa-onnx-supertonic-3-tts-int8-2026-05-11", "")
_t = None


def dire(morceaux, voix, vitesse=.95, pas=24):
    """morceaux : textes et silences en secondes. Renvoie (son, fréquence)."""
    global _t
    if _t is None: _t = so.OfflineTts(so.OfflineTtsConfig(model=so.OfflineTtsModelConfig(supertonic=so.OfflineTtsSupertonicModelConfig(*[D + f for f in ("duration_predictor.int8.onnx", "text_encoder.int8.onnx", "vector_estimator.int8.onnx", "vocoder.int8.onnx", "tts.json", "unicode_indexer.bin", "voice.bin")]), num_threads=2)))
    s = []
    for m in morceaux:
        if isinstance(m, (int, float)): s.append(np.zeros(int(_t.sample_rate * m))); continue
        g = so.GenerationConfig(); g.sid = voix; g.num_steps = pas; g.speed = vitesse; g.extra = {"lang": "fr"}; a = np.array(_t.generate(m, g).samples, float); i = np.where(abs(a) > .012 * abs(a).max())[0]; a = a[max(0, i[0] - 900):i[-1] + 2600]; n = 600; a[:n] *= np.linspace(0, 1, n); a[-n:] *= np.linspace(1, 0, n); s.append(a)
    s = np.concatenate(s); return s / abs(s).max(), _t.sample_rate


_r = None


def meilleure(morceaux, voix, vitesse=.95, essais=5):
    """Plusieurs prises ; si la reconnaissance vocale est là ($ECOUTE), on garde celle qu'elle comprend le mieux."""
    global _r
    M = os.environ.get("ECOUTE", "/tmp/asr/sherpa-onnx-whisper-small/")
    if not os.path.isdir(M): return dire(morceaux, voix, vitesse)
    import difflib, re
    if _r is None: _r = so.OfflineRecognizer.from_whisper(encoder=M + "small-encoder.int8.onnx", decoder=M + "small-decoder.int8.onnx", tokens=M + "small-tokens.txt", language="fr")
    n = lambda s: re.sub(r"[^a-zàâéèêëîïôûùç0-9 ]", " ", s.lower().replace("-", " ").replace("'", " ")).split(); mieux = None
    for _ in range(essais):
        s, r = dire(morceaux, voix, vitesse); x = np.interp(np.arange(0, len(s), r / 16000), np.arange(len(s)), s).astype(np.float32); x = np.concatenate([np.zeros(6400, np.float32), x, np.zeros(max(6400, 64000 - len(x)), np.float32)]); q = _r.create_stream(); q.accept_waveform(16000, x); _r.decode_stream(q); k = difflib.SequenceMatcher(None, " ".join(n(" ".join(m for m in morceaux if isinstance(m, str)))), " ".join(n(q.result.text))).ratio()
        if mieux is None or k > mieux[0]: mieux = (k, s, r, q.result.text)
        if k >= .985: break
    print(round(mieux[0], 2), mieux[3], flush=True); return mieux[1], mieux[2]
