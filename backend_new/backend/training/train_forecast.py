import os, sys, json
import pandas as pd
import joblib
from sklearn.linear_model import LinearRegression
from sklearn.model_selection import train_test_split
from sklearn.metrics import mean_absolute_error

sys.path.insert(0, os.path.abspath(os.path.join(os.path.dirname(__file__), "..")))
from dataset import load_data

MODEL_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "models"))
MODEL_PATH = os.path.join(MODEL_DIR, "temp_model.joblib")

def main():
    os.makedirs(MODEL_DIR, exist_ok=True)
    df = load_data()
    df = df.dropna(subset=["tanggal","jam","suhu_rata_rata_c"])
    df["day"] = df["tanggal"].str.split("/").str[0].astype(int)
    df["month"] = df["tanggal"].str.split("/").str[1].astype(int)
    df["hour"] = df["jam"].str.split(":").str[0].astype(int)
    X = df[["month","day","hour"]]
    y = df["suhu_rata_rata_c"]
    Xtr,Xte,ytr,yte = train_test_split(X,y,test_size=0.2,random_state=42)
    model = LinearRegression()
    model.fit(Xtr,ytr)
    pred = model.predict(Xte)
    mae = mean_absolute_error(yte,pred)
    joblib.dump(model, MODEL_PATH)
    print({"mae": float(mae)})

if __name__ == "__main__":
    main()
