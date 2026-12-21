import assert from "node:assert/strict";
import { spawn } from "node:child_process";
import fs from "node:fs";
import net from "node:net";
import path from "node:path";
import { fileURLToPath } from "node:url";

const __dirname = path.dirname(fileURLToPath(import.meta.url));

function getFreePort() {
  return new Promise((resolve, reject) => {
    const srv = net.createServer();
    srv.listen(0, "127.0.0.1", () => {
      const { port } = srv.address();
      srv.close(() => resolve(port));
    });
    srv.on("error", reject);
  });
}

async function waitForServer(port, timeoutMs = 4000) {
  const start = Date.now();
  while (Date.now() - start < timeoutMs) {
    try {
      const res = await fetch(`http://127.0.0.1:${port}/health`);
      if (res.status === 200) return;
    } catch {}
    await new Promise((r) => setTimeout(r, 80));
  }
  throw new Error(`Server on port ${port} did not become ready`);
}

function startServer(env) {
  return spawn(process.execPath, [path.join(__dirname, "serve.mjs")], {
    env: { ...process.env, ...env },
    stdio: "ignore",
  });
}

async function run() {
  // 1. Validate manifest.json
  const manifest = JSON.parse(fs.readFileSync(path.join(__dirname, "manifest.json"), "utf8"));
  assert.ok(manifest.name && manifest.start_url, "manifest.json missing required fields");

  // 2. Validate inline JS in index.html
  const html = fs.readFileSync(path.join(__dirname, "index.html"), "utf8");
  const scriptMatch = html.match(/<script>([\s\S]*?)<\/script>/);
  assert.ok(scriptMatch, "index.html missing <script>");
  new Function(scriptMatch[1]);
  // Only same-origin optional AI endpoints may be called via fetch()
  const fetchMatches = [...scriptMatch[1].matchAll(/fetch\(([^)]+)\)/g)].map((m) => m[1]);
  for (const arg of fetchMatches) {
    assert.ok(
      arg.includes("/api/ai-status") || arg.includes("/api/ai-parse"),
      `Unexpected fetch() target in index.html: ${arg}`
    );
  }

  // 3. Validate serve.mjs fail-closed behavior (no AUTH_USER / AUTH_PASS -> 503)
  const portClosed = await getFreePort();
  const procClosed = startServer({ PORT: String(portClosed), AUTH_USER: "", AUTH_PASS: "" });
  try {
    await waitForServer(portClosed);
    const res = await fetch(`http://127.0.0.1:${portClosed}/`);
    assert.equal(res.status, 503, "Expected 503 when AUTH_USER/AUTH_PASS unset");
  } finally {
    procClosed.kill();
  }

  // 4. Validate Basic Auth protection and static routes
  const portAuth = await getFreePort();
  const procAuth = startServer({ PORT: String(portAuth), AUTH_USER: "ciuser", AUTH_PASS: "cipass" });
  try {
    await waitForServer(portAuth);
    const noAuth = await fetch(`http://127.0.0.1:${portAuth}/`);
    assert.equal(noAuth.status, 401, "Expected 401 without credentials");

    const badAuth = await fetch(`http://127.0.0.1:${portAuth}/`, {
      headers: { Authorization: "Basic " + Buffer.from("ciuser:wrong").toString("base64") },
    });
    assert.equal(badAuth.status, 401, "Expected 401 with wrong credentials");

    const goodHeaders = { Authorization: "Basic " + Buffer.from("ciuser:cipass").toString("base64") };
    for (const p of ["/", "/index.html", "/manifest.json", "/icon.svg", "/sw.js"]) {
      const ok = await fetch(`http://127.0.0.1:${portAuth}${p}`, { headers: goodHeaders });
      assert.equal(ok.status, 200, `Expected 200 for ${p}`);
    }
    const notFound = await fetch(`http://127.0.0.1:${portAuth}/does-not-exist`, { headers: goodHeaders });
    assert.equal(notFound.status, 404, "Expected 404 for unknown route");

    // 5. Validate AI endpoints (protected by Basic Auth, graceful 501 when OPENAI_API_KEY unset)
    const aiNoAuth = await fetch(`http://127.0.0.1:${portAuth}/api/ai-status`);
    assert.equal(aiNoAuth.status, 401, "Expected 401 for /api/ai-status without auth");

    const aiStatus = await fetch(`http://127.0.0.1:${portAuth}/api/ai-status`, { headers: goodHeaders });
    assert.equal(aiStatus.status, 200);
    const aiStatusJson = await aiStatus.json();
    assert.equal(aiStatusJson.enabled, false, "Expected ai disabled when OPENAI_API_KEY unset");

    const aiParse = await fetch(`http://127.0.0.1:${portAuth}/api/ai-parse`, {
      method: "POST",
      headers: { ...goodHeaders, "Content-Type": "application/json" },
      body: JSON.stringify({ text: "20分後" }),
    });
    assert.equal(aiParse.status, 501, "Expected 501 fallback when OPENAI_API_KEY unset");
  } finally {
    procAuth.kill();
  }

  // 6. Validate PUBLIC_MODE=true (serves static app publicly, but NEVER exposes OPENAI_API_KEY without Basic Auth)
  const portPub = await getFreePort();
  const procPub = startServer({
    PORT: String(portPub),
    AUTH_USER: "",
    AUTH_PASS: "",
    PUBLIC_MODE: "true",
    OPENAI_API_KEY: "dummy-key-should-not-be-exposed",
  });
  try {
    await waitForServer(portPub);
    const pubHome = await fetch(`http://127.0.0.1:${portPub}/`);
    assert.equal(pubHome.status, 200, "Expected 200 for / in PUBLIC_MODE=true");
    const pubAi = await fetch(`http://127.0.0.1:${portPub}/api/ai-status`);
    assert.equal((await pubAi.json()).enabled, false, "AI must stay disabled in unauthenticated PUBLIC_MODE");
    const pubParse = await fetch(`http://127.0.0.1:${portPub}/api/ai-parse`, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ text: "10分後" }),
    });
    assert.equal(pubParse.status, 501, "Expected 501 for /api/ai-parse in unauthenticated PUBLIC_MODE");
  } finally {
    procPub.kill();
  }

  console.log("ALL CI TESTS PASSED!");
}

run().catch((err) => {
  console.error(err);
  process.exit(1);
});
