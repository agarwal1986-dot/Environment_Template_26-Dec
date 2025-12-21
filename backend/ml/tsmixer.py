import torch
import torch.nn as nn


class TimeMixMLP(nn.Module):
    def __init__(self, length: int, channels: int, hidden: int) -> None:
        super().__init__()
        self.fc = nn.Sequential(nn.Linear(length * channels, hidden), nn.ReLU(), nn.Linear(hidden, channels))
        self.length = length
        self.channels = channels
    def forward(self, x: torch.Tensor) -> torch.Tensor:
        b, seq_len, c = x.shape
        assert seq_len == self.length and c == self.channels
        y = self.fc(x.reshape(b, seq_len * c))
        return y

class FeatureMixMLP(nn.Module):
    def __init__(self, channels: int, hidden: int) -> None:
        super().__init__()
        self.fc = nn.Sequential(nn.Linear(channels, hidden), nn.ReLU(), nn.Linear(hidden, channels))
    def forward(self, x: torch.Tensor) -> torch.Tensor:
        return self.fc(x.mean(dim=1))

class TSMixer(nn.Module):
    def __init__(self, length: int, channels: int, hidden: int = 128, horizon: int = 10, blocks: int = 2) -> None:
        super().__init__()
        self.blocks = nn.ModuleList([
            nn.Sequential(TimeMixMLP(length, channels, hidden), nn.ReLU(), FeatureMixMLP(channels, hidden), nn.ReLU())
            for _ in range(blocks)
        ])
        self.proj = nn.Linear(channels, horizon)
        self.length = length
        self.channels = channels
    def forward(self, x: torch.Tensor) -> torch.Tensor:
        for blk in self.blocks:
            y_time = blk[0](x)
            y_feat = blk[2](x)
            x = x + y_time.unsqueeze(1) + y_feat.unsqueeze(1)
        y = x.mean(dim=1)
        return self.proj(y)
