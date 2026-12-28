"""
Quantisation accuracy of the int8 pipeline vs the float PyTorch model.
Run from your project folder:   python3 quant_accuracy.py
Needs: channel_est_model.pt  and  include/weights.h
"""
import re, sys, os
import numpy as np
import torch

MODEL = 'model/channel_est_model.pt'
HDR   = 'include/weights.h'
N_SAMPLES = 1000
LAYERS = ['fc1', 'fc2', 'fc3']

def load_state(path):
    obj = torch.load(path, map_location='cpu', weights_only=False)
    sd = obj.state_dict() if hasattr(obj, 'state_dict') else obj
    for key in ('model_state_dict', 'state_dict'):
        if isinstance(sd, dict) and key in sd: sd = sd[key]
    return {k: v.detach().cpu().numpy().astype(np.float64) for k, v in sd.items()}

def parse_header(path):
    txt = open(path).read()
    arrs, scales = {}, {}
    for m in re.finditer(r'static const int8_t\s+(\w+)\[\]\s*=\s*\{([^}]*)\}', txt):
        arrs[m.group(1)] = np.array([int(v) for v in m.group(2).split(',') if v.strip()], dtype=np.int64)
    for m in re.finditer(r'static const float\s+(\w+?)_scale\s*=\s*([-\d.eE+]+)f', txt):
        scales[m.group(1)] = float(m.group(2))
    return arrs, scales

def fq(x):
    """per-sample int8 fake-quantisation of activations"""
    s = 127.0 / np.maximum(np.abs(x).max(axis=1, keepdims=True), 1e-12)
    return np.clip(np.round(x * s), -127, 127) / s

def forward(Ws, bs, x, act_quant=False):
    for i, (W, b) in enumerate(zip(Ws, bs)):
        x = x @ W.T + b
        if i < len(Ws) - 1: x = np.maximum(x, 0)       # ReLU on hidden layers (assumed)
        if act_quant: x = fq(x)
    return x

nmse = lambda est, ref: float(np.sum((est - ref) ** 2) / np.sum(ref ** 2))
db   = lambda v: 10 * np.log10(v) if v > 0 else float('-inf')

sd = load_state(MODEL)
arrs, scales = parse_header(HDR)

Wf, bf, Wq, bq, Wi = [], [], [], [], []
for L in LAYERS:
    W, b = sd[f'{L}.weight'], sd[f'{L}.bias']
    wi = arrs[f'{L}_weight'].reshape(W.shape)
    Wf.append(W); bf.append(b); Wi.append(wi)
    Wq.append(wi / scales[f'{L}_weight'])
    bq.append(arrs[f'{L}_bias'] / scales[f'{L}_bias'])
    err = np.abs(W - Wq[-1]).max()
    print(f'{L}: weight shape {W.shape}, max |w - dequant(w_int8)| = {err:.5f}',
          '' if err < 0.05 * np.abs(W).max() else '  <-- CHECK scale convention in export_weights.py')

in_dim = Wf[0].shape[1]
rng = np.random.default_rng(0)
x = rng.standard_normal((N_SAMPLES, in_dim))        # REPLACE with your real test inputs if you have them
if os.path.exists('test_inputs.npy'): x = np.load('test_inputs.npy').astype(np.float64)

# A) exactly what the Spike plug-in computes: layer 1 only, int8 x int8 -> int32, ReLU, no bias
sx = 127.0 / np.abs(x).max(axis=1, keepdims=True)
xq = np.clip(np.round(x * sx), -127, 127).astype(np.int64)
acc = xq @ Wi[0].T
y_int = np.maximum(acc, 0) / (scales['fc1_weight'] * sx)
y_ref = np.maximum(x @ Wf[0].T, 0)
A = nmse(y_int, y_ref)

# B) whole network, int8 weights only
ref = forward(Wf, bf, x)
B = nmse(forward(Wq, bq, x), ref)
# C) whole network, int8 weights and int8 activations
C = nmse(forward(Wq, bq, x, act_quant=True), ref)

print(f'\nSamples: {len(x)}   (input = {"test_inputs.npy" if os.path.exists("test_inputs.npy") else "random normal, replace with real data"})')
print(f'A) Plug-in path (layer 1, int8 MAC + ReLU) : NMSE = {A:.3e}  ({db(A):.1f} dB)')
print(f'B) Full network, int8 weights               : NMSE = {B:.3e}  ({db(B):.1f} dB)')
print(f'C) Full network, int8 weights + activations : NMSE = {C:.3e}  ({db(C):.1f} dB)')
