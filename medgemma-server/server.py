"""SkinSync MedGemma gateway: an authenticated adapter for local Ollama.

This service holds no Supabase credentials and stores no facial images.
Do not expose the unauthenticated Ollama port to the internet.
"""
import base64
import hmac
import io
import json
import os
import threading

import requests
from fastapi import FastAPI, Header, HTTPException, Request
from fastapi.responses import JSONResponse
from pydantic import BaseModel, Field
from typing import Literal, Optional
from PIL import Image, ImageOps, UnidentifiedImageError

MODEL = os.getenv("OLLAMA_MODEL", "medgemma1.5:4b")
OLLAMA_URL = os.getenv("OLLAMA_URL", "http://127.0.0.1:11434/api/generate")
GATEWAY_TOKEN = os.getenv("MEDGEMMA_GATEWAY_TOKEN", "")
MAX_REQUEST_BYTES = 15_000_000
MAX_IMAGE_BYTES = 10 * 1024 * 1024
Image.MAX_IMAGE_PIXELS = 35_000_000
semaphore = threading.BoundedSemaphore(1)

if not GATEWAY_TOKEN or len(GATEWAY_TOKEN) < 32:
    raise RuntimeError("Set a long MEDGEMMA_GATEWAY_TOKEN before starting server")
if not OLLAMA_URL.startswith("http://127.0.0.1:"):
    raise RuntimeError("Keep OLLAMA_URL on 127.0.0.1; do not proxy arbitrary URLs")

app = FastAPI(title="SkinSync private MedGemma adapter", docs_url=None, redoc_url=None, openapi_url=None)

class InferRequest(BaseModel):
    prompt: str = Field(min_length=20, max_length=25000)
    imageBase64: Optional[str] = None
    mimeType: Optional[str] = None
    # Optional for manual gateway tests; set explicitly in the Supabase function.
    task: Optional[Literal["analyze", "finalize"]] = None

@app.middleware("http")
async def limit_request_size(request: Request, call_next):
    if request.url.path == "/infer" and request.method == "POST":
        content_length = request.headers.get("content-length")
        if content_length is not None:
            try:
                if int(content_length) > MAX_REQUEST_BYTES:
                    return JSONResponse(status_code=413, content={"error": "Payload too large"})
            except ValueError:
                return JSONResponse(status_code=400, content={"error": "Invalid content length"})
    return await call_next(request)

@app.get("/health")
def health():
    return {"status": "gateway_online", "model": MODEL}

def convert_image(image_b64: str, mime_type: Optional[str]) -> str:
    if mime_type not in ("image/jpeg", "image/png", "image/webp"):
        raise HTTPException(400, "Unsupported image format")
    if len(image_b64) > 14_000_000:
        raise HTTPException(413, "Image too large")
    try:
        raw = base64.b64decode(image_b64, validate=True)
        if not raw or len(raw) > MAX_IMAGE_BYTES:
            raise HTTPException(413, "Invalid image size")
        with Image.open(io.BytesIO(raw)) as original:
            # Remove EXIF/metadata before passing data to Ollama.
            im = ImageOps.exif_transpose(original).convert("RGB")
            im.thumbnail((1024, 1024))
            buffer = io.BytesIO()
            im.save(buffer, format="JPEG", quality=85)
        return base64.b64encode(buffer.getvalue()).decode("ascii")
    except HTTPException:
        raise
    except (ValueError, UnidentifiedImageError, OSError, Image.DecompressionBombError):
        raise HTTPException(400, "Invalid image data")

# Ollama's `format: "json"` guarantees JSON syntax, but not the response shape.
# These schemas match what SkinSync's Supabase validator actually expects.
STEP_SCHEMA = {
    "type": "object",
    "properties": {"name": {"type": "string"}},
    "required": ["name"],
    "additionalProperties": False,
}

ANALYZE_SCHEMA = {
    "type": "object",
    "properties": {
        "observations": {
            "type": "array", "minItems": 0, "maxItems": 5,
            "items": {
                "type": "object",
                "properties": {
                    "title": {"type": "string"},
                    "description": {"type": "string"},
                },
                "required": ["title", "description"],
                "additionalProperties": False,
            },
        },
        "questions": {
            "type": "array", "minItems": 4, "maxItems": 7,
            "items": {
                "type": "object",
                "properties": {
                    "id": {"type": "string"},
                    "question": {"type": "string"},
                    "type": {"type": "string", "enum": ["single_choice", "multiple_choice"]},
                    "options": {
                        "type": "array", "minItems": 2, "maxItems": 5,
                        "items": {
                            "type": "object",
                            "properties": {
                                "value": {"type": "string"},
                                "label": {"type": "string"},
                            },
                            "required": ["value", "label"],
                            "additionalProperties": False,
                        },
                    },
                },
                "required": ["id", "question", "type", "options"],
                "additionalProperties": False,
            },
        },
    },
    "required": ["observations", "questions"],
    "additionalProperties": False,
}

FINALIZE_SCHEMA = {
    "type": "object",
    "properties": {
        "report": {
            "type": "object",
            "properties": {
                "summary": {"type": "string"},
                "observations_summary": {"type": "string"},
                "user_needs": {"type": "string"},
                "cautions": {"type": "string"},
            },
            "required": ["summary", "observations_summary", "user_needs", "cautions"],
            "additionalProperties": False,
        },
        "morning_steps": {"type": "array", "minItems": 2, "maxItems": 6, "items": STEP_SCHEMA},
        "evening_steps": {"type": "array", "minItems": 2, "maxItems": 6, "items": STEP_SCHEMA},
        "doctor_guidance": {"type": "string"},
    },
    "required": ["report", "morning_steps", "evening_steps", "doctor_guidance"],
    "additionalProperties": False,
}


def validate_ai_shape(task: Optional[str], result: dict) -> None:
    """Fail safely if the model ignores the schema; never accept invented placeholders."""
    if task == "finalize":
        report = result.get("report")
        if not isinstance(report, dict) or any(
            not isinstance(report.get(k), str) or not report[k].strip()
            for k in ("summary", "observations_summary", "user_needs", "cautions")
        ):
            raise HTTPException(502, "MedGemma report format error")
        for key in ("morning_steps", "evening_steps"):
            steps = result.get(key)
            if not isinstance(steps, list) or not 2 <= len(steps) <= 6 or any(
                not isinstance(step, dict)
                or not isinstance(step.get("name"), str)
                or not step["name"].strip()
                for step in steps
            ):
                raise HTTPException(502, "MedGemma routine format error")
        if not isinstance(result.get("doctor_guidance"), str) or not result["doctor_guidance"].strip():
            raise HTTPException(502, "MedGemma guidance format error")
    elif task == "analyze":
        questions = result.get("questions")
        observations = result.get("observations")
        if not isinstance(questions, list) or not 4 <= len(questions) <= 7:
            raise HTTPException(502, "MedGemma question format error")
        if not isinstance(observations, list) or len(observations) > 5:
            raise HTTPException(502, "MedGemma observation format error")


@app.post("/infer")
def infer(data: InferRequest, authorization: Optional[str] = Header(default=None)):
    expected = f"Bearer {GATEWAY_TOKEN}"
    if not authorization or not hmac.compare_digest(authorization, expected):
        raise HTTPException(401, "Unauthorized")
    if not semaphore.acquire(blocking=False):
        raise HTTPException(429, "Inference server busy")
    try:
        payload = {
            "model": MODEL,
            "prompt": data.prompt + "\nRespond with one JSON object only, without markdown or explanatory text.",
            "stream": False,
            "format": (ANALYZE_SCHEMA if data.task == "analyze"
                       else FINALIZE_SCHEMA if data.task == "finalize"
                       else "json"),
            "options": {"temperature": 0, "num_predict": 2400},
        }
        if data.imageBase64 is not None:
            payload["images"] = [convert_image(data.imageBase64, data.mimeType)]
        try:
            r = requests.post(OLLAMA_URL, json=payload, timeout=(5, 108))
            r.raise_for_status()
            response_text = r.json().get("response", "")
        except requests.Timeout:
            raise HTTPException(504, "Local MedGemma timed out")
        except (requests.RequestException, ValueError):
            raise HTTPException(503, "Local MedGemma unavailable")
        try:
            result = json.loads(response_text)
            if not isinstance(result, dict):
                raise ValueError("Not an object")
        except (json.JSONDecodeError, ValueError, TypeError):
            raise HTTPException(502, "Invalid MedGemma JSON output")
        validate_ai_shape(data.task, result)
        return {"result": result}
    finally:
        semaphore.release()
