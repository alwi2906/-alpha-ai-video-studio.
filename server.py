    import os
import tempfile
from pathlib import Path

from fastapi import FastAPI, UploadFile, File, Form, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import FileResponse
from PIL import Image, ImageOps
from gradio_client import Client
from starlette.background import BackgroundTask
from starlette.concurrency import run_in_threadpool

app = FastAPI(title="ALPHA AI VIDEO STUDIO")

app.add_middleware(
    CORSMiddleware,
 allow_origins=["*"],
 allow_credentials=True,
 allow_methods=["*"],
 allow_headers=["*"],
)

HF_SPACE = "zerogpu-aoti/wan2-2-fp8da-aoti-faster"
HF_API = "/generate_video"

NEGATIVE_PROMPT = (
    "static image, frozen frame, no movement, blurry, low quality, "
    "distorted face, deformed body, extra limbs, extra fingers, "
    "duplicate person, unwanted objects, scene replacement"
)

client = None


def get_client():
    global client
    if client is None:
        print("ALPHA: connecting to Wan 2.2 I2V Space...")
 client = Client(HF_SPACE, verbose=False)
    return client


def extract_video_path(result):
    if isinstance(result, (list, tuple)):
 result = result[0] if result else None

    if isinstance(result, dict):
 result = result.get("path") or result.get("video")

    if isinstance(result, dict):
 result = result.get("path")

    if not result:
        raise RuntimeError("Wan 2.2 tidak mengembalikan file video.")

    path = Path(str(result))
    if not path.is_file():
        raise RuntimeError(f"File video hasil AI tidak ditemukan: {result}")

    return str(path)


@app.get("/")
def home():
    return {
        "app": "ALPHA AI VIDEO STUDIO",
        "status": "online",
        "model": "Wan 2.2 I2V 14B Fast",
        "mode": "Image-to-Video",
        "formats": ["JPG", "JPEG", "PNG", "WEBP"],
    }


@app.get("/health")
def health():
    return {"status": "online", "model": "Wan 2.2 I2V 14B Fast"}


@app.post("/generate")
async def generate(
    image: UploadFile = File(...),
    prompt: str = Form(...)
):
    if not prompt.strip():
        raise HTTPException(
            status_code=400,
            detail="Tuliskan gerakan yang ingin dibuat."
        )

    input_path = None
    output_path = None

    try:
        suffix = Path(image.filename or "photo.jpg").suffix.lower()
        if suffix not in [".jpg", ".jpeg", ".png", ".webp"]:
            suffix = ".png"

        with tempfile.NamedTemporaryFile(
            suffix=".png", delete=False
        ) as temp:
            input_path = temp.name

        with Image.open(image.file) as source:
            photo = ImageOps.exif_transpose(source).convert("RGB")
            photo.save(input_path, format="PNG")

        motion_prompt = (
            "Make this image come alive with clear, natural, cinematic motion. "
            "Animate the original main subject while preserving its identity, "
            "face, clothing and the original scene. The requested movement is: "
            + prompt.strip()
        )

        print("ALPHA: sending image to Wan 2.2 I2V...")

        ai = get_client()
        result = await run_in_threadpool(
            lambda: ai.predict(
                input_path,
                motion_prompt,
                6,
                NEGATIVE_PROMPT,
                3.5,
                1.0,
                1.0,
                42,
                True,
                api_name=HF_API,
            )
        )

        output_path = extract_video_path(result)
        print("ALPHA: video generated:", output_path)

        return FileResponse(
            output_path,
            media_type="video/mp4",
            filename="alpha_ai_video.mp4",
            background=BackgroundTask(
                lambda: os.path.exists(output_path) and os.remove(output_path)
            ),
        )

    except Exception as error:
        print("WAN 2.2 GENERATION ERROR:", repr(error))
        raise HTTPException(
            status_code=502,
            detail=f"Wan 2.2 gagal membuat video: {str(error)}"
        )

    finally:
        if input_path and os.path.exists(input_path):
            os.remove(input_path)
