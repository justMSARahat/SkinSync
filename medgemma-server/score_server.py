import copy
import hmac
import json

import requests
from fastapi import FastAPI, Header, HTTPException
from typing import Optional

import server as base


app = FastAPI(
    title="SkinSync MedGemma gateway",
    docs_url=None,
    redoc_url=None,
    openapi_url=None,
)

app.middleware("http")(base.limit_request_size)

COMFORT_RANGES = {
    "none": (90, 100),
    "occasional_mild": (70, 89),
    "frequent": (40, 69),
    "persistent_substantial": (0, 39),
}


@app.get("/health")
def health():
    return {
        "status": "gateway_online",
        "model": base.MODEL,
        "gateway_version": "required-score-v1",
    }


def get_comfort_range(prompt):
    # The Edge Function appends the assessment JSON after a blank line.
    _, separator, assessment_json = prompt.rpartition("\n\n")
    if not separator:
        return None

    try:
        assessment = json.loads(assessment_json)
    except ValueError:
        return None

    if not isinstance(assessment, dict):
        return None

    answers = assessment.get("answers")
    if not isinstance(answers, dict):
        return None

    answer = answers.get("skinsync_skin_comfort_v1")
    if answer is None:
        return None

    if not isinstance(answer, str) or answer not in COMFORT_RANGES:
        raise HTTPException(422, "Unrecognized skin comfort answer")

    return COMFORT_RANGES[answer]


@app.post("/infer")
def infer(
    data: base.InferRequest,
    authorization: Optional[str] = Header(default=None),
):
    expected = f"Bearer {base.GATEWAY_TOKEN}"
    if not authorization or not hmac.compare_digest(authorization, expected):
        raise HTTPException(401, "Unauthorized")

    if data.task != "finalize":
        return base.infer(data, authorization)

    band = get_comfort_range(data.prompt)
    if band is None:
        return base.infer(data, authorization)

    low, high = band

    # Apply the constraint only to this request.
    schema = copy.deepcopy(base.FINALIZE_SCHEMA)
    schema["properties"]["ai_skin_score"] = {
        "type": "integer",
        "enum": list(range(low, high + 1)),
    }

    if "ai_skin_score" not in schema["required"]:
        schema["required"].append("ai_skin_score")

    prompt = (
        data.prompt
        + f"\nThe saved comfort answer gives a score range of {low} to {high}."
        + " Select an integer in that range using the questionnaire context."
        + " Put ai_skin_score at the top level of the JSON object."
        + " Return the complete report, routines, and guidance."
    )

    if not base.semaphore.acquire(blocking=False):
        raise HTTPException(429, "Inference server busy")

    try:
        try:
            response = requests.post(
                base.OLLAMA_URL,
                json={
                    "model": base.MODEL,
                    "prompt": prompt,
                    "format": schema,
                    "stream": False,
                    "options": {
                        "temperature": 0,
                        "num_predict": 2400,
                    },
                },
                timeout=(5, 108),
            )
            response.raise_for_status()
        except requests.Timeout:
            raise HTTPException(504, "Local MedGemma timed out")
        except requests.RequestException:
            raise HTTPException(503, "Local MedGemma unavailable")

        try:
            envelope = response.json()
            result = json.loads(envelope["response"])
        except (KeyError, TypeError, ValueError):
            raise HTTPException(502, "Invalid MedGemma JSON output")

        if not isinstance(result, dict):
            raise HTTPException(502, "Expected a report object")

        score = result.get("ai_skin_score")
        if type(score) is not int or not low <= score <= high:
            raise HTTPException(502, "Model returned an invalid comfort score")

        base.validate_ai_shape("finalize", result)
        return {"result": result}

    finally:
        base.semaphore.release()