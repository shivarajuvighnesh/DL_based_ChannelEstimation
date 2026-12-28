# model/train_channel_est.py
import torch
import torch.nn as nn
import numpy as np

# Simple FC network for OFDM channel estimation
# Input:  pilot observations (complex -> 2x real = 2*Np features)
# Output: channel estimates at all subcarriers (2*Nsc values)

class ChannelEstNet(nn.Module):
    def __init__(self, input_dim=32, hidden=64, output_dim=128):
        super().__init__()
        self.fc1 = nn.Linear(input_dim, hidden)
        self.fc2 = nn.Linear(hidden, hidden)
        self.fc3 = nn.Linear(hidden, output_dim)
        self.relu = nn.ReLU()

    def forward(self, x):
        x = self.relu(self.fc1(x))
        x = self.relu(self.fc2(x))
        return self.fc3(x)

# Generate dummy training data (replace with real OFDM data)
N = 10000
X = torch.randn(N, 32)   # pilot observations
Y = torch.randn(N, 128)  # true channel (real + imag)

model = ChannelEstNet()
optimizer = torch.optim.Adam(model.parameters(), lr=1e-3)
loss_fn = nn.MSELoss()

for epoch in range(50):
    pred = model(X)
    loss = loss_fn(pred, Y)
    optimizer.zero_grad()
    loss.backward()
    optimizer.step()
    if epoch % 10 == 0:
        print(f'Epoch {epoch}: loss = {loss.item():.4f}')

torch.save(model.state_dict(), 'channel_est_model.pt')
print('Model saved to channel_est_model.pt')
