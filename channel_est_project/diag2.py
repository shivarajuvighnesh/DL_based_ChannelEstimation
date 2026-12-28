import re, numpy as np, torch
obj = torch.load('model/channel_est_model.pt', map_location='cpu', weights_only=False)
sd = obj.state_dict() if hasattr(obj, 'state_dict') else obj
txt = open('include/weights.h').read()
for L in ('fc1', 'fc2', 'fc3'):
    W = sd[f'{L}.weight'].detach().numpy()
    m = re.search(rf'{L}_weight\[\]\s*=\s*\{{([^}}]*)\}}', txt)
    q = np.array([int(v) for v in m.group(1).split(',') if v.strip()])
    s = float(re.search(rf'{L}_weight_scale\s*=\s*([-\d.eE+]+)f', txt).group(1))
    print(L, '| max|W| =', round(float(abs(W).max()), 4), '| 127/scale =', round(127/s, 4),
          '| corr =', round(float(np.corrcoef(W.flatten(), q)[0, 1]), 3),
          '| corr transposed =', round(float(np.corrcoef(W.T.flatten(), q)[0, 1]), 3))
