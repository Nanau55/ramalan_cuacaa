import json
import os

import joblib
import pandas as pd
from sklearn.linear_model import LogisticRegression
from sklearn.metrics import accuracy_score, f1_score
from sklearn.model_selection import train_test_split
from sklearn.pipeline import Pipeline
from sklearn.preprocessing import StandardScaler

import sys
sys.path.insert(0, os.path.abspath(os.path.join(os.path.dirname(__file__), "..")))
from dataset import load_data

MODEL_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "models"))
MODEL_PATH = os.path.join(MODEL_DIR, "weather_model.joblib")
CLASSES_PATH = os.path.join(MODEL_DIR, "weather_classes.json")
METRICS_PATH = os.path.join(MODEL_DIR, "metrics.json")

FEATURES = [
    "suhu_min_c",
    "suhu_max_c",
    "suhu_rata_rata_c",
    "kelembaban_persen",
    "curah_hujan_mm",
    "kecepatan_angin_kmh",
    "tekanan_udara_hpa",
    "tutupan_awan_persen",
]

TARGET = "kondisi_cuaca"

def main():
    os.makedirs(MODEL_DIR, exist_ok=True)

    df = load_data()
    df = df.dropna(subset=FEATURES + [TARGET])

    X = df[FEATURES]
    y = df[TARGET]
    classes = sorted(y.dropna().unique().tolist())

    X = X.loc[y.index]
    y = y.loc[y.index]

    X_train, X_test, y_train, y_test = train_test_split(
        X, y, test_size=0.2, random_state=42, stratify=y
    )

    model = Pipeline([
        ("scaler", StandardScaler()),
        ("clf", LogisticRegression(max_iter=2000)),
    ])
    model.fit(X_train, y_train)

    y_pred = model.predict(X_test)
    metrics = {
        "accuracy": float(accuracy_score(y_test, y_pred)),
        "f1_macro": float(f1_score(y_test, y_pred, average="macro")),
    }

    joblib.dump(model, MODEL_PATH)
    with open(CLASSES_PATH, "w", encoding="utf-8") as f:
        json.dump(classes, f, ensure_ascii=False, indent=2)
    with open(METRICS_PATH, "w", encoding="utf-8") as f:
        json.dump(metrics, f, ensure_ascii=False, indent=2)

    print(metrics)

if __name__ == "__main__":
    main()
