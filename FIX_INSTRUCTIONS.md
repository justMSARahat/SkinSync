# SkinSync MedGemma AI report format fix

This patch updates **two existing files only**:
- `medgemma-server/server.py`
- `supabase/functions/skin-assessment/index.ts`

It fixes `Expected JSON array` at `finalize_validate_response` by making the Python gateway send task-specific JSON schemas to Ollama. It also instructs yes/no questions to use single choice for newly generated assessments. Already-saved questions keep their original data format; contradictory Yes and No answers are rejected.

## Installation

1. Back up the two existing project files.
2. Extract this ZIP **in your existing SyncSkin project folder**, replacing those two files.
3. Stop the running Uvicorn server using Ctrl+C. From `SyncSkin/medgemma-server`, start it again:
   ```sh
   source .venv/bin/activate
   MEDGEMMA_GATEWAY_TOKEN="$(cat "$HOME/.skinsync_medgemma_token")" \
   python3 -m uvicorn server:app --host 127.0.0.1 --port 8787
   ```
4. If the existing Cloudflare Quick Tunnel is still running, keep it open. If it restarted and got a new hostname, update the `MEDGEMMA_ENDPOINT` Supabase secret before deployment.
5. From the SyncSkin project root, redeploy:
   ```sh
   npx supabase functions deploy skin-assessment --remote=kchoudhzzufsvmxggvmd
   ```
6. Retry the existing questionnaire, but do not select both `Yes` and `No`. New questionnaires will treat binary Yes/No questions as single choice.

## What was tested
- Python syntax check (`py_compile`).
- Gateway tests using a simulated Ollama HTTP response: correct finalize response returns HTTP 200; malformed format is rejected with HTTP 502; missing token is rejected with HTTP 401.
- Not tested against live MedGemma inference, Cloudflare, or your Supabase environment.

## Cautions
- The server still needs Ollama and your Mac running.
- Cloudflare Quick Tunnel is only for development with **non-sensitive, synthetic test images**, not real medical photos or public users.
- The model is not validated for diagnosis; do not present generated skincare recommendations as medical prescriptions.
