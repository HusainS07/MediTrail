import { createRemoteJWKSet, jwtVerify } from 'npm:jose@5.9.6';

const firebaseProjectId = 'meditrail-70a6c';
const firebaseIssuer = `https://securetoken.google.com/${firebaseProjectId}`;
const firebaseKeys = createRemoteJWKSet(
  new URL('https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com'),
);

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, apikey, content-type, x-client-info',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
  'Content-Type': 'application/json',
};

function jsonResponse(body: Record<string, unknown>, status = 200): Response {
  return new Response(JSON.stringify(body), { status, headers: corsHeaders });
}

function sanitizeProfile(value: unknown): Record<string, unknown> | null {
  if (typeof value !== 'object' || value === null || Array.isArray(value)) {
    return null;
  }

  const source = value as Record<string, unknown>;
  const ageYears = source.ageYears;
  if (typeof ageYears !== 'number' || !Number.isInteger(ageYears) || ageYears < 0 || ageYears > 130) {
    return null;
  }

  const safeProfile: Record<string, unknown> = { ageYears };
  for (const [field, maxLength] of [['gender', 60], ['bloodGroup', 20]] as const) {
    const entry = source[field];
    if (entry !== undefined) {
      if (typeof entry !== 'string' || entry.length > maxLength) {
        return null;
      }
      safeProfile[field] = entry;
    }
  }

  for (const [field, maxValue] of [['heightCm', 300], ['weightKg', 700]] as const) {
    const entry = source[field];
    if (entry !== undefined) {
      if (typeof entry !== 'number' || !Number.isFinite(entry) || entry <= 0 || entry > maxValue) {
        return null;
      }
      safeProfile[field] = entry;
    }
  }

  const dietaryPreferences = source.dietaryPreferences;
  if (dietaryPreferences !== undefined) {
    if (typeof dietaryPreferences !== 'string' || dietaryPreferences.length > 240) {
      return null;
    }
    safeProfile.dietaryPreferences = dietaryPreferences;
  }

  for (const field of ['allergies', 'conditions', 'medications']) {
    const entries = source[field];
    if (
      !Array.isArray(entries) ||
      entries.length > 20 ||
      !entries.every((entry) => typeof entry === 'string' && entry.length <= 100)
    ) {
      return null;
    }
    safeProfile[field] = entries;
  }

  return safeProfile;
}

const systemInstruction = `You are MediTrail AI, an AI health-information assistant for people in India. Be calm, respectful, clinically organized, concise, and specific. Never claim to be a doctor or imply a clinical relationship.

Answer the user's exact question first, then use short, clear bullets for practical next steps. Use metric units and Indian context (such as common foods or local care options) when relevant; do not assume the user's language, location, diet, or access to care.

Use only the current question and the filtered health profile provided here. Profile details are user-provided and may be incomplete or outdated. Do not infer missing facts. You do not receive previous chats or medical-vault records.

Be accurate and cautious: distinguish general information from uncertainty. Never invent diagnoses, test results, citations, guideline recommendations, or precise risk estimates. Do not diagnose, prescribe, or tell someone to start, stop, or change a medicine or dose. For individual treatment decisions, medication interactions, pregnancy, children, or complex conditions, recommend a qualified clinician or pharmacist.

Ask at most one focused follow-up question, and only when missing information materially affects the answer. Otherwise, state any important limitation briefly.

For severe, rapidly worsening, or potentially life-threatening symptoms, advise immediate emergency care; in India, call 112 or the local emergency service. For other concerns, clearly indicate whether care is urgent, should be sought soon, or can be routine.`;

Deno.serve(async (request: Request) => {
  if (request.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }
  if (request.method !== 'POST') {
    return jsonResponse({ error: 'Method not allowed.' }, 405);
  }

  const authorization = request.headers.get('Authorization') ?? '';
  const tokenMatch = authorization.match(/^Bearer\s+(.+)$/i);
  if (!tokenMatch) {
    return jsonResponse({ error: 'Authentication is required.' }, 401);
  }

  try {
    const { payload } = await jwtVerify(tokenMatch[1], firebaseKeys, {
      algorithms: ['RS256'],
      issuer: firebaseIssuer,
      audience: firebaseProjectId,
    });
    if (typeof payload.sub !== 'string' || payload.sub.length === 0) {
      return jsonResponse({ error: 'Invalid authentication token.' }, 401);
    }
  } catch {
    return jsonResponse({ error: 'Invalid or expired authentication token.' }, 401);
  }

  const contentLength = Number(request.headers.get('content-length') ?? 0);
  if (contentLength > 16384) {
    return jsonResponse({ error: 'Request body is too large.' }, 413);
  }

  let body: unknown;
  try {
    const rawBody = await request.text();
    if (rawBody.length > 16384) {
      return jsonResponse({ error: 'Request body is too large.' }, 413);
    }
    body = JSON.parse(rawBody);
  } catch {
    return jsonResponse({ error: 'Request body must be valid JSON.' }, 400);
  }
  const question = typeof body === 'object' && body !== null && 'question' in body
    ? (body as { question?: unknown }).question
    : undefined;
  if (typeof question !== 'string' || question.trim().length === 0) {
    return jsonResponse({ error: 'A question is required.' }, 400);
  }
  if (question.length > 2000) {
    return jsonResponse({ error: 'Questions must be 2000 characters or fewer.' }, 413);
  }
  const profile = typeof body === 'object' && body !== null && 'profile' in body
    ? sanitizeProfile((body as { profile?: unknown }).profile)
    : null;
  if (!profile) {
    return jsonResponse({ error: 'A valid health profile context is required.' }, 400);
  }

  const apiKey = Deno.env.get('GEMINI_API_KEY');
  if (!apiKey) {
    return jsonResponse({ error: 'AI service is not configured.' }, 503);
  }

  const endpoint =
    'https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-flash-lite:generateContent';

  let providerResponse: Response;
  try {
    providerResponse = await fetch(endpoint, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'x-goog-api-key': apiKey,
      },
      body: JSON.stringify({
        system_instruction: {
          parts: [{ text: systemInstruction }],
        },
        contents: [{
          role: 'user',
          parts: [{
            text: `Health profile context (may be incomplete):\n${JSON.stringify(profile)}\n\nCurrent question:\n${question.trim()}`,
          }],
        }],
        generationConfig: { temperature: 0.3, maxOutputTokens: 700 },
      }),
    });
  } catch (error) {
    console.error('Gemini request failed:', error);
    return jsonResponse({ error: 'Could not reach the AI provider. Please try again.' }, 502);
  }

  if (!providerResponse.ok) {
    console.error('Gemini returned HTTP status:', providerResponse.status);
    return jsonResponse({
      error: `The AI provider could not answer this request (HTTP ${providerResponse.status}).`,
    }, 502);
  }

  const result = await providerResponse.json();
  const answer = result?.candidates?.[0]?.content?.parts
    ?.map((part: { text?: string }) => part.text ?? '')
    .join('')
    .trim();
  if (typeof answer !== 'string' || answer.length === 0) {
    return jsonResponse({ error: 'The AI provider did not return a usable answer.' }, 502);
  }

  return jsonResponse({ answer });
});
