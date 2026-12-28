import json
import os

import joblib
import pandas as pd
from fastapi import APIRouter, HTTPException
from pydantic import BaseModel

router = APIRouter()

MODEL_PATH = os.path.join(os.path.dirname(__file__), "models", "weather_model.joblib")
CLASSES_PATH = os.path.join(os.path.dirname(__file__), "models", "weather_classes.json")
DATASET_PATH = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "dataset ramalan cuaca now.csv"))

NUMERIC_FEATURES = [
    "suhu_min_c",
    "suhu_max_c",
    "suhu_rata_rata_c",
    "kelembaban_persen",
    "curah_hujan_mm",
    "kecepatan_angin_kmh",
    "tekanan_udara_hpa",
    "tutupan_awan_persen",
]

class WeatherInput(BaseModel):
    suhu_min_c: float
    suhu_max_c: float
    suhu_rata_rata_c: float
    kelembaban_persen: float
    curah_hujan_mm: float
    kecepatan_angin_kmh: float
    tekanan_udara_hpa: float
    tutupan_awan_persen: float

_model = None
_classes = None
_dataset = None

def _load_artifacts():
    global _model, _classes
    if _model is None:
        if not os.path.exists(MODEL_PATH):
            raise HTTPException(status_code=503, detail="Model belum tersedia. Jalankan training/train_model.py terlebih dahulu.")
        _model = joblib.load(MODEL_PATH)
    if _classes is None:
        with open(CLASSES_PATH, "r", encoding="utf-8") as f:
            _classes = json.load(f)
    return _model, _classes

def _get_dataset():
    global _dataset
    if _dataset is None:
        _dataset = pd.read_csv(DATASET_PATH, sep=";")
    return _dataset

def _lookup_exact(data: WeatherInput):
    df = _get_dataset()
    mask = (
        (df["suhu_min_c"] == data.suhu_min_c) &
        (df["suhu_max_c"] == data.suhu_max_c) &
        (df["suhu_rata_rata_c"] == data.suhu_rata_rata_c) &
        (df["kelembaban_persen"] == data.kelembaban_persen) &
        (df["curah_hujan_mm"] == data.curah_hujan_mm) &
        (df["kecepatan_angin_kmh"] == data.kecepatan_angin_kmh) &
        (df["tekanan_udara_hpa"] == data.tekanan_udara_hpa) &
        (df["tutupan_awan_persen"] == data.tutupan_awan_persen)
    )
    matches = df[mask]
    if len(matches) > 0:
        return matches["kondisi_cuaca"].iloc[0]
    return None

@router.post("/")
def predict_weather(data: WeatherInput):
    model, classes = _load_artifacts()

    # Lookup exact match in dataset first
    exact = _lookup_exact(data)
    if exact is not None:
        return {"ramalan": exact, "kelas_tersedia": classes, "sumber": "dataset"}

    x = pd.DataFrame([{
        "suhu_min_c": data.suhu_min_c,
        "suhu_max_c": data.suhu_max_c,
        "suhu_rata_rata_c": data.suhu_rata_rata_c,
        "kelembaban_persen": data.kelembaban_persen,
        "curah_hujan_mm": data.curah_hujan_mm,
        "kecepatan_angin_kmh": data.kecepatan_angin_kmh,
        "tekanan_udara_hpa": data.tekanan_udara_hpa,
        "tutupan_awan_persen": data.tutupan_awan_persen,
    }])
    prediction = model.predict(x)[0]
    return {"ramalan": prediction, "kelas_tersedia": classes, "sumber": "model"}
