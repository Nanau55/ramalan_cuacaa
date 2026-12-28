import json
import os
import re
import random
import urllib.parse
import urllib.request
from datetime import datetime, timedelta

import joblib
import pandas as pd
from fastapi import APIRouter, HTTPException
from pydantic import BaseModel

# Try to import Gemini
try:
    import google.generativeai as genai
    GEMINI_AVAILABLE = True
except ImportError:
    GEMINI_AVAILABLE = False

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

_model = None
_classes = None
_default_features = None
_dataset = None
_gemini_model = None

def _load_env():
    env_path = os.path.abspath(os.path.join(os.path.dirname(__file__), ".env"))
    if os.path.exists(env_path):
        with open(env_path, "r", encoding="utf-8") as f:
            for line in f:
                line = line.strip()
                if not line or line.startswith("#") or "=" not in line:
                    continue
                key, _, value = line.partition("=")
                os.environ.setdefault(key.strip(), value.strip())

_load_env()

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

def _get_gemini_model():
    global _gemini_model
    if _gemini_model is None and GEMINI_AVAILABLE:
        api_key = os.environ.get("GEMINI_API_KEY", "")
        if api_key:
            genai.configure(api_key=api_key)
            _gemini_model = genai.GenerativeModel(os.environ.get("GEMINI_MODEL") or "gemini-3.5-flash-lite")
    return _gemini_model

def _get_default_features():
    global _default_features
    if _default_features is None:
        df = pd.read_csv(DATASET_PATH, sep=";")
        _default_features = df[NUMERIC_FEATURES].iloc[-1].to_dict()
    return _default_features

def _get_dataset():
    global _dataset
    if _dataset is None:
        _dataset = pd.read_csv(DATASET_PATH, sep=";")
    return _dataset

def _parse_date(date_str):
    try:
        return datetime.strptime(date_str, "%d/%m/%Y")
    except ValueError:
        return None

def _format_date(dt):
    return dt.strftime("%d/%m/%Y")

def _parse_message(message: str):
    msg = message.lower()
    day = None
    hour = None
    is_besok = "besok" in msg

    m_day = re.search(r"tanggal\s*(\d{1,2})", msg) or re.search(r"tgl\s*(\d{1,2})", msg)
    if m_day:
        day = int(m_day.group(1))

    m_hour = re.search(r"jam\s*(\d{1,2})", msg) or re.search(r"pukul\s*(\d{1,2})", msg)
    if m_hour:
        hour = int(m_hour.group(1))
        if "sore" in msg or "malam" in msg:
            if hour < 12:
                hour += 12
        elif "siang" in msg:
            if hour < 11:
                hour += 12

    if day is None and not is_besok:
        m = re.search(r"(\d{1,2})\s*jam\s*(\d{1,2})", msg)
        if m:
            day = int(m.group(1))
            hour = int(m.group(2))

    return day, hour, is_besok

def _lookup_by_date(day, hour):
    if day is None and hour is None:
        return None
    df = _get_dataset()
    mask = pd.Series([True] * len(df))
    if day is not None:
        df_day = df["tanggal"].str.split("/").str[0].astype(int)
        mask = mask & (df_day == day)
    if hour is not None:
        df_hour = df["jam"].str.split(":").str[0].astype(int)
        mask = mask & (df_hour == hour)
    matches = df[mask]
    if len(matches) > 0:
        return matches.iloc[0]
    return None

def _lookup_by_full_date(date_str, hour):
    df = _get_dataset()
    mask = df["tanggal"] == date_str
    if hour is not None:
        df_hour = df["jam"].str.split(":").str[0].astype(int)
        mask = mask & (df_hour == hour)
    matches = df[mask]
    if len(matches) > 0:
        return matches.iloc[0]
    return None

def _lookup_exact(data):
    if data.suhu_min_c is None or data.suhu_min_c == 0:
        return None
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

def _get_time_of_day(hour):
    if hour is None:
        return ""
    if 1 <= hour <= 10:
        return "pagi"
    elif 11 <= hour <= 14:
        return "siang"
    elif 15 <= hour <= 17:
        return "sore"
    else:
        return "malam"

GREETINGS = ["hai", "halo", "hello", "hi", "hey", "selamat", "pagi", "siang", "sore", "malam", "assalamualaikum", "apa kabar"]

# Lokasi untuk prakiraan cuaca (Semarang)
LATITUDE = -6.99
LONGITUDE = 110.42

def _forecast_features(offset):
    """Ambil prakiraan Open-Meteo, lalu samakan satuannya dengan dataset."""
    query = urllib.parse.urlencode({
        "latitude": LATITUDE,
        "longitude": LONGITUDE,
        "daily": "temperature_2m_min,temperature_2m_max,temperature_2m_mean,"
                 "relative_humidity_2m_mean,precipitation_sum,wind_speed_10m_mean,"
                 "pressure_msl_mean,cloud_cover_mean",
        "timezone": "Asia/Jakarta",
        "forecast_days": 3,
    })
    url = "https://api.open-meteo.com/v1/forecast?" + query
    with urllib.request.urlopen(url, timeout=10) as response:
        daily = json.load(response)["daily"]

    def value(key):
        return float(daily[key][offset])

    # Dataset menyimpan suhu, hujan, angin, dan tekanan dalam satuan x10
    features = {
        "suhu_min_c": value("temperature_2m_min") * 10,
        "suhu_max_c": value("temperature_2m_max") * 10,
        "suhu_rata_rata_c": value("temperature_2m_mean") * 10,
        "kelembaban_persen": value("relative_humidity_2m_mean"),
        "curah_hujan_mm": value("precipitation_sum") * 10,
        "kecepatan_angin_kmh": value("wind_speed_10m_mean") * 10,
        "tekanan_udara_hpa": value("pressure_msl_mean") * 10,
        "tutupan_awan_persen": value("cloud_cover_mean"),
    }
    return daily["time"][offset], features

class ChatRequest(BaseModel):
    message: str
    suhu_min_c: float = None
    suhu_max_c: float = None
    suhu_rata_rata_c: float = None
    kelembaban_persen: float = None
    curah_hujan_mm: float = None
    kecepatan_angin_kmh: float = None
    tekanan_udara_hpa: float = None
    tutupan_awan_persen: float = None

@router.post("/")
def chatbot_cuaca(data: ChatRequest):
    model, classes = _load_artifacts()
    msg = data.message.lower().strip()

    # Check if it's a pure greeting (no weather question)
    is_weather_question = any(kw in msg for kw in ["hujan", "cerah", "panas", "cuaca", "besok", "lusa", "hari ini", "tanggal", "jam", "ramalan", "prediksi"])
    is_greeting = any(g in msg for g in GREETINGS) and not is_weather_question

    if is_greeting:
        greetings = [
            "Halo! Ada yang bisa saya bantu tentang cuaca? 😊",
            "Hai! Mau tanya cuaca hari ini atau besok?",
            "Halo! Silakan tanya cuaca Semarang kapan saja.",
            "Hi! Ada pertanyaan tentang cuaca?",
        ]
        return {
            "reply": random.choice(greetings),
            "ramalan": None,
            "kelas_tersedia": classes
        }

    # Hari ini / besok / lusa: prakiraan asli + model sendiri
    offset = None
    if "lusa" in msg:
        offset = 2
    elif "besok" in msg:
        offset = 1
    elif "hari ini" in msg:
        offset = 0

    if offset is not None and "tanggal" not in msg and "tgl" not in msg:
        label = ["Hari ini", "Besok", "Lusa"][offset]
        try:
            date, features = _forecast_features(offset)
        except Exception as error:
            print("Gagal mengambil prakiraan:", error)
            return {
                "reply": "Maaf, data prakiraan sedang tidak bisa diambil. Coba lagi sebentar.",
                "ramalan": None,
                "kelas_tersedia": classes,
            }
        prediction = model.predict(pd.DataFrame([features]))[0]
        tanggal = datetime.strptime(date, "%Y-%m-%d").strftime("%d/%m/%Y")
        reply = (
            f"{label} ({tanggal}) diprediksi {prediction}, suhu "
            f"{features['suhu_min_c'] / 10:.0f}-{features['suhu_max_c'] / 10:.0f}°C."
        )
        if "Hujan" in prediction:
            reply += " Sediakan payung ya!"
        return {"reply": reply, "ramalan": prediction, "kelas_tersedia": classes}

    # Try to parse date/time from message
    day, hour, is_besok = _parse_message(data.message)

    prediction = None
    display_day = day
    display_hour = hour

    # Handle "besok" - use last date in dataset + 1 day
    if is_besok and day is None:
        df = _get_dataset()
        last_date_str = df["tanggal"].iloc[-1]
        last_date = _parse_date(last_date_str)
        if last_date:
            besok_date = last_date + timedelta(days=1)
            besok_date_str = _format_date(besok_date)
            row = _lookup_by_full_date(besok_date_str, hour)
            if row is not None:
                prediction = row["kondisi_cuaca"]
                display_day = besok_date.day
            else:
                # No data for besok, use model with last day's features
                last_day_rows = df[df["tanggal"] == last_date_str]
                if hour is not None:
                    matching = last_day_rows[last_day_rows["jam"].str.startswith(f"{hour:02d}:")]
                    if len(matching) > 0:
                        row = matching.iloc[0]
                    else:
                        row = last_day_rows.iloc[-1]
                else:
                    row = last_day_rows.iloc[-1]
                features = row[NUMERIC_FEATURES].to_dict()
                x = pd.DataFrame([features])
                prediction = model.predict(x)[0]
                display_day = besok_date.day
                if hour is None:
                    hour = int(row["jam"].split(":")[0])
                    display_hour = hour

    if prediction is None:
        row = _lookup_by_date(day, hour)
        if row is not None:
            prediction = row["kondisi_cuaca"]
        else:
            # Fallback: use provided features or defaults
            defaults = _get_default_features()
            has_data = data.suhu_min_c is not None and data.suhu_min_c != 0
            if has_data:
                features = {
                    "suhu_min_c": data.suhu_min_c,
                    "suhu_max_c": data.suhu_max_c,
                    "suhu_rata_rata_c": data.suhu_rata_rata_c,
                    "kelembaban_persen": data.kelembaban_persen,
                    "curah_hujan_mm": data.curah_hujan_mm,
                    "kecepatan_angin_kmh": data.kecepatan_angin_kmh,
                    "tekanan_udara_hpa": data.tekanan_udara_hpa,
                    "tutupan_awan_persen": data.tutupan_awan_persen,
                }
                exact = _lookup_exact(data)
                if exact is not None:
                    prediction = exact
                else:
                    x = pd.DataFrame([features])
                    prediction = model.predict(x)[0]
            else:
                df = _get_dataset()
                row = df.iloc[-1]  # data terakhir, bukan acak
                features = row[NUMERIC_FEATURES].to_dict()
                x = pd.DataFrame([features])
                prediction = model.predict(x)[0]
                if day is None:
                    display_day = int(row["tanggal"].split("/")[0])
                if hour is None:
                    display_hour = int(row["jam"].split(":")[0])

    if display_day is None:
        display_day = ""
    if display_hour is None:
        display_hour = ""

    time_label = _get_time_of_day(display_hour if isinstance(display_hour, int) else None)

    # Generate natural response based on question context
    is_hujan = "hujan" in prediction.lower()
    if "hujan" in msg:
        if is_hujan:
            reply = f"Tanggal {display_day} jam {display_hour} ({time_label}): diprediksi {prediction}, jadi kemungkinan hujan. Sediakan payung ya!"
        else:
            reply = f"Tanggal {display_day} jam {display_hour} ({time_label}): diprediksi {prediction}, sepertinya tidak hujan. Aman tanpa payung!"
    elif "cerah" in msg or "panas" in msg:
        if "Cerah" in prediction:
            reply = f"Besok cerah! Cocok untuk aktivitas outdoor."
        else:
            reply = f"Besok diprediksi {prediction}, tidak terlalu cerah."
    else:
        reply = f"Cuaca besok diprediksi: {prediction}."

    reply = reply.replace("  ", " ").strip()

    # If Gemini is available and user asks a general question, enhance with AI
    gemini = _get_gemini_model()
    if gemini is not None and not any(kw in msg for kw in ["hujan", "cerah", "panas", "tanggal", "jam", "besok"]):
        try:
            prompt = f"Jawab pertanyaan berikut dalam bahasa Indonesia secara singkat dan ramah: {data.message}. Konteks: prediksi cuaca besok adalah {prediction}."
            gemini_reply = gemini.generate_content(prompt)
            if gemini_reply and gemini_reply.text:
                reply = gemini_reply.text.strip()
        except Exception:
            pass

    return {
        "reply": reply,
        "ramalan": prediction,
        "kelas_tersedia": classes
    }