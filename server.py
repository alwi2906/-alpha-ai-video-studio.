import asyncio
import json
import os
import re
import subprocess
import uuid
from pathlib import Path
from urllib.parse import quote

import edge_tts
import httpx
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import FileResponse
from pydantic import BaseModel, Field

APP_NAME = "AI VIDEO EXECUTOR"
POLLINATIONS_BASE = "https://gen.pollinations.ai"
API_KEY = os.getenv("POLLINATIONS_API_KEY", "").strip()
TEXT_MODEL = os.getenv("POLLINATIONS_TEXT_MODEL", "openai")
VIDEO_MODEL = os.getenv("POLLINATIONS_VIDEO_MODEL", "alibaba/wan-2.2-fast")
VOICE = os.getenv("TTS_VOICE", "id-ID-GadisNeural")
JOB_DIR = Path(os.getenv("JOB_DIR", "/tmp/ai-video-executor"))
JOB_DIR.mkdir(parents=True, exist_ok=True)

app = FastAPI(title=APP_NAME, version="1.0.0")
app.add_middleware(CORSMiddleware, allow_origins=["*"], allow_credentials=False, allow_methods=["*"], allow_headers=["*"])
jobs = {}
job_lock = asyncio.Lock()


class VideoRequest(BaseModel):
    prompt: str = Field(min_length=8, max_length=1800)
    duration: int = Field(default=12, ge=12, le=20)
    aspect_ratio: str = Field(default="9:16", pattern="^(9:16|16:9|1:1)$")
    style: str = Field(default="cinematic realistic", max_length=80)


async def create_script(prompt: str, scene_count: int, style: str):
    if not API_KEY:
        raise RuntimeError("Server belum dikonfigurasi. Tambahkan POLLINATIONS_API_KEY pada environment backend.")
    system = (
        "You are a professional short-video director. Return ONLY valid JSON, no markdown. "
        "Use Indonesian for narration and concise Indonesian captions. "
        "Keep one coherent story and consistent subjects across scenes."
    )
    user = {
        "task": "Create a short video storyboard",
        "topic": prompt,
        "style": style,
        "scene_count": scene_count,
        "duration_per_scene_seconds": 4,
        "output_schema": {
            "title": "string",
            "narration": "complete Indonesian narration",
            "scenes": [
                {"visual_prompt": "detailed English video-generation prompt with action, camera, lighting and setting",
                 "caption": "short Indonesian subtitle, maximum 9 words",
                 "narration": "one short Indonesian sentence"}
            ]
        }
    }
    async with httpx.AsyncClient(timeout=90) as client:
        response = await client.post(
            f"{POLLINATIONS_BASE}/v1/chat/completions",
            headers={"Authorization": f"Bearer {API_KEY}"},
            json={"model": TEXT_MODEL, "temperature": 0.7,
                  "response_format": {"type": "json_object"},
                  "messages": [{"role": "system", "content": system},
                               {"role": "user", "content": json.dumps(user, ensure_ascii=False)}]},
        )
        response.raise_for_status()
        payload = response.json()
    content = payload["choices"][0]["message"]["content"]
    if isinstance(content, list):
        content = "".join(part.get("text", "") for part in content if isinstance(part, dict))
    match = re.search(r"\{.*\}", str(content), re.S)
    if not match:
        raise RuntimeError("AI naskah tidak mengembalikan JSON yang valid.")
    data = json.loads(match.group(0))
    scenes = data.get("scenes", [])
    if not isinstance(scenes, list) or len(scenes) < 2:
        raise RuntimeError("AI naskah tidak menghasilkan adegan yang cukup.")
    return data


async def generate_clip(prompt: str, output_path: Path):
    if not API_KEY:
        raise RuntimeError("POLLINATIONS_API_KEY belum dikonfigurasi.")
    url = f"{POLLINATIONS_BASE}/video/{quote(prompt, safe='')}"
    async with httpx.AsyncClient(timeout=httpx.Timeout(360, connect=30)) as client:
        response = await client.get(url, params={"model": VIDEO_MODEL, "duration": 4},
                                    headers={"Authorization": f"Bearer {API_KEY}"})
        response.raise_for_status()
        content_type = response.headers.get("content-type", "").lower()
        if "video" in content_type or response.content[:4] == b"\x00\x00\x00\x18":
            output_path.write_bytes(response.content)
        else:
            try:
                data = response.json()
                media_url = data.get("url") or data.get("data", [{}])[0].get("url")
            except Exception:
                media_url = None
            if not media_url:
                raise RuntimeError("Penyedia AI tidak mengembalikan video MP4.")
            media = await client.get(media_url)
            media.raise_for_status()
            output_path.write_bytes(media.content)
    if not output_path.exists() or output_path.stat().st_size < 4096:
        raise RuntimeError("Klip video hasil AI kosong atau tidak lengkap.")


async def create_voice(text: str, path: Path):
    await edge_tts.Communicate(text=text, voice=VOICE, rate="+0%").save(str(path))


def run_ffmpeg(args):
    result = subprocess.run(["ffmpeg", "-hide_banner", "-loglevel", "error", "-y", *args],
                            capture_output=True, text=True, timeout=240)
    if result.returncode != 0:
        raise RuntimeError((result.stderr or "FFmpeg gagal memproses video.")[-1800:])


def subtitle_time(seconds: int):
    return f"{seconds // 3600:02}:{(seconds % 3600) // 60:02}:{seconds % 60:02},000"


async def execute_job(job_id: str, request: VideoRequest):
    folder = JOB_DIR / job_id
    folder.mkdir(parents=True, exist_ok=True)
    try:
        jobs[job_id].update(status="processing", progress=5, message="AI sedang menyusun naskah dan adegan.")
        scene_count = max(3, min(5, request.duration // 4))
        script = await create_script(request.prompt, scene_count, request.style)
        scenes = script["scenes"][:scene_count]
        if len(scenes) < 2:
            raise RuntimeError("Storyboard AI tidak lengkap.")
        jobs[job_id].update(progress=12, message="Storyboard selesai. Membuat klip video AI.")
        clip_paths = []
        for index, scene in enumerate(scenes, start=1):
            visual = str(scene.get("visual_prompt", "")).strip()
            if not visual:
                raise RuntimeError(f"Prompt visual adegan {index} kosong.")
            clip_path = folder / f"scene_{index:02}.mp4"
            await generate_clip(f"{visual}. {request.style}. Vertical social video, natural continuous motion, no text, no watermark.", clip_path)
            clip_paths.append(clip_path)
            jobs[job_id].update(progress=12 + int(index / len(scenes) * 62),
                                message=f"Klip adegan {index}/{len(scenes)} selesai.")
        concat_file = folder / "clips.txt"
        concat_file.write_text("".join(f"file '{p.as_posix()}'\n" for p in clip_paths), encoding="utf-8")
        silent_video = folder / "joined.mp4"
        run_ffmpeg(["-f", "concat", "-safe", "0", "-i", str(concat_file),
                    "-vf", "scale=720:1280:force_original_aspect_ratio=increase,crop=720:1280,fps=24,format=yuv420p",
                    "-an", "-c:v", "libx264", "-preset", "veryfast", "-crf", "24", str(silent_video)])
        jobs[job_id].update(progress=80, message="Membuat narasi bahasa Indonesia dan subtitle.")
        narration = str(script.get("narration") or " ".join(str(s.get("narration", "")) for s in scenes)).strip()
        audio_path = folder / "voice.mp3"
        await create_voice(narration, audio_path)
        srt_path = folder / "captions.srt"
        lines = []
        for index, scene in enumerate(scenes):
            caption = str(scene.get("caption") or scene.get("narration") or "").replace("-->", "->")
            lines.extend([str(index + 1), f"{subtitle_time(index * 4)} --> {subtitle_time((index + 1) * 4)}", caption, ""])
        srt_path.write_text("\n".join(lines), encoding="utf-8")
        final_path = folder / "AI_VIDEO_EXECUTOR.mp4"
        vf = f"subtitles={srt_path.as_posix()}:force_style='FontName=DejaVu Sans,FontSize=22,PrimaryColour=&H00FFFFFF,OutlineColour=&H80000000,BorderStyle=1,Outline=2,Shadow=1,Alignment=2,MarginV=70'"
        run_ffmpeg(["-i", str(silent_video), "-i", str(audio_path), "-vf", vf,
                    "-map", "0:v:0", "-map", "1:a:0", "-c:v", "libx264", "-preset", "veryfast",
                    "-crf", "23", "-c:a", "aac", "-b:a", "128k", "-shortest",
                    "-movflags", "+faststart", str(final_path)])
        jobs[job_id].update(status="completed", progress=100, message="Video MP4 selesai dibuat.",
                            output_path=str(final_path), title=script.get("title", "Video AI"), narration=narration)
    except Exception as error:
        jobs[job_id].update(status="failed", progress=jobs.get(job_id, {}).get("progress", 0),
                            message=str(error)[:1200])


@app.get("/")
async def root():
    return {"app": APP_NAME, "status": "online",
            "features": ["text-to-video", "AI storyboard", "Indonesian voice", "subtitles", "MP4 export"],
            "configured": bool(API_KEY), "video_model": VIDEO_MODEL}


@app.get("/health")
async def health():
    return {"status": "ok", "configured": bool(API_KEY)}


@app.post("/api/jobs", status_code=202)
async def create_job(request: VideoRequest):
    if not API_KEY:
        raise HTTPException(status_code=503, detail="Backend belum dikonfigurasi dengan POLLINATIONS_API_KEY.")
    job_id = uuid.uuid4().hex
    jobs[job_id] = {"job_id": job_id, "status": "queued", "progress": 0, "message": "Permintaan diterima."}
    asyncio.create_task(execute_job(job_id, request))
    return {"job_id": job_id, "status": "queued"}


@app.get("/api/jobs/{job_id}")
async def get_job(job_id: str):
    job = jobs.get(job_id)
    if not job:
        raise HTTPException(status_code=404, detail="Pekerjaan tidak ditemukan atau server telah dimulai ulang.")
    return {key: value for key, value in job.items() if key != "output_path"}


@app.get("/api/jobs/{job_id}/download")
async def download_job(job_id: str):
    job = jobs.get(job_id)
    if not job or job.get("status") != "completed":
        raise HTTPException(status_code=409, detail="Video belum selesai dibuat.")
    path = Path(job["output_path"])
    if not path.is_file():
        raise HTTPException(status_code=404, detail="File video tidak ditemukan.")
    return FileResponse(path, media_type="video/mp4", filename="AI_VIDEO_EXECUTOR.mp4")
