from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from predict import router as predict_router
from chatbot import router as chatbot_router
from forecast import router as forecast_router

app = FastAPI(title="Backend Ramalan Cuaca")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(predict_router, prefix="/predict")
app.include_router(chatbot_router, prefix="/chatbot")
app.include_router(forecast_router, prefix="/forecast")
