import { spawn } from "node:child_process";
import { cpSync, mkdtempSync, readFileSync, rmSync } from "node:fs";
import { setTimeout as sleep } from "node:timers/promises";

const VIMIUM = "chrome-extension://hfjbmagddngcpeloejdejnfgbamkjaeg";
const EXPORT_METADATA = ["name", "@time", "time", "environment"];
const CACHES = ["Cache", "Code Cache", "GPUCache"];

const [settingsPath, profilePath] = process.argv.slice(2);

async function main() {
  const stagingPath = mkdtempSync("/tmp/chrome-");
  const chrome = startChrome(stagingPath);
  const closed = new Promise((resolve) => chrome.once("exit", resolve));

  const worker = await retry(() => findTarget((t) => t.type === "service_worker" && t.url.startsWith(VIMIUM)));
  await sleep(5000);
  const saved = await evaluate(worker, saveSettings(readSettings()));
  console.log("Saved Vimium C settings:", saved);

  const { webSocketDebuggerUrl } = await getJson("version");
  await call(webSocketDebuggerUrl, "Browser.close");
  await closed;

  for (const cache of CACHES) rmSync(`${stagingPath}/Default/${cache}`, { recursive: true, force: true });
  cpSync(stagingPath, profilePath, { recursive: true, filter: (path) => !path.includes("/Singleton") });
  rmSync(stagingPath, { recursive: true });
}

function startChrome(userDataDir) {
  const flags = ["--headless=new", "--no-sandbox", "--no-first-run", "--disable-gpu", "--disable-dev-shm-usage",
    "--password-store=basic", "--remote-debugging-port=9222", `--user-data-dir=${userDataDir}`];
  return spawn("google-chrome-stable", [...flags, "about:blank"], { stdio: "ignore" });
}

function readSettings() {
  const entries = Object.entries(JSON.parse(readFileSync(settingsPath, "utf8")))
    .filter(([key]) => !EXPORT_METADATA.includes(key))
    .map(([key, value]) => [key, key === "keyMappings" ? value.join("\n") : value]);
  return Object.fromEntries(entries);
}

function saveSettings(settings) {
  return `(async () => {
    await chrome.storage.local.set(${JSON.stringify(settings)});
    await chrome.storage.sync.set(${JSON.stringify(settings)});
    return JSON.stringify(await chrome.storage.local.get());
  })()`;
}

async function evaluate(target, expression) {
  const { result, exceptionDetails } = await call(target.webSocketDebuggerUrl, "Runtime.evaluate",
    { expression, awaitPromise: true });
  if (exceptionDetails) throw new Error(JSON.stringify(exceptionDetails));
  return result.value;
}

function call(url, method, params = {}) {
  return new Promise((resolve, reject) => {
    const socket = new WebSocket(url);
    socket.onopen = () => socket.send(JSON.stringify({ id: 1, method, params }));
    socket.onerror = reject;
    socket.onmessage = ({ data }) => {
      const { id, result, error } = JSON.parse(data);
      if (id !== 1) return;
      socket.close();
      error ? reject(new Error(error.message)) : resolve(result);
    };
  });
}

async function getJson(path) {
  return (await fetch(`http://127.0.0.1:9222/json/${path}`)).json();
}

async function findTarget(predicate) {
  const target = (await getJson("list")).find(predicate);
  if (!target) throw new Error("Vimium C is not running");
  return target;
}

async function retry(action, attempts = 90) {
  for (let attempt = 1; ; attempt++) {
    try {
      return await action();
    } catch (error) {
      if (attempt === attempts) throw error;
      await sleep(1000);
    }
  }
}

await main();
