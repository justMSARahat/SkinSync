# SkinSync MedGemma 1.5 Migration

This replaces Gemini with **Ollama's `medgemma1.5:4b`** behind a **token-protected HTTPS gateway**, keeping the existing Flutter `skin-assessment` action contract and Supabase assessment tables.

## Requirements
- Mac with enough RAM for a 4B quantized vision model, Ollama and Python 3.10+.
- Working Supabase Edge Function project.
- **No free, always-on public server** is provided by this package. Your Mac must stay awake and reachable when users request inference.
- The model is **not validated for medical diagnosis or treatment**; intended for research and non-diagnostic educational assistance subject to HAI-DEF terms.

## Installation (macOS zsh)
1. Install Ollama from https://ollama.com/download/mac, open the app, then run:
   `ollama pull medgemma1.5:4b`
   The download is roughly 3.3 GB; verify with `ollama list`.
2. In `SyncSkin/medgemma-server`:
   `python3 -m venv .venv`
   `source .venv/bin/activate`
   `pip install -r requirements.txt`
   For Python too old, install Python 3.11+ first.
3. Generate an auth token **once**, in any Mac terminal:
   `umask 077; python3 -c 'import secrets; print(secrets.token_urlsafe(48))' > "$HOME/.skinsync_medgemma_token"`
4. In terminal A from `medgemma-server`, start private gateway:
   `MEDGEMMA_GATEWAY_TOKEN="$(cat "$HOME/.skinsync_medgemma_token")" python3 -m uvicorn server:app --host 127.0.0.1 --port 8787`
   Keep this terminal open. `curl http://127.0.0.1:8787/health` should show `gateway_online`.
5. Install cloudflared (`brew install cloudflared`, if Homebrew is installed), and in terminal B:
   `cloudflared tunnel --url http://127.0.0.1:8787`
   Copy the HTTPS URL ending in `.trycloudflare.com`. **Temporary test URL only**; it will change after tunnel restarts.
6. In terminal C from `SyncSkin`, set the **exact** HTTPS endpoint and shared token:
   `npx supabase secrets set "MEDGEMMA_ENDPOINT=https://YOUR-URL.trycloudflare.com/infer" "MEDGEMMA_GATEWAY_TOKEN=$(cat "$HOME/.skinsync_medgemma_token")" "MEDGEMMA_MODEL=medgemma1.5:4b" --remote=kchoudhzzufsvmxggvmd`
   Replace placeholder URL with the URL emitted by Cloudflare, not the local host address.
7. Copy `supabase/functions/skin-assessment/index.ts` into your `SyncSkin` project replacing that file. Redeploy:
   `npx supabase functions deploy skin-assessment --remote=kchoudhzzufsvmxggvmd`
8. Confirm Analyze -> Questions -> Finalize -> Routine Suggestions works before removing old secrets:
   `npx supabase secrets unset GEMINI_API_KEY GEMINI_MODEL --remote=kchoudhzzufsvmxggvmd`
9. No Flutter Dart changes needed: the function name, request `action` values and response format stay the same.

## Test the gateway from Mac before deploying
```
curl -sS -X POST http://127.0.0.1:8787/infer \
  -H "Authorization: Bearer $(cat "$HOME/.skinsync_medgemma_token")" \
  -H 'Content-Type: application/json' \
  -d '{"prompt":"Return exactly this JSON object: {\"ready\":true}"}'
```
Expected response resembles `{ "result": { "ready": true } }` (model output may vary).

## Operational and security notes
- Never place `MEDGEMMA_GATEWAY_TOKEN`, Supabase service-role, or previous Gemini keys in Flutter source or Git.
- Do not tunnel/expose Ollama port 11434 directly. Only tunnel the protected adapter.
- Cloudflare Quick Tunnel is for development; traffic passes through Cloudflare. Evaluate user consent and privacy commitments before sending any real photo through this setup.
- If your laptop sleeps or tunnel URL changes, analysis will fail until the service is restored/secret updated. A production deployment needs private, persistent, well-secured GPU hosting and access controls.
- The Edge Function still validates Supabase auth, limits assessments and saves reports. Routine auto-refresh depends on your separate approved Supabase trigger; this migration does not modify routine data.
- Existing numeric Skin Score is not generated; no arbitrary health score is fabricated.
- Allow enough inference time: a single request can run close to the Supabase Free platform's 150s limit; slower hardware may fail.
- To comply with HAI-DEF terms, review https://developers.google.com/health-ai-developer-foundations/terms and validate against representative dermatology images before considering clinical use.
