import crypto from "node:crypto";
import fs from "node:fs";
import http from "node:http";
import path from "node:path";
import { fileURLToPath } from "node:url";

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const PORT = Number(process.env.PORT || 8080);
const AUTH_USER = process.env.AUTH_USER || "";
const AUTH_PASS = process.env.AUTH_PASS || "";

const ROUTES = {
  "/": { file: "index.html", type: "text/html; charset=utf-8", cache: "no-cache" },
  "/index.html": { file: "index.html", type: "text/html; charset=utf-8", cache: "no-cache" },
  "/manifest.json": { file: "manifest.json", type: "application/manifest+json; charset=utf-8", cache: "public, max-age=3600" },
  "/icon.svg": { file: "icon.svg", type: "image/svg+xml", cache: "public, max-age=3600" },
  "/sw.js": { file: "sw.js", type: "application/javascript; charset=utf-8", cache: "no-cache" },
};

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

const server = http.createServer((req, res) => {
  const urlPath = (req.url || "/").split("?")[0];

  // Healthcheck endpoint for Railway (returns only ok, no app content)
  if (urlPath === "/health") {
    res.writeHead(200, { "Content-Type": "text/plain; charset=utf-8" });
    res.end("ok");
    return;
  }

  // Fail closed: never serve app if AUTH_USER / AUTH_PASS are missing
  if (!AUTH_USER || !AUTH_PASS) {
    res.writeHead(503, { "Content-Type": "text/plain; charset=utf-8" });
    res.end("Service locked: set AUTH_USER and AUTH_PASS environment variables in Railway.");
    return;
  }

  if (!isAuthorized(req)) {
    res.writeHead(401, {
      "WWW-Authenticate": 'Basic realm="Moser Off-Grid", charset="UTF-8"',
      "Content-Type": "text/plain; charset=utf-8",
    });
    res.end("Authentication required.");
    return;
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
    });
    res.end(body);
  } catch {
    res.writeHead(500, { "Content-Type": "text/plain; charset=utf-8" });
    res.end("Internal error");
  }
});

server.listen(PORT, "0.0.0.0", () => {
  console.log(`Moser Off-Grid private server listening on :${PORT} (auth=${AUTH_USER && AUTH_PASS ? "enabled" : "MISSING"})`);
});
