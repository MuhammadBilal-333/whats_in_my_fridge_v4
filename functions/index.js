const { onRequest } = require('firebase-functions/v2/https');
const { defineSecret } = require('firebase-functions/params');
const admin = require('firebase-admin');
const cors = require('cors')({ origin: true });

admin.initializeApp();

// Stored encrypted in Google Cloud Secret Manager — never hardcoded in source.
const GROQ_API_KEY = defineSecret('GROQ_API_KEY');

exports.askChef = onRequest(
  {
    cors: true,
    secrets: [GROQ_API_KEY],
    timeoutSeconds: 60,
    memory: '256MiB',
  },
  (req, res) => {
    cors(req, res, async () => {
      if (req.method !== 'POST') {
        return res.status(405).json({ error: 'POST required' });
      }

      const message =
        typeof req.body?.message === 'string' ? req.body.message.trim() : '';
      if (!message || message.length > 5000) {
        return res
          .status(400)
          .json({ error: 'A message of 1-5000 characters is required.' });
      }

      const rawHistory = Array.isArray(req.body?.history)
        ? req.body.history.slice(-8)
        : [];
      const historyMessages = rawHistory
        .filter(
          (m) =>
            m &&
            (m.role === 'user' || m.role === 'assistant') &&
            typeof m.text === 'string' &&
            m.text.trim().length > 0
        )
        .map((m) => ({
          role: m.role,
          content: m.text.trim().slice(0, 2000),
        }));

      try {
        const response = await fetch(
          'https://api.groq.com/openai/v1/chat/completions',
          {
            method: 'POST',
            headers: {
              'Content-Type': 'application/json',
              Authorization: `Bearer ${GROQ_API_KEY.value()}`,
            },
            body: JSON.stringify({
              model: 'openai/gpt-oss-120b',
              temperature: 0.6,
              max_tokens: 700,
              messages: [
                {
                  role: 'system',
                  content:
                    'You are a friendly, practical AI Chef in the "What\'s in My Fridge?" app. Help users cook Pakistani, Indian, Asian, and International dishes safely and creatively. Give clear ingredient-based recipe ideas, substitutions, timings, and concise numbered steps. Mention food-safety precautions when relevant.',
                },
                ...historyMessages,
                { role: 'user', content: message },
              ],
            }),
          }
        );

        if (!response.ok) {
          const errText = await response.text();
          console.error('Groq API error:', response.status, errText);
          return res
            .status(502)
            .json({ error: 'AI Chef service returned an upstream error.' });
        }

        const data = await response.json();
        const reply = data?.choices?.[0]?.message?.content?.trim();
        if (!reply) {
          return res
            .status(502)
            .json({ error: 'Empty response from AI Chef.' });
        }

        return res.json({ reply });
      } catch (err) {
        console.error('AI Chef error:', err);
        return res
          .status(500)
          .json({ error: 'AI Chef is temporarily unavailable.' });
      }
    });
  }
);
