import os
import shutil
import tempfile
from pathlib import Path

from fastapi import FastAPI, UploadFile, File, Form, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import FileResponse
from gradio_client import Client

app = FastAPI(title="ALPHA AI VIDEO STUDIO")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

HF_SPACE = "Lightricks/LTX-2-3"
client = None


def get_client():
    global client

    if client is None:
        client = Client(HF_SPACE)

    return client


@app.get("/")
def home():
    return {
        "app": "ALPHA AI VIDEO STUDIO",
        "status": "online",
        "model": HF_SPACE
    }


@app.get("/health")
def health():
    return {"status": "online"}


@app.post("/generate")
def generate(
    image: UploadFile = File(...),
    prompt: str = Form(...)
):
    image_path = None

    try:
        suffix = Path(image.filename or "photo.jpg").suffix or ".jpg"

        with tempfile.NamedTemporaryFile(
            delete=False,
            suffix=suffix
        ) as temp:
            shutil.copyfileobj(image.file, temp)
            image_path = temp.name

        ai = get_client()

        result = ai.predict(
            image_path,
            prompt,
            3.0,
            False,
            10,
            True,
            1024,
            1536,
            api_name="/generate_video"
        )

        if not result:
            raise RuntimeError("AI tidak menghasilkan video.")

        video_result = (
            result[0]
            if isinstance(result, (list, tuple))
            else result
        )

        if isinstance(video_result, dict):
            video_result = (
                video_result.get("path")
                or video_result.get("video")
            )

        if not video_result:
            raise RuntimeError("File video hasil AI tidak ditemukan.")

        video_path = Path(video_result)

        if not video_path.is_file():
            raise RuntimeError("File video tidak tersedia.")

        return FileResponse(
            path=str(video_path),
            media_type="video/mp4",
            filename="alpha_ai_video.mp4"
        )

    except Exception as error:
        print("AI GENERATION ERROR:", repr(error))

        raise HTTPException(
            status_code=502,
            detail=str(error)
        )

    finally:
        if image_path and os.path.exists(image_path):
            os.remove(image_path)
