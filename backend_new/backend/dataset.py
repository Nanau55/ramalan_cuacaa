import os
import pandas as pd

DEFAULT_PATH = os.path.abspath(
    os.path.join(os.path.dirname(__file__), "..", "dataset ramalan cuaca now.csv")
)

def load_data(path=None):
    if path is None:
        path = DEFAULT_PATH
    return pd.read_csv(path, sep=";")
