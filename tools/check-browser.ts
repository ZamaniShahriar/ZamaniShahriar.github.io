// Opens every page in Chrome and checks what readers see.    quarto run tools/check-browser.ts    (after `quarto render`)
//
// Layout from phone to desktop, light and dark, accessibility (axe-core), search descriptions, and the
// interactive pieces. It serves _site by itself and needs only Quarto and Chrome.
import { spawn } from "node:child_process";
import { existsSync, mkdtempSync, readdirSync, readFileSync, rmSync, statSync } from "node:fs";
import { createHash } from "node:crypto";
import { tmpdir } from "node:os";
import { extname, join } from "node:path";
import process from "node:process";

const WIDTHS = [1280, 768, 390, 320];
const TABS = 4;
const AXE = "https://cdn.jsdelivr.net/npm/axe-core@4.14.1/axe.min.js";
const AXE_SHA256 = "29348999450cdf2849a8e70b7912fc2da85a849da39c0d0d5394f51d4a9ed95c";
const site = process.argv.slice(2).find((a) => !a.startsWith("-") && existsSync(join(a, "index.html"))) ?? "_site";
const problems = new Set<string>(), notes = new Set<string>();
const sleep = (ms: number) => new Promise((r) => setTimeout(r, ms));

function finish(message = "") {
  const ci = process.env.GITHUB_ACTIONS;
  for (const n of [...notes].sort()) console.log("note: " + n);
  for (const p of [...problems].sort()) console.log((ci ? "::warning::" : "PROBLEM ") + p);
  if (message) console.log(message);
  chrome?.kill("SIGKILL");
  try { rmSync(profile, { recursive: true, force: true, maxRetries: 5 }); } catch { /* Chrome may still be closing */ }
  process.exit(problems.size ? 1 : 0);
}

if (!existsSync(join(site, "index.html"))) {
  console.log("PROBLEM there is no rendered site. Run `quarto render` first.");
  process.exit(1);
}
const chromePath = [process.env.CHROME, "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome",
  "/usr/bin/google-chrome", "/usr/bin/chromium"].find((p) => p && existsSync(p));
if (!chromePath) {
  console.log("SKIPPED: the browser checks need Google Chrome.");
  process.exit(0);
}

// A small web server for the rendered site
const types: Record<string, string> = { ".html": "text/html", ".css": "text/css", ".js": "text/javascript", ".json": "application/json",
  ".svg": "image/svg+xml", ".png": "image/png", ".jpg": "image/jpeg", ".pdf": "application/pdf", ".woff2": "font/woff2", ".woff": "font/woff" };
const server = Deno.serve({ port: 0, hostname: "127.0.0.1", onListen() {} }, (request: Request) => {
  let file = join(site, decodeURIComponent(new URL(request.url).pathname));
  if (existsSync(file) && statSync(file).isDirectory()) file = join(file, "index.html");
  if (!existsSync(file)) return new Response("missing", { status: 404 });
  return new Response(readFileSync(file), { headers: { "content-type": types[extname(file)] ?? "application/octet-stream" } });
});
const base = `http://127.0.0.1:${server.addr.port}/`;
const pages = readdirSync(site, { recursive: true }).map(String)
  .filter((f) => f.endsWith(".html") && !f.startsWith("site_libs")).sort();

// Start Chrome and talk to it over its debugging connection
const profile = mkdtempSync(join(tmpdir(), "check-browser-"));
const chrome = spawn(chromePath, ["--headless=new", "--remote-debugging-port=0", `--user-data-dir=${profile}`, "--no-first-run",
  "--hide-scrollbars", ...(process.platform === "linux" ? ["--no-sandbox"] : []), "about:blank"], { stdio: ["ignore", "ignore", "pipe"] });
setTimeout(() => { problems.add("the browser checks took longer than 4 minutes and were stopped"); finish(); }, 240_000);
const address = await new Promise<string>((resolve) => {
  let text = "";
  chrome.stderr.on("data", (d) => { text += d; const m = text.match(/ws:\/\/\S+/); if (m) resolve(m[0]); });
  setTimeout(() => resolve(""), 30_000);
});
if (!address) { problems.add("Chrome did not start"); finish(); }
const socket = new WebSocket(address);
await new Promise((r) => (socket.onopen = r));
// deno-lint-ignore no-explicit-any
type Any = any;
const waiting = new Map<number, (v: Any) => void>(), listeners = new Map<string, (m: string, p: Any) => void>();
let count = 0;
socket.onmessage = (event) => {
  const d = JSON.parse(event.data);
  if (d.id) { waiting.get(d.id)?.(d); waiting.delete(d.id); } else listeners.get(d.sessionId)?.(d.method, d.params);
};
function send(method: string, params = {}, sessionId?: string): Promise<Any> {
  return new Promise((resolve, reject) => {
    const id = ++count, timer = setTimeout(() => reject(new Error(`${method} did not answer`)), 30_000);
    waiting.set(id, (d) => { clearTimeout(timer); d.error ? reject(new Error(`${method}: ${d.error.message}`)) : resolve(d.result); });
    socket.send(JSON.stringify({ id, method, params, sessionId }));
  });
}

const axe = await fetch(AXE).then((r) => r.text()).catch(() => "");
const axeReady = createHash("sha256").update(axe).digest("hex") === AXE_SHA256;
if (!axeReady) notes.add("accessibility was not checked, because axe-core could not be downloaded");

class Tab {
  session = ""; page = ""; loaded = () => {}; urls = new Map<string, string>();
  static async open() {
    const tab = new Tab();
    const { browserContextId } = await send("Target.createBrowserContext"); // its own storage, like a private window
    const { targetId } = await send("Target.createTarget", { url: "about:blank", browserContextId });
    tab.session = (await send("Target.attachToTarget", { targetId, flatten: true })).sessionId;
    listeners.set(tab.session, (m, p) => tab.event(m, p));
    for (const domain of ["Page", "Runtime", "Network"]) await tab.send(domain + ".enable");
    await tab.send("Emulation.setFocusEmulationEnabled", { enabled: true });
    return tab;
  }
  send(method: string, params = {}) { return send(method, params, this.session); }
  event(method: string, p: Any) {
    if (method === "Page.loadEventFired") this.loaded();
    if (method === "Runtime.exceptionThrown") problems.add(`${this.page}: script error: ${p.exceptionDetails.exception?.description?.split("\n")[0]}`);
    if (method === "Network.requestWillBeSent") {
      const url = p.request.url;
      this.urls.set(p.requestId, url);
      if (!url.startsWith(base) && !/^(data|blob|chrome|about)/.test(url)) notes.add(`${this.page}: loads something from another site: ${url}`);
    }
    if (method === "Network.responseReceived" && p.response.status >= 400) problems.add(`${this.page}: missing file ${p.response.url.replace(base, "")}`);
    if (method === "Network.loadingFailed" && !p.canceled) problems.add(`${this.page}: could not load ${(this.urls.get(p.requestId) ?? "").replace(base, "")}`);
  }
  async js(expression: string): Promise<Any> {
    const r = await this.send("Runtime.evaluate", { expression, returnByValue: true, awaitPromise: true });
    if (r.exceptionDetails) throw new Error(r.exceptionDetails.exception?.description?.split("\n")[0] ?? "script error");
    return r.result.value;
  }
  async go(page: string, width: number) {
    this.page = page;
    await this.send("Emulation.setDeviceMetricsOverride", { width, height: 900, deviceScaleFactor: 1, mobile: width < 600 });
    const done = new Promise<void>((resolve, reject) => {
      const timer = setTimeout(() => reject(new Error("did not finish loading")), 30_000);
      this.loaded = () => { clearTimeout(timer); resolve(); };
    });
    await this.send("Page.navigate", { url: base + page });
    await done;
    await this.js("document.fonts.ready.then(() => 1)");
    await sleep(120);
  }
}

const isDark = "document.body.classList.contains('quarto-dark')";
const toggle = "document.querySelector('.quarto-color-scheme-toggle').click()";

async function layout(tab: Tab, page: string, width: number) {
  await tab.go(page, width);
  const r = await tab.js(`(() => {
    const bar = document.querySelector('.navbar'), title = document.querySelector('.navbar-title');
    return { dark: ${isDark}, over: Math.max(document.documentElement.scrollWidth, innerWidth) - ${width},
      wide: [...document.querySelectorAll('main *')].filter(e => e.getBoundingClientRect().right > ${width} + 1).slice(0, 2).map(e => e.tagName.toLowerCase() + '.' + e.className).join(', '),
      menu: bar.offsetHeight > 70 || (title && getComputedStyle(title).display !== 'inline' && title.scrollWidth > title.clientWidth + 1),
      broken: [...document.images].filter(i => i.complete && !i.naturalWidth).map(i => i.src),
      description: document.querySelector('meta[name=description]')?.content?.trim() ?? '' } })()`);
  if (!r.dark) problems.add(`${page}: does not open in the dark theme`);
  if (r.over > 0) problems.add(`${page}: ${r.over} pixels too wide on a ${width}-pixel screen (${r.wide})`);
  if (r.menu) problems.add(`${page}: the menu does not fit on a ${width}-pixel screen`);
  for (const src of r.broken) problems.add(`${page}: broken picture ${src.replace(base, "")}`);
  if (!r.description && page !== "404.html") problems.add(`${page}: has no description for search engines. Add a subtitle to the page.`);
}

async function accessibility(tab: Tab, page: string, theme: string) {
  await tab.go(page, 1280);
  if ((await tab.js(isDark)) !== (theme === "dark")) { await tab.js(toggle); await sleep(400); }
  if ((await tab.js(isDark)) !== (theme === "dark")) { problems.add(`${page}: could not switch to the ${theme} theme`); return; }
  await tab.js(axe + ";1");
  // An empty top-left corner is normal in a table that also has row names
  const found = await tab.js(`axe.run(document, { resultTypes: ['violations'], rules: { 'empty-table-header': { enabled: false } } }).then(r => r.violations.map(v => ({ id: v.id, impact: v.impact, help: v.help,
    n: v.nodes.length, where: v.nodes[0].target.join(' '), why: (v.nodes[0].any[0] ?? v.nodes[0].all[0] ?? v.nodes[0].none[0])?.message ?? '' })))`);
  for (const v of found) {
    const text = `${page} (${theme}): accessibility, ${v.impact}: ${v.help} [${v.id}, ${v.n}x, ${v.where}] ${v.why}`;
    ["critical", "serious"].includes(v.impact) ? problems.add(text) : notes.add(text);
  }
}

// Theme button, publication filters, odds-ratio sliders and chart labels, wherever they appear
async function interactive(tab: Tab, page: string) {
  await tab.go(page, 1280);
  const has = (s: string) => tab.js(`!!document.querySelector('${s}')`);
  if (page === "index.html") {
    await tab.js(toggle); await sleep(300);
    const light = !(await tab.js(isDark));
    await tab.go("research.html", 1280);
    const kept = !(await tab.js(isDark));
    await tab.js(toggle); await sleep(300);
    if (!light || !kept || !(await tab.js(isDark))) problems.add("the light and dark button does not work, or its choice is not remembered");
  }
  if (await has(".pub-filter")) {
    const shown = "[...document.querySelectorAll('.pub')].filter(e => e.offsetParent).length";
    const all = await tab.js(shown), buttons = await tab.js("document.querySelectorAll('.pub-filter button').length");
    let sum = 0;
    for (let i = 1; i < buttons; i++) {
      const n = await tab.js(`(document.querySelectorAll('.pub-filter button')[${i}].click(), ${shown})`);
      if (!n || await tab.js("document.querySelectorAll('.pub-filter [aria-pressed=true]').length") !== 1) problems.add(`${page}: filter button ${i + 1} does not work`);
      sum += n;
    }
    if (sum !== all) problems.add(`${page}: the filters show ${sum} papers in total, but the page lists ${all}`);
    if (await tab.js(`(document.querySelector('.pub-filter button').click(), ${shown})`) !== all) problems.add(`${page}: the All button does not bring back every paper`);
  }
  if (await has(".risk")) {
    const text = "document.querySelector('.risk').innerText";
    const before = await tab.js(text);
    await tab.js("(() => { for (const i of document.querySelectorAll('.risk [data-in]')) { i.value = i.max; i.dispatchEvent(new Event('input')); } })()");
    if (await tab.js(text) === before) problems.add(`${page}: moving the sliders changes nothing`);
  }
  if (await has(".point b")) {
    await tab.js("document.querySelector('.point').focus()");
    if (await tab.js("getComputedStyle(document.querySelector('.point b')).display") === "none") problems.add(`${page}: chart labels do not appear`);
  }
}

type Job = [string, (tab: Tab) => Promise<void>];
const jobs: Job[] = pages.flatMap((p): Job[] => [
  ...WIDTHS.map((w): Job => [p, (t) => layout(t, p, w)]),
]);
// Theme changes are remembered per tab, so these run in their own tabs after the layout checks
const themed: Job[] = pages.flatMap((p): Job[] => [
  [p, (t) => interactive(t, p)],
  ...(axeReady ? ["dark", "light"].map((theme): Job => [p, (t) => accessibility(t, p, theme)]) : []),
]);
async function run(list: Job[]) {
  await Promise.all(Array.from({ length: TABS }, async () => {
    const tab = await Tab.open();
    for (let job = list.shift(); job; job = list.shift()) {
      try { await job[1](tab); } catch (e) { problems.add(`${job[0]}: ${(e as Error).message}`); }
    }
  }));
}
await run(jobs);
await run(themed);
finish(problems.size ? "" : `OK: ${pages.length} pages look right at ${WIDTHS.join(", ")} pixels${axeReady ? ", pass the accessibility checks in both themes" : ""} and respond to clicks`);
