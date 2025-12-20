# backend/ml/eval_torch_mlp.py
import torch
from sklearn.metrics import accuracy_score, roc_auc_score

from backend.ml.torch_mlp import load_scorer


def evaluate(model_path: str, X_val: torch.Tensor, y_val: torch.Tensor) -> None:
    # Load trained model
    model = load_scorer(model_path)
    model.eval()

    # Forward pass
    with torch.no_grad():
        logits = model(X_val).squeeze()
        probs = torch.sigmoid(logits)

    # Convert to numpy for metrics
    y_true = y_val.numpy()
    y_pred = (probs.numpy() > 0.5).astype(int)

    # Metrics
    acc = accuracy_score(y_true, y_pred)
    auc = roc_auc_score(y_true, probs.numpy())

    print(f"Accuracy: {acc:.4f}")
    print(f"ROC-AUC : {auc:.4f}")


if __name__ == "__main__":
    # Example: fake validation data (replace with real dataset)
    X_val = torch.randn(100, 80)  # 100 samples, 80 features
    y_val = torch.randint(0, 2, (100,))  # binary labels

    evaluate("models/scorer.pt", X_val, y_val)
