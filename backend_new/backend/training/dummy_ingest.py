import os, sys, random, datetime
import pandas as pd

sys.path.insert(0, os.path.abspath(os.path.join(os.path.dirname(__file__), "..")))
from dataset import load_data, DEFAULT_PATH

df = load_data()
last_dt = pd.to_datetime(df["tanggal"].iloc[-1] + " " + df["jam"].iloc[-1], format="%d/%m/%Y %H:%M:%S")
rows = []
for i in range(1, 25):
    dt = last_dt + datetime.timedelta(hours=i)
    base = df.iloc[-1]
    rows.append({
        "tanggal": dt.strftime("%d/%m/%Y"),
        "jam": dt.strftime("%H:%M:%S"),
        "suhu_min_c": base["suhu_min_c"] + random.randint(-5,5),
        "suhu_max_c": base["suhu_max_c"] + random.randint(-5,5),
        "suhu_rata_rata_c": base["suhu_rata_rata_c"] + random.randint(-5,5),
        "kelembaban_persen": base["kelembaban_persen"] + random.randint(-3,3),
        "curah_hujan_mm": base["curah_hujan_mm"],
        "kecepatan_angin_kmh": base["kecepatan_angin_kmh"] + random.randint(-5,5),
        "tekanan_udara_hpa": base["tekanan_udara_hpa"],
        "tutupan_awan_persen": base["tutupan_awan_persen"],
        "kondisi_cuaca": base["kondisi_cuaca"],
        "ramalan_cuaca_besok": base["ramalan_cuaca_besok"],
    })
new_df = pd.DataFrame(rows)
combined = pd.concat([df, new_df], ignore_index=True)
combined.to_csv(DEFAULT_PATH, sep=";", index=False)
print("appended", len(rows))
