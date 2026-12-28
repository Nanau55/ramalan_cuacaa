import os, sys, json, joblib
import pandas as pd
from statsmodels.tsa.arima.model import ARIMA

sys.path.insert(0, os.path.abspath(os.path.join(os.path.dirname(__file__), "..")))
from dataset import load_data

MODEL_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "models"))
MODEL_PATH = os.path.join(MODEL_DIR, "arima_temp.joblib")
LAST_PATH = os.path.join(MODEL_DIR, "last_dt.json")

def main():
    os.makedirs(MODEL_DIR, exist_ok=True)
    df = load_data()
    df = df.dropna(subset=["tanggal","jam","suhu_rata_rata_c"])
    df["dt"] = pd.to_datetime(df["tanggal"] + " " + df["jam"], format="%d/%m/%Y %H:%M:%S")
    df = df.sort_values("dt")
    series = df["suhu_rata_rata_c"].astype(float).values
    model = ARIMA(series, order=(5,1,0))
    fit = model.fit()
    joblib.dump(fit, MODEL_PATH)
    with open(LAST_PATH, "w") as f:
        json.dump({"last": df["dt"].iloc[-1].strftime("%Y-%m-%d %H:%M:%S")}, f)
    print("trained", len(series))

if __name__ == "__main__":
    main()
