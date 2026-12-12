
import { createClient } from 'npm:@supabase/supabase-js@2';

// ============================================================
// SKINSYNC — AI SKIN ASSESSMENT EDGE FUNCTION
// ============================================================

const MODEL =
  Deno.env.get('GEMINI_MODEL') || 'gemini-3.1-flash-lite';

const BUCKET = 'skinsync-assessment-photos';
const MAX_BYTES = 10 * 1024 * 1024;

// Gemini reliability settings
const GEMINI_MAX_ATTEMPTS = 3;
const GEMINI_TIMEOUT_MS = 20000;

const GEMINI_RETRY_STATUSES = new Set([
  429,
  500,
  502,
  503,
  504,
]);

const headers = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers':
    'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
  'Content-Type': 'application/json',
};

const reply = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), {
    status,
    headers,
  });

// ============================================================
// SUPABASE KEYS
// ============================================================

function serverKey(): string {
  const legacy = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');

  if (legacy) return legacy;

  const json = Deno.env.get('SUPABASE_SECRET_KEYS');

  if (json) {
    const key = JSON.parse(json).default;

    if (typeof key === 'string' && key) {
      return key;
    }
  }

  throw new Error('Supabase server secret not configured');
}

function publicKey(): string {
  const legacy = Deno.env.get('SUPABASE_ANON_KEY');

  if (legacy) return legacy;

  const json = Deno.env.get('SUPABASE_PUBLISHABLE_KEYS');

  if (json) {
    const key = JSON.parse(json).default;

    if (typeof key === 'string' && key) {
      return key;
    }
  }

  throw new Error('Supabase publishable key not configured');
}

// ============================================================
// VALIDATION HELPERS
// ============================================================

function object(value: unknown): Record<string, unknown> {
  if (
    !value ||
    Array.isArray(value) ||
    typeof value !== 'object'
  ) {
    throw new Error('Expected JSON object');
  }

  return value as Record<string, unknown>;
}

function string(value: unknown, max = 1000): string {
  if (
    typeof value !== 'string' ||
    !value.trim() ||
    value.length > max
  ) {
    throw new Error('Invalid text');
  }

  return value.trim();
}

function array(value: unknown): unknown[] {
  if (!Array.isArray(value)) {
    throw new Error('Expected JSON array');
  }

  return value;
}

function normalizeQuestions(raw: unknown) {
  const questions = array(raw);

  if (questions.length < 3 || questions.length > 10) {
    throw new Error('Invalid number of questions');
  }

  const seen = new Set<string>();

  return questions.map((rawQuestion) => {
    const q = object(rawQuestion);

    const id = string(q.id, 50);

    if (seen.has(id)) {
      throw new Error('Duplicate question IDs');
    }

    seen.add(id);

    const type =
      q.type === 'multiple_choice'
        ? 'multiple_choice'
        : 'single_choice';

    const options = array(q.options).map((option) => {
      const o = object(option);

      return {
        value: string(o.value, 100),
        label: string(o.label, 150),
      };
    });

    if (
      options.length < 2 ||
      options.length > 8 ||
      new Set(options.map((o) => o.value)).size !== options.length
    ) {
      throw new Error('Invalid question options');
    }

    return {
      id,
      question: string(q.question, 240),
      type,
      options,
    };
  });
}

function validateAnswers(
  questions: ReturnType<typeof normalizeQuestions>,
  input: unknown,
) {
  const incoming = object(input);

  if (Object.keys(incoming).length !== questions.length) {
    throw new Error('Answer count does not match questions');
  }

  const output: Record<string, string | string[]> = {};

  for (const q of questions) {
    const submitted = incoming[q.id];

    const values =
      q.type === 'multiple_choice'
        ? array(submitted).map((v) => string(v, 100))
        : [string(submitted, 100)];

    const permitted = new Set(
      q.options.map((o) => o.value),
    );

    if (
      !values.length ||
      values.length > q.options.length ||
      new Set(values).size !== values.length ||
      values.some((v) => !permitted.has(v))
    ) {
      throw new Error(`Invalid response for ${q.id}`);
    }

    output[q.id] =
      q.type === 'multiple_choice'
        ? values
        : values[0];
  }

  return output;
}

function normalizeSteps(value: unknown) {
  return array(value)
    .slice(0, 8)
    .map((item) => ({
      name: string(object(item).name, 80),
    }));
}

// ============================================================
// GEMINI RETRY HELPERS
// ============================================================

function sleep(ms: number): Promise<void> {
  return new Promise((resolve) => setTimeout(resolve, ms));
}

function retryDelay(attempt: number): number {
  // Attempt 1 -> 1 second
  // Attempt 2 -> 2 seconds
  return 1000 * Math.pow(2, attempt - 1);
}

function geminiError(
  message: string,
  code: string,
  providerStatus?: number,
) {
  return Object.assign(new Error(message), {
    code,
    providerStatus,
  });
}

function geminiErrorCategory(status: number): string {
  if (status === 400) {
    return 'INVALID_REQUEST';
  }

  if (status === 401 || status === 403) {
    return 'GEMINI_ACCESS_DENIED';
  }

  if (status === 404) {
    return 'MODEL_NOT_FOUND';
  }

  if (status === 429) {
    return 'GEMINI_QUOTA';
  }

  if (status >= 500) {
    return 'GEMINI_PROVIDER_ERROR';
  }

  return 'GEMINI_HTTP_ERROR';
}

// ============================================================
// GEMINI API — AUTOMATIC RETRIES AND TIMEOUTS
// ============================================================

async function gemini(
  parts: unknown[],
  instruction: string,
): Promise<Record<string, unknown>> {
  const key = Deno.env.get('GEMINI_API_KEY');

  if (!key) {
    throw geminiError(
      'GEMINI_API_KEY not configured',
      'GEMINI_ACCESS_DENIED',
    );
  }

  const url =
    `https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(MODEL)}:generateContent`;

  const requestBody = JSON.stringify({
    systemInstruction: {
      parts: [
        {
          text: instruction,
        },
      ],
    },

    contents: [
      {
        role: 'user',
        parts,
      },
    ],

    generationConfig: {
      responseMimeType: 'application/json',
    },
  });

  for (
    let attempt = 1;
    attempt <= GEMINI_MAX_ATTEMPTS;
    attempt++
  ) {
    const controller = new AbortController();

    const timeout = setTimeout(() => {
      controller.abort();
    }, GEMINI_TIMEOUT_MS);

    let response: Response;

    try {
      console.info('Gemini request started', {
        model: MODEL,
        attempt,
        maxAttempts: GEMINI_MAX_ATTEMPTS,
      });

      response = await fetch(url, {
        method: 'POST',

        headers: {
          'Content-Type': 'application/json',
          'x-goog-api-key': key,
        },

        body: requestBody,
        signal: controller.signal,
      });
    } catch (_error) {
      const timedOut = controller.signal.aborted;

      console.warn('Gemini request transport failure', {
        model: MODEL,
        attempt,
        timedOut,
      });

      if (attempt < GEMINI_MAX_ATTEMPTS) {
        await sleep(retryDelay(attempt));
        continue;
      }

      throw geminiError(
        timedOut
          ? 'Gemini request timed out after retries'
          : 'Gemini network request failed after retries',
        timedOut
          ? 'GEMINI_TIMEOUT'
          : 'GEMINI_NETWORK_ERROR',
      );
    } finally {
      clearTimeout(timeout);
    }

    // --------------------------------------------------------
    // HANDLE GEMINI HTTP ERRORS
    // --------------------------------------------------------

    if (!response.ok) {
      const status = response.status;
      const category = geminiErrorCategory(status);

      console.warn('Gemini request rejected', {
        model: MODEL,
        attempt,
        status,
        category,
      });

      if (
        GEMINI_RETRY_STATUSES.has(status) &&
        attempt < GEMINI_MAX_ATTEMPTS
      ) {
        const delay = retryDelay(attempt);

        console.info('Retrying Gemini request', {
          nextAttempt: attempt + 1,
          delayMs: delay,
          previousStatus: status,
        });

        // Never log the provider response body: it may
        // contain sensitive request-related details.
        try {
          await response.body?.cancel();
        } catch {
          // Ignore body cleanup errors.
        }

        await sleep(delay);

        continue;
      }

      throw geminiError(
        `Gemini request failed (${status}: ${category})`,
        category,
        status,
      );
    }

    // --------------------------------------------------------
    // PARSE SUCCESSFUL RESPONSE
    // --------------------------------------------------------

    let data: any;

    try {
      data = await response.json();
    } catch {
      console.error('Gemini returned invalid response JSON', {
        model: MODEL,
        attempt,
      });

      throw geminiError(
        'Gemini response could not be decoded',
        'INVALID_GEMINI_RESPONSE',
      );
    }

    const candidate = data?.candidates?.[0];

    const text = Array.isArray(candidate?.content?.parts)
      ? candidate.content.parts
          .map((p: { text?: string }) =>
            typeof p.text === 'string' ? p.text : ''
          )
          .join('')
      : '';

    if (!text.trim()) {
      const finishReason =
        typeof candidate?.finishReason === 'string'
          ? candidate.finishReason
          : 'NO_CANDIDATE_TEXT';

      const blockReason =
        typeof data?.promptFeedback?.blockReason === 'string'
          ? data.promptFeedback.blockReason
          : null;

      console.error('Gemini empty response', {
        model: MODEL,
        attempt,
        finishReason,
        blockReason,
      });

      throw geminiError(
        'Gemini did not return JSON text',
        'EMPTY_GEMINI_RESPONSE',
      );
    }

    let parsed: Record<string, unknown>;

    try {
      parsed = object(JSON.parse(text));
    } catch {
      console.error('Gemini response was not valid JSON', {
        model: MODEL,
        attempt,
      });

      throw geminiError(
        'Gemini response was not valid JSON',
        'INVALID_GEMINI_JSON',
      );
    }

    console.info('Gemini request successful', {
      model: MODEL,
      attempt,
    });

    return parsed;
  }

  throw geminiError(
    'Gemini maximum retry attempts exceeded',
    'GEMINI_PROVIDER_ERROR',
    503,
  );
}

// ============================================================
// ANALYSIS INSTRUCTION
// ============================================================

const ANALYSIS_INSTRUCTION = `
You are a cautious skincare education assistant.

Analyze only what a photo reasonably shows.

Never identify the person, infer sensitive demographic traits,
give medical diagnosis, severity grades, skin cancer screening,
or prescribe drugs.

Lighting and image quality limit inference.

Return ONLY valid JSON in this exact structure:

{
  "observations": [
    {
      "title": "...",
      "description": "..."
    }
  ],
  "questions": [
    {
      "id": "q1",
      "question": "...",
      "type": "single_choice",
      "options": [
        {
          "value": "...",
          "label": "..."
        }
      ]
    }
  ]
}

Provide 0-5 short observations with uncertainty.

Provide 4-7 useful questions about:
- Symptoms
- Skin sensitivity
- Current skincare routine
- Product reactions
- Skin concerns
- User preferences

Each question must have 2-5 options.

Question type must be:
single_choice or multiple_choice.

Ask the user to consult a clinician for severe or
persistent symptoms without diagnosing.
`;

// ============================================================
// FINAL REPORT INSTRUCTION
// ============================================================

const FINAL_INSTRUCTION = `
You provide general, non-diagnostic skincare education.

Use only the supplied saved observations
and questionnaire answers.

Do not claim:
- A medical diagnosis
- Diagnostic certainty
- A skin score
- Prescription medication recommendations

Return ONLY valid JSON:

{
  "report": {
    "summary": "...",
    "observations_summary": "...",
    "user_needs": "...",
    "cautions": "..."
  },
  "morning_steps": [
    {
      "name": "..."
    }
  ],
  "evening_steps": [
    {
      "name": "..."
    }
  ],
  "doctor_guidance": "..."
}

Report fields must be plain strings,
each under 900 characters.

Provide 2-6 gentle, broadly appropriate steps
in each skincare routine.

Do not invent skincare product IDs.

Do not make brand claims or unsupported active
ingredient prescriptions.

Recommend consulting a qualified professional
for concerning symptoms.
`;

// ============================================================
// MAIN SUPABASE EDGE FUNCTION
// ============================================================

Deno.serve(async (req) => {
  let stage = 'request';

  // ----------------------------------------------------------
  // CORS
  // ----------------------------------------------------------

  if (req.method === 'OPTIONS') {
    return new Response(null, {
      headers,
    });
  }

  if (req.method !== 'POST') {
    return reply(
      { error: 'Method not allowed' },
      405,
    );
  }

  try {
    // --------------------------------------------------------
    // AUTHENTICATION
    // --------------------------------------------------------

    stage = 'authentication';

    const bearer =
      req.headers.get('authorization') || '';

    if (!bearer.startsWith('Bearer ')) {
      return reply(
        { error: 'Sign-in required' },
        401,
      );
    }

    const supabaseUrl =
      Deno.env.get('SUPABASE_URL');

    if (!supabaseUrl) {
      throw new Error('Supabase URL not configured');
    }

    const authClient = createClient(
      supabaseUrl,
      publicKey(),
      {
        auth: {
          persistSession: false,
        },
      },
    );

    const {
      data: { user },
      error: authError,
    } = await authClient.auth.getUser(
      bearer.slice(7),
    );

    if (authError || !user) {
      return reply(
        { error: 'Invalid session' },
        401,
      );
    }

    // --------------------------------------------------------
    // ADMIN CLIENT
    // --------------------------------------------------------

    stage = 'server_client';

    const admin = createClient(
      supabaseUrl,
      serverKey(),
      {
        auth: {
          persistSession: false,
        },
      },
    );

    const body = object(await req.json());
    const action = string(body.action, 20);

    // ========================================================
    // ACTION: ANALYZE PHOTO
    // ========================================================

    if (action === 'analyze') {
      stage = 'analyze_validate';

      const imageBase64 = string(
        body.imageBase64,
        14_000_000,
      ).replace(
        /^data:image\/(jpeg|png|webp);base64,/,
        '',
      );

      const mimeType = string(
        body.mimeType,
        30,
      );

      if (
        ![
          'image/jpeg',
          'image/png',
          'image/webp',
        ].includes(mimeType)
      ) {
        return reply(
          { error: 'Unsupported image type' },
          400,
        );
      }

      if (
        Math.floor(imageBase64.length * 3 / 4) >
        MAX_BYTES
      ) {
        return reply(
          { error: 'Image too large' },
          413,
        );
      }

      if (
        !/^[A-Za-z0-9+/]+={0,2}$/.test(imageBase64) ||
        imageBase64.length < 100
      ) {
        return reply(
          { error: 'Invalid image data' },
          400,
        );
      }

      // ------------------------------------------------------
      // RATE LIMIT CHECK
      // ------------------------------------------------------

      const since = new Date(
        Date.now() - 24 * 3600 * 1000,
      ).toISOString();

      stage = 'analyze_rate_check';

      const {
        count,
        error: countError,
      } = await admin
        .from('ai_assessments')
        .select('id', {
          count: 'exact',
          head: true,
        })
        .eq('user_id', user.id)
        .gte('created_at', since);

      if (countError) {
        throw countError;
      }

      if ((count ?? 0) >= 10) {
        return reply(
          {
            error: 'Daily assessment limit reached',
          },
          429,
        );
      }

      // ------------------------------------------------------
      // GEMINI IMAGE ANALYSIS
      // ------------------------------------------------------

      stage = 'analyze_gemini';

      const result = await gemini(
        [
          {
            text:
              'Review this voluntarily submitted facial photo to produce preliminary non-medical observations and questions.',
          },
          {
            inline_data: {
              mime_type: mimeType,
              data: imageBase64,
            },
          },
        ],
        ANALYSIS_INSTRUCTION,
      );

      // ------------------------------------------------------
      // VALIDATE AI RESPONSE
      // ------------------------------------------------------

      stage = 'analyze_validate_response';

      const questions = normalizeQuestions(
        result.questions,
      );

      const observations = array(
        result.observations,
      )
        .slice(0, 5)
        .map((raw) => ({
          title: string(
            object(raw).title,
            120,
          ),
          description: string(
            object(raw).description,
            500,
          ),
        }));

      // ------------------------------------------------------
      // SAVE ASSESSMENT
      // ------------------------------------------------------

      stage = 'analyze_insert';

      const {
        data,
        error,
      } = await admin
        .from('ai_assessments')
        .insert({
          user_id: user.id,
          status: 'questions_ready',
          observations,
          questions,
          model_name: MODEL,
        })
        .select('id')
        .single();

      if (error) {
        throw error;
      }

      console.info('Skin assessment questions created', {
        assessmentId: data.id,
        model: MODEL,
      });

      return reply({
        assessmentId: data.id,
        status: 'questions_ready',
        questions,
      });
    }

    // ========================================================
    // ACTION: FINALIZE ASSESSMENT
    // ========================================================

    if (action === 'finalize') {
      stage = 'finalize_validate';

      const assessmentId = string(
        body.assessmentId,
        80,
      );

      const uuidPattern =
        /^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$/;

      if (!uuidPattern.test(assessmentId)) {
        return reply(
          { error: 'Invalid assessment ID' },
          400,
        );
      }

      // ------------------------------------------------------
      // READ SAVED ASSESSMENT
      // ------------------------------------------------------

      stage = 'finalize_read';

      const {
        data: saved,
        error: readError,
      } = await admin
        .from('ai_assessments')
        .select(
          'id,user_id,status,observations,questions,report',
        )
        .eq('id', assessmentId)
        .eq('user_id', user.id)
        .maybeSingle();

      if (readError) {
        throw readError;
      }

      if (!saved) {
        return reply(
          { error: 'Assessment not found' },
          404,
        );
      }

      if (saved.status === 'completed') {
        return reply({
          assessmentId,
          status: 'completed',
          alreadyCompleted: true,
        });
      }

      if (saved.status !== 'questions_ready') {
        return reply(
          { error: 'Assessment not ready' },
          409,
        );
      }

      // ------------------------------------------------------
      // VALIDATE ANSWERS
      // ------------------------------------------------------

      stage = 'finalize_answers';

      const questions = normalizeQuestions(
        saved.questions,
      );

      const answers = validateAnswers(
        questions,
        body.answers,
      );

      const modelInput = {
        observations: saved.observations,
        questions,
        answers,
      };

      // ------------------------------------------------------
      // GENERATE FINAL AI REPORT
      // ------------------------------------------------------

      stage = 'finalize_gemini';

      const final = await gemini(
        [
          {
            text: JSON.stringify(modelInput),
          },
        ],
        FINAL_INSTRUCTION,
      );

      // ------------------------------------------------------
      // VALIDATE FINAL REPORT
      // ------------------------------------------------------

      stage = 'finalize_validate_response';

      const rawReport = object(
        final.report,
      );

      const report = {
        summary: string(
          rawReport.summary,
          900,
        ),

        observations_summary: string(
          rawReport.observations_summary,
          900,
        ),

        user_needs: string(
          rawReport.user_needs,
          900,
        ),

        cautions: string(
          rawReport.cautions,
          900,
        ),
      };

      const morning_steps = normalizeSteps(
        final.morning_steps,
      );

      const evening_steps = normalizeSteps(
        final.evening_steps,
      );

      const doctor_guidance = string(
        final.doctor_guidance,
        900,
      );

      // ------------------------------------------------------
      // SAVE ROUTINE SUGGESTIONS
      // ------------------------------------------------------

      stage = 'finalize_save_plan';

      const {
        error: planError,
      } = await admin
        .from('assessment_plan_suggestions')
        .upsert(
          {
            assessment_id: assessmentId,
            user_id: user.id,
            morning_steps,
            evening_steps,
            suggested_product_ids: [],
            doctor_guidance,
          },
          {
            onConflict: 'assessment_id',
          },
        );

      if (planError) {
        throw planError;
      }

      // ------------------------------------------------------
      // SAVE COMPLETED ASSESSMENT
      // ------------------------------------------------------

      stage = 'finalize_save_report';

      const {
        error: updateError,
      } = await admin
        .from('ai_assessments')
        .update({
          answers,
          report,
          status: 'completed',
          completed_at:
            new Date().toISOString(),
        })
        .eq('id', assessmentId)
        .eq('user_id', user.id)
        .eq('status', 'questions_ready');

      if (updateError) {
        throw updateError;
      }

      console.info('Skin assessment finalized', {
        assessmentId,
        model: MODEL,
      });

      return reply({
        assessmentId,
        status: 'completed',
        report,
      });
    }

    // ========================================================
    // UNKNOWN ACTION
    // ========================================================

    return reply(
      { error: 'Unsupported action' },
      400,
    );
  } catch (error) {
    // ========================================================
    // CENTRAL ERROR HANDLING
    // ========================================================

    const detail: Record<string, unknown> =
      error && typeof error === 'object'
        ? error as Record<string, unknown>
        : {};

    const msg =
      typeof detail.message === 'string'
        ? detail.message
        : error instanceof Error
          ? error.message
          : String(error);

    const code =
      typeof detail.code === 'string'
        ? detail.code
        : 'UNEXPECTED';

    const providerStatus =
      typeof detail.providerStatus === 'number'
        ? detail.providerStatus
        : null;

    console.error('Skin assessment failed', {
      stage,
      code,
      providerStatus,
      message: msg,
    });

    // --------------------------------------------------------
    // INPUT VALIDATION ERRORS
    // --------------------------------------------------------

    if (
      /Invalid|Expected|Unsupported|Duplicate|Answer count|too large|not ready/i
        .test(msg) &&
      !stage.endsWith('_gemini')
    ) {
      return reply(
        {
          error: msg,
          stage,
        },
        400,
      );
    }

    // --------------------------------------------------------
    // GEMINI ERRORS
    // --------------------------------------------------------

    if (stage.endsWith('_gemini')) {
      if (code === 'GEMINI_QUOTA') {
        return reply(
          {
            error:
              'Gemini rate limit or quota reached. Please try again later.',
            stage,
            code,
          },
          429,
        );
      }

      if (code === 'GEMINI_ACCESS_DENIED') {
        return reply(
          {
            error:
              'Gemini API access denied. Check the API key and project access.',
            stage,
            code,
          },
          502,
        );
      }

      if (code === 'MODEL_NOT_FOUND') {
        return reply(
          {
            error:
              'The configured Gemini model is unavailable.',
            stage,
            code,
          },
          502,
        );
      }

      if (code === 'INVALID_REQUEST') {
        return reply(
          {
            error:
              'Gemini rejected the analysis request.',
            stage,
            code,
          },
          502,
        );
      }

      if (
        code === 'GEMINI_PROVIDER_ERROR' ||
        code === 'GEMINI_TIMEOUT' ||
        code === 'GEMINI_NETWORK_ERROR'
      ) {
        return reply(
          {
            error:
              'AI analysis is temporarily unavailable. Please try again shortly.',
            stage,
            code,
            retryable: true,
          },
          503,
        );
      }

      return reply(
        {
          error:
            'AI provider could not complete the assessment.',
          stage,
          code,
        },
        502,
      );
    }

    // --------------------------------------------------------
    // DATABASE / OTHER SERVER ERRORS
    // --------------------------------------------------------

    return reply(
      {
        error:
          'Could not process assessment; please retry.',
        stage,
        code,
      },
      500,
    );
  }
});
