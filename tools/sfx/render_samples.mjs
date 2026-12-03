import { spawn } from "node:child_process";
import { existsSync, mkdtempSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";

export async function renderSamples(source) {
  const chrome = [
    process.env.SFX_CHROMIUM,
    "C:/Program Files/Google/Chrome/Application/chrome.exe",
    "C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe",
  ].filter(Boolean).find(existsSync);
  if (!chrome) throw new Error("Set SFX_CHROMIUM to a Chromium browser executable.");

  const profile = mkdtempSync(join(tmpdir(), "vankiep-sfx-"));
  const child = spawn(chrome, [
    "--headless", "--disable-gpu", "--no-first-run", "--disable-background-networking",
    "--remote-debugging-pipe", `--user-data-dir=${profile}`,
  ], { stdio: ["ignore", "ignore", "ignore", "pipe", "pipe"], windowsHide: true });
  let pending = "";
  let id = 0;
  const requests = new Map();
  const rejectAll = error => {
    for (const { reject } of requests.values()) reject(error);
    requests.clear();
  };
  child.once("error", rejectAll);
  child.once("exit", code => rejectAll(new Error(`Chromium exited (${code})`)));
  child.stdio[3].on("error", rejectAll);
  child.stdio[4].setEncoding("utf8").on("data", chunk => {
    const messages = (pending + chunk).split("\0");
    pending = messages.pop();
    for (const message of messages) {
      const { id, result, error } = JSON.parse(message);
      const request = requests.get(id);
      if (!request) continue;
      requests.delete(id);
      if (error) request.reject(new Error(error.message));
      else request.resolve(result);
    }
  });
  const send = (method, params = {}, sessionId) => new Promise((resolve, reject) => {
    const requestId = ++id;
    requests.set(requestId, { resolve, reject });
    child.stdio[3].write(JSON.stringify({ id: requestId, method, params, sessionId }) + "\0");
  });
  const timeout = setTimeout(() => rejectAll(new Error("Audio rendering timed out.")), 45000);
  try {
    const { targetId } = await send("Target.createTarget", { url: "about:blank" });
    const { sessionId } = await send("Target.attachToTarget", { targetId, flatten: true });
    const { result, exceptionDetails } = await send("Runtime.evaluate", {
      expression: source, awaitPromise: true, returnByValue: true,
    }, sessionId);
    if (exceptionDetails) throw new Error(exceptionDetails.exception?.description ?? exceptionDetails.text);
    return Object.fromEntries(Object.entries(result.value).map(([key, { audio, send }]) => {
      const bytes = Uint8Array.from(Buffer.from(audio, "base64"));
      return [key, { audio: new Float32Array(bytes.buffer), send }];
    }));
  } finally {
    clearTimeout(timeout);
    child.kill();
  }
}
