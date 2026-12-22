import crypto from "node:crypto";
import fs from "node:fs";
import http from "node:http";
import path from "node:path";
import { fileURLToPath } from "node:url";

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const PORT = Number(process.env.PORT || 8080);
const AUTH_USER = process.env.AUTH_USER || "";
const AUTH_PASS = process.env.AUTH_PASS || "";
const PUBLIC_MODE = process.env.PUBLIC_MODE === "true";
const OPENAI_API_KEY = process.env.OPENAI_API_KEY || "";
const OPENAI_MODEL = process.env.OPENAI_MODEL || "gpt-6-luna";
const HAS_AUTH = Boolean(AUTH_USER && AUTH_PASS);

const ROUTES = {
  "/": { file: "index.html", type: "text/html; charset=utf-8", cache: "no-cache" },
  "/index.html": { file: "index.html", type: "text/html; charset=utf-8", cache: "no-cache" },
  "/manifest.json": { file: "manifest.json", type: "application/manifest+json; charset=utf-8", cache: "public, max-age=3600" },
  "/icon.svg": { file: "icon.svg", type: "image/svg+xml", cache: "public, max-age=3600" },
  "/sw.js": { file: "sw.js", type: "application/javascript; charset=utf-8", cache: "no-cache" },
};

const CITY_LIST_PROMPT = [
  "0:HAWAII, 1:ANCHORAGE, 2:LOS ANGELES, 3:DENVER, 4:MEXICO CITY, 5:CHICAGO, 6:BOGOTA,",
  "7:NEW YORK, 8:TORONTO, 9:LA PAZ, 10:SAO PAULO, 11:S. GEORGIA, 12:AZORES, 13:LONDON,",
  "14:SCHAFFHAUSEN, 15:PARIS, 16:BERLIN, 17:MILAN, 18:MADRID, 19:CAIRO, 20:ISTANBUL,",
  "21:MOSCOW, 22:DUBAI, 23:KARACHI, 24:DELHI, 25:DHAKA, 26:BANGKOK, 27:SINGAPORE,",
  "28:HONG KONG, 29:TAIPEI, 30:BEIJING, 31:TOKYO, 32:SEOUL, 33:SYDNEY, 34:NOUMEA, 35:AUCKLAND, 36:APIA",
].join(" ");

const AI_SYSTEM_PROMPT = `You are a command parser for an H. Moser & Cie. Off-Grid hybrid watch.
Convert the user's natural language request (Japanese, English, French, German, Italian, or Spanish) into a JSON object with:
{
  "summary": "short confirmation in the user's requested language (lang)",
  "actions": [ ...one or more action objects... ]
}

Allowed action objects:
1. {"action": "alarm_in", "slot": 1 or 2 (default 2), "minutes": integer 1..1440}
   - Use for relative timers/alarms like "8分後", "パスタ茹でるから7分", "1時間半後に起こして".
2. {"action": "alarm_set", "slot": 1 or 2 (default 2), "hour": 0..23, "minute": 0..59, "repeat_mask": integer 1..127 (default 127), "enabled": true}
   - repeat_mask bits: Sun=1, Mon=2, Tue=4, Wed=8, Thu=16, Fri=32, Sat=64. Everyday=127, Weekdays=62, Weekends=65.
   - Use for absolute times like "明日6時半にアラーム1", "平日7時に起こして".
3. {"action": "alarm_disable", "slot": 1 or 2 (default 2)}
   - Use for turning off an alarm.
4. {"action": "set_home_city", "city_index": integer 0..36}
   - Cities: ${CITY_LIST_PROMPT}
5. {"action": "set_pref", "time_format_24h": boolean (optional), "dst_enabled": boolean (optional)}
   - Use for 24h/12h format or Auto DST toggles.
6. {"action": "sync_time"}
   - Use for syncing the watch RTC clock.

If the request cannot be mapped to any watch action, return {"summary": "理由(日本語)", "actions": []}.
Always return valid JSON only.`;

function safeEqual(a, b) {
  const ha = crypto.createHash("sha256").update(a).digest();
  const hb = crypto.createHash("sha256").update(b).digest();
  return crypto.timingSafeEqual(ha, hb);
}

function isAuthorized(req) {
  const header = req.headers.authorization || "";
  if (!header.startsWith("Basic ")) return false;
  let decoded = "";
  try {
    decoded = Buffer.from(header.slice(6), "base64").toString("utf8");
  } catch {
    return false;
  }
  const sep = decoded.indexOf(":");
  if (sep < 0) return false;
  const user = decoded.slice(0, sep);
  const pass = decoded.slice(sep + 1);
  return safeEqual(user, AUTH_USER) && safeEqual(pass, AUTH_PASS);
}

function sendJson(res, status, obj) {
  res.writeHead(status, {
    "Content-Type": "application/json; charset=utf-8",
    "Cache-Control": "no-store",
    "X-Content-Type-Options": "nosniff",
  });
  res.end(JSON.stringify(obj));
}

function readJsonBody(req, maxBytes = 4096) {
  return new Promise((resolve, reject) => {
    const chunks = [];
    let total = 0;
    req.on("data", (chunk) => {
      total += chunk.length;
      if (total > maxBytes) {
        reject(new Error("Request body too large"));
        req.destroy();
        return;
      }
      chunks.push(chunk);
    });
    req.on("end", () => {
      try {
        resolve(JSON.parse(Buffer.concat(chunks).toString("utf8") || "{}"));
      } catch {
        reject(new Error("Invalid JSON body"));
      }
    });
    req.on("error", reject);
  });
}

const AI_RATE_WINDOW_MS = 60_000;
const AI_RATE_MAX = 20;
const aiRateBuckets = new Map();

function isAiRateLimited(req) {
  const ip = String(req.headers["x-forwarded-for"] || req.socket?.remoteAddress || "unknown").split(",")[0].trim();
  const now = Date.now();
  const list = (aiRateBuckets.get(ip) || []).filter((ts) => now - ts < AI_RATE_WINDOW_MS);
  if (list.length >= AI_RATE_MAX) {
    aiRateBuckets.set(ip, list);
    return true;
  }
  list.push(now);
  aiRateBuckets.set(ip, list);
  return false;
}

async function handleAiParse(req, res) {
  if (isAiRateLimited(req)) {
    return sendJson(res, 429, { error: "Too many AI requests. Please wait a minute.", fallback: true });
  }
  if (!OPENAI_API_KEY) {
    return sendJson(res, 501, {
      error: "OPENAI_API_KEY is not configured on Railway.",
      fallback: true,
    });
  }

  let body;
  try {
    body = await readJsonBody(req);
  } catch (err) {
    return sendJson(res, 400, { error: err.message });
  }

  const text = typeof body.text === "string" ? body.text.trim() : "";
  if (!text) {
    return sendJson(res, 400, { error: "text is required" });
  }

  const contextLines = [
    body.lang ? `Preferred reply language (ISO 639-1): ${body.lang}` : "",
    body.now_iso ? `Current watch local time: ${body.now_iso}` : "",
    body.active_city ? `Active watch city: ${body.active_city}` : "",
    `User request: ${text}`,
  ].filter(Boolean).join("\n");

  try {
    const resp = await fetch("https://api.openai.com/v1/chat/completions", {
      method: "POST",
      headers: {
        Authorization: `Bearer ${OPENAI_API_KEY}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        model: OPENAI_MODEL,
        response_format: { type: "json_object" },
        messages: [
          { role: "system", content: AI_SYSTEM_PROMPT },
          { role: "user", content: contextLines },
        ],
      }),
    });

    if (!resp.ok) {
      const errTxt = await resp.text();
      return sendJson(res, 502, {
        error: `OpenAI API error (${resp.status}): ${errTxt.slice(0, 200)}`,
        fallback: true,
      });
    }

    const data = await resp.json();
    const content = data?.choices?.[0]?.message?.content || "{}";
    const parsed = JSON.parse(content);
    if (!Array.isArray(parsed.actions)) {
      return sendJson(res, 502, { error: "AI returned invalid actions format", fallback: true });
    }
    return sendJson(res, 200, {
      model: OPENAI_MODEL,
      summary: typeof parsed.summary === "string" ? parsed.summary : "",
      actions: parsed.actions,
    });
  } catch (err) {
    return sendJson(res, 502, { error: `AI request failed: ${err.message}`, fallback: true });
  }
}

const server = http.createServer(async (req, res) => {
  const urlPath = (req.url || "/").split("?")[0];

  // Healthcheck endpoint for Railway (returns only ok, no app content)
  if (urlPath === "/health") {
    res.writeHead(200, { "Content-Type": "text/plain; charset=utf-8" });
    res.end("ok");
    return;
  }

  // Fail closed: require Basic Auth unless PUBLIC_MODE=true is explicitly opted in
  if (!HAS_AUTH && !PUBLIC_MODE) {
    res.writeHead(503, { "Content-Type": "text/plain; charset=utf-8" });
    res.end("Service locked: set AUTH_USER and AUTH_PASS (or PUBLIC_MODE=true for public static hosting).");
    return;
  }

  if (HAS_AUTH && !isAuthorized(req)) {
    res.writeHead(401, {
      "WWW-Authenticate": 'Basic realm="Moser Off-Grid", charset="UTF-8"',
      "Content-Type": "text/plain; charset=utf-8",
    });
    res.end("Authentication required.");
    return;
  }

  // Never expose server-side OPENAI_API_KEY to unauthenticated public traffic
  const aiAllowed = Boolean(OPENAI_API_KEY && HAS_AUTH);

  if (urlPath === "/api/ai-status" && req.method === "GET") {
    return sendJson(res, 200, { enabled: aiAllowed, model: OPENAI_MODEL });
  }

  if (urlPath === "/api/ai-parse" && req.method === "POST") {
    if (!aiAllowed) {
      return sendJson(res, 501, { error: "AI endpoint requires Basic Auth + OPENAI_API_KEY.", fallback: true });
    }
    return await handleAiParse(req, res);
  }

  const route = ROUTES[urlPath];
  if (!route) {
    res.writeHead(404, { "Content-Type": "text/plain; charset=utf-8" });
    res.end("Not found");
    return;
  }

  const filePath = path.join(__dirname, route.file);
  try {
    const body = fs.readFileSync(filePath);
    res.writeHead(200, {
      "Content-Type": route.type,
      "Cache-Control": route.cache,
      "X-Content-Type-Options": "nosniff",
      "X-Frame-Options": "DENY",
      "Referrer-Policy": "no-referrer",
      "Permissions-Policy": "camera=(), geolocation=()",
      "Content-Security-Policy": "default-src 'self' 'unsafe-inline' data: blob:; connect-src 'self' https:; img-src 'self' data: blob:;",
    });
    res.end(body);
  } catch {
    res.writeHead(500, { "Content-Type": "text/plain; charset=utf-8" });
    res.end("Internal error");
  }
});

server.listen(PORT, "0.0.0.0", () => {
  const modeLabel = HAS_AUTH ? "basic-auth" : PUBLIC_MODE ? "public" : "LOCKED";
  console.log(
    `Moser Off-Grid server listening on :${PORT} (mode=${modeLabel}, openai=${OPENAI_API_KEY && HAS_AUTH ? OPENAI_MODEL : "off"})`
  );
});
