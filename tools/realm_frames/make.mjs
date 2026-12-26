// The borders of the realm maps' cards, from frames.html to <out folder>/*.png. Edge draws them without a
// window:   node --experimental-websocket tools/realm_frames/make.mjs <out folder>
// Then each becomes assets/realms/frames/<name>.webp (cwebp -q 90), with an .import file like the ones there.
import { spawn } from "node:child_process"; import fs from "node:fs"; import os from "node:os"; import path from "node:path"; import { pathToFileURL, fileURLToPath } from "node:url";
const out = process.argv[2], page = pathToFileURL(path.join(path.dirname(fileURLToPath(import.meta.url)), "frames.html")).href;
const port = 9300 + Math.floor(Math.random()*600), dir = fs.mkdtempSync(path.join(os.tmpdir(), "edge_frames_")), wait = ms => new Promise(r => setTimeout(r, ms));
spawn("C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe", ["--headless=new", "--no-first-run", "--hide-scrollbars", `--remote-debugging-port=${port}`, `--user-data-dir=${dir}`, "about:blank"], { stdio: "ignore" });
let T; for (let i = 0; i < 60 && !T; i++) { await wait(300); try { T = (await (await fetch(`http://127.0.0.1:${port}/json`)).json()).find(t => t.type === "page"); } catch { } }
const ws = new WebSocket(T.webSocketDebuggerUrl); await new Promise(r => ws.onopen = r); let id = 0; const P = {};
ws.onmessage = m => { const d = JSON.parse(m.data); if (d.id) { P[d.id]?.(d); delete P[d.id]; } };
const send = (method, params = {}) => new Promise(r => { P[++id] = d => r(d.result || d); ws.send(JSON.stringify({ id, method, params })); });
await send("Page.enable"); await send("Emulation.setDefaultBackgroundColorOverride", { color: { r: 0, g: 0, b: 0, a: 0 } });
for (const land of ["angel", "amp", "demon", "harbor"]) for (const kind of ["tall", "wide", "crest"]) {
  await send("Page.navigate", { url: "about:blank" }); await send("Page.navigate", { url: `${page}#${land}/${kind}` }); let size;
  for (let i = 0; i < 50 && !size; i++) { await wait(100); size = (await send("Runtime.evaluate", { expression: "window.READY && JSON.stringify(window.READY)", returnByValue: true })).result?.value; }
  const [w, h] = JSON.parse(size); await send("Emulation.setDeviceMetricsOverride", { width: w, height: h, deviceScaleFactor: 2, mobile: false }); await wait(150);
  fs.writeFileSync(path.join(out, `${kind}_${land}.png`), Buffer.from((await send("Page.captureScreenshot", { format: "png" })).data, "base64")); console.log(land, kind, w, h);
}
await send("Browser.close"); await wait(400); process.exit(0);
