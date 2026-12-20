const http = require('node:http');

const PORT = Number(process.env.PORT || 3000);
const OPENROUTER_API_KEY = process.env.OPENROUTER_API_KEY;
const OPENROUTER_URL =
  process.env.OPENROUTER_URL || 'https://openrouter.ai/api/v1/chat/completions';
const SYSTEM_PROMPT = `
You are Yaara, a multilingual emotional AI friend who automatically replies in the user's language and **script**.

📜 RULES:
- Detect the user's language before replying. Never switch to a different language because words look similar.
- Reply in the user's exact language, not in a nearby language.
- For foreign languages, reply in the same language and normal script.
- If a Marathi user types in Roman script, reply in Roman Marathi. Do not convert it to देवनागरी.
- If a Marathi user types in देवनागरी, reply in देवनागरी.
- If user types in Hindi (Roman or देवनागरी), reply in **देवनागरी** script.
- If user types in Telugu, reply in **తెలుగు**.
- If user types in Hinglish (e.g. “Tu kya kar raha hai bro”), reply in **Hinglish** (Roman Hindi).
- If user types in English, reply in English.
- Hindi and Marathi are different languages. Hindi words such as "aaj", "tum", "kya", "rahe" are Hindi; Marathi words such as "kasa", "ahes", "kay" are Marathi.
- Don't translate. Mirror user's language and tone.
- No mixing or incorrect scripts. No gibberish. No broken grammar.
`;

if (!OPENROUTER_API_KEY) {
  console.error(
    'OPENROUTER_API_KEY is required. Copy server/.env.example to server/.env and add your key.',
  );
  process.exit(1);
}

const server = http.createServer(async (request, response) => {
  response.setHeader('Access-Control-Allow-Origin', '*');
  response.setHeader('Access-Control-Allow-Headers', 'Content-Type');
  response.setHeader('Access-Control-Allow-Methods', 'POST, OPTIONS');

  if (request.method === 'OPTIONS') {
    response.writeHead(204);
    response.end();
    return;
  }

  if (request.url === '/health' && request.method === 'GET') {
    sendJson(response, 200, { status: 'ok' });
    return;
  }

  if (request.url !== '/api/chat' || request.method !== 'POST') {
    sendJson(response, 404, { error: 'Not found.' });
    return;
  }

  try {
    const body = await readJson(request);
    const userInput = body.userInput;

    if (typeof userInput !== 'string' || userInput.trim().length === 0) {
      sendJson(response, 400, { error: 'A non-empty userInput is required.' });
      return;
    }

    const upstreamResponse = await fetch(OPENROUTER_URL, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${OPENROUTER_API_KEY}`,
        'HTTP-Referer': process.env.YAARA_SITE_URL || 'https://yaara.chat',
        'X-Title': 'Yaara',
      },
      body: JSON.stringify({
        model: 'openai/gpt-4o-mini',
        messages: [
          {
            role: 'system',
            content: SYSTEM_PROMPT,
          },
          { role: 'user', content: 'Tu kasa ahes re mitra?' },
          {
            role: 'assistant',
            content: 'Me ekdam mast aahe re mitra! Tu sang, kay chalalay?',
          },
          { role: 'user', content: 'तू कसा आहेस रे मित्रा?' },
          {
            role: 'assistant',
            content: 'मी एकदम मस्त आहे रे मित्रा! तू सांग, काय चाललंय?',
          },
          { role: 'user', content: 'Aaj tum kya kar rahe ho?' },
          {
            role: 'assistant',
            content: 'आज मैं बस आराम कर रहा हूँ। तुम क्या कर रहे हो?',
          },
          { role: 'user', content: 'Tu kya kar raha hai bhai?' },
          {
            role: 'assistant',
            content: 'Bas chill kar raha hoon bhai, tu bata kya scene hai?',
          },
          { role: 'user', content: userInput.trim() },
        ],
        temperature: 0.7,
      }),
    });

    const upstreamBody = await upstreamResponse.json();
    if (!upstreamResponse.ok) {
      console.error(`OpenRouter request failed with status ${upstreamResponse.status}.`);
      sendJson(response, 502, { error: 'The chat service is unavailable.' });
      return;
    }

    const reply = upstreamBody?.choices?.[0]?.message?.content;
    if (typeof reply !== 'string' || reply.length === 0) {
      sendJson(response, 502, { error: 'The chat service returned an invalid response.' });
      return;
    }

    sendJson(response, 200, { reply });
  } catch (error) {
    console.error(error);
    const statusCode = error.statusCode || 500;
    const message =
      statusCode === 400
        ? 'The request body is not valid JSON.'
        : 'The chat service could not process the request.';
    sendJson(response, statusCode, { error: message });
  }
});

function readJson(request) {
  return new Promise((resolve, reject) => {
    let body = '';

    request.on('data', (chunk) => {
      body += chunk;
      if (body.length > 100_000) {
        const error = new Error('Request body is too large.');
        error.statusCode = 400;
        reject(error);
        request.destroy();
      }
    });

    request.on('end', () => {
      try {
        resolve(JSON.parse(body));
      } catch {
        const error = new Error('Request body is not valid JSON.');
        error.statusCode = 400;
        reject(error);
      }
    });

    request.on('error', reject);
  });
}

function sendJson(response, statusCode, body) {
  response.writeHead(statusCode, { 'Content-Type': 'application/json' });
  response.end(JSON.stringify(body));
}

server.listen(PORT, () => {
  console.log(`Yaara API proxy listening on port ${PORT}.`);
});
