import os, json
from datetime import datetime, timedelta
import joblib
import pandas as pd
from fastapi import APIRouter, HTTPException
from pydantic import BaseModel

router = APIRouter()
MODEL_PATH = os.path.join(os.path.dirname(__file__), "models", "arima_temp.joblib")
LAST_PATH = os.path.join(os.path.dirname(__file__), "models", "last_dt.json")
_fit = None
_last = None

def _load():
    global _fit, _last
    if _fit is None:
        if not os.path.exists(MODEL_PATH):
            raise HTTPException(status_code=503, detail="Model ARIMA belum tersedia. Jalankan training/train_arima.py.")
        _fit = joblib.load(MODEL_PATH)
    if _last is None:
        with open(LAST_PATH) as f:
            _last = datetime.strptime(json.load(f)["last"], "%Y-%m-%d %H:%M:%S")
    return _fit, _last

class ForecastInput(BaseModel):
    tanggal: str
    jam: int

@router.post("/")
def forecast_temp(data: ForecastInput):
    fit, last = _load()
    base = None
    for fmt in ("%d/%m/%Y", "%Y-%m-%d", "%d-%m-%Y"):
        try:
            base = datetime.strptime(data.tanggal, fmt).date()
            break
        except ValueError:
            continue
    if base is None:
        raise HTTPException(status_code=400, detail="Format tanggal tidak valid. Gunakan dd/MM/yyyy atau yyyy-MM-dd.")
    target = datetime(base.year, base.month, base.day, data.jam, 0, 0)
    if target <= last:
        raise HTTPException(status_code=400, detail="Tanggal harus setelah data terakhir.")
    steps = int((target - last).total_seconds() // 3600)
    if steps < 1:
        steps = 1
    fc = fit.forecast(steps=steps)
    pred = fc.iloc[-1] if hasattr(fc, "iloc") else fc[-1]
    return {"ramalan_suhu": int(round(float(pred))), "satuan": "x10 (bagi 10 = C)", "steps": steps}
