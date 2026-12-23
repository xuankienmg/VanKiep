// Export the approved demo variants as WAV. Run: node tools/sfx/build_sfx.mjs
import { readFileSync, writeFileSync } from "node:fs";
import { renderSamples } from "./render_samples.mjs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const ROOT = join(dirname(fileURLToPath(import.meta.url)), "..", "..");
const html = readFileSync(join(ROOT, "design", "sfx-demo.html"), "utf8");

// Lấy phần DSP thuần (không đụng DOM) giữa hai mốc trong trang demo
const a = html.indexOf("// ================= DSP chung");
const b = html.indexOf("// ================= Phát");
if (a < 0 || b < 0) throw new Error("Không tìm thấy mốc DSP trong sfx-demo.html");

// Ngẫu nhiên có hạt giống để mỗi lần build ra cùng kết quả
let seed = 20261202;
Math.random = () => {
  seed = (seed + 0x6d2b79f5) | 0;
  let t = Math.imul(seed ^ (seed >>> 15), 1 | seed);
  t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
  return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
};
const dsp = html.slice(a, b);
const { SR } = new Function(dsp + "\nreturn { SR };")();
const sampleFiles = ["sfx-sample-data.js", "sfx-samples.js"]
  .map(file => readFileSync(join(ROOT, "design", file), "utf8"));
const requestedKeys = process.argv.slice(2);

const samples = await renderSamples(`
  (async () => {
    ${dsp}
    ${sampleFiles.join("\n")}
    Math.random = ${Math.random.toString()};
    let seed = 20261202;
    const ctx = new OfflineAudioContext(1, 1, SR);
    const cache = { sample: {} };
    const requestedKeys = ${JSON.stringify(requestedKeys)};
    for (const key of requestedKeys) {
      if (!Object.hasOwn(SAMPLE_LAYERS, key)) throw new Error("Unknown SFX: " + key);
    }
    await prepareSamples(requestedKeys.length ? requestedKeys : Object.keys(SAMPLE_LAYERS));
    return Object.fromEntries(Object.entries(cache.sample).map(([key, buffer]) => {
      const bytes = new Uint8Array(buffer.getChannelData(0).buffer);
      let binary = "";
      for (let i = 0; i < bytes.length; i += 8192) {
        binary += String.fromCharCode(...bytes.subarray(i, i + 8192));
      }
      return [key, { audio: btoa(binary), send: SAMPLE_REVERB[key] ?? REV[key] ?? 0.18 }];
    }));
  })()
`);

// ---------- Reverb: cùng phòng vang với trang demo (nhiễu stereo, tắt dần 2,4 s, pre-delay 15 ms) ----------
function makeIR(dur) {
  const n = Math.floor(dur * SR), pre = Math.floor(0.015 * SR), chans = [];
  for (let c = 0; c < 2; c++) {
    const d = new Float64Array(n);
    let lp = 0;
    for (let i = pre; i < n; i++) { lp += 0.35 * ((Math.random() * 2 - 1) - lp); d[i] = lp * Math.exp(-(i - pre) / SR * 2.8); }
    chans.push(d);
  }
  // ConvolverNode của trình duyệt tự chuẩn hóa IR; ước lượng tương đương: chuẩn L2 ≈ 0,41
  let e = 0;
  for (const d of chans) for (const v of d) e += v * v;
  const k = 0.41 / Math.sqrt(e / 2);
  for (const d of chans) for (let i = 0; i < d.length; i++) d[i] *= k;
  return chans;
}
function fft(re, im, inv) {
  const n = re.length;
  for (let i = 1, j = 0; i < n; i++) {
    let bit = n >> 1;
    for (; j & bit; bit >>= 1) j ^= bit;
    j ^= bit;
    if (i < j) { [re[i], re[j]] = [re[j], re[i]]; [im[i], im[j]] = [im[j], im[i]]; }
  }
  for (let len = 2; len <= n; len <<= 1) {
    const ang = (inv ? 2 : -2) * Math.PI / len, wr = Math.cos(ang), wi = Math.sin(ang);
    for (let i = 0; i < n; i += len) {
      let cr = 1, ci = 0;
      for (let k = 0; k < len / 2; k++) {
        const ar = re[i + k], ai = im[i + k], br = re[i + k + len / 2], bi = im[i + k + len / 2];
        const xr = br * cr - bi * ci, xi = br * ci + bi * cr;
        re[i + k] = ar + xr; im[i + k] = ai + xi;
        re[i + k + len / 2] = ar - xr; im[i + k + len / 2] = ai - xi;
        const t = cr * wr - ci * wi; ci = cr * wi + ci * wr; cr = t;
      }
    }
  }
  if (inv) for (let i = 0; i < n; i++) { re[i] /= n; im[i] /= n; }
}
function convolve(x, h) {
  let n = 1;
  while (n < x.length + h.length) n <<= 1;
  const ar = new Float64Array(n), ai = new Float64Array(n), br = new Float64Array(n), bi = new Float64Array(n);
  ar.set(x); br.set(h);
  fft(ar, ai, false); fft(br, bi, false);
  for (let i = 0; i < n; i++) { const r = ar[i] * br[i] - ai[i] * bi[i]; ai[i] = ar[i] * bi[i] + ai[i] * br[i]; ar[i] = r; }
  fft(ar, ai, true);
  return ar.subarray(0, x.length + h.length - 1);
}

// ---------- WAV 16-bit stereo, tùy chọn chunk "smpl" để Godot nhận điểm lặp ----------
function wav(L, R, loop) {
  const frames = L.length, dataBytes = frames * 4, smplBytes = loop ? 8 + 36 + 24 : 0;
  const buf = Buffer.alloc(44 + dataBytes + smplBytes);
  let o = 0;
  const str = s => { buf.write(s, o, "ascii"); o += 4; }, u32 = v => { buf.writeUInt32LE(v, o); o += 4; }, u16 = v => { buf.writeUInt16LE(v, o); o += 2; };
  str("RIFF"); u32(36 + dataBytes + smplBytes); str("WAVE");
  str("fmt "); u32(16); u16(1); u16(2); u32(SR); u32(SR * 4); u16(4); u16(16);
  str("data"); u32(dataBytes);
  for (let i = 0; i < frames; i++) {
    buf.writeInt16LE(Math.round(Math.max(-1, Math.min(1, L[i])) * 32767), o); o += 2;
    buf.writeInt16LE(Math.round(Math.max(-1, Math.min(1, R[i])) * 32767), o); o += 2;
  }
  if (loop) {
    str("smpl"); u32(36 + 24);
    u32(0); u32(0); u32(Math.round(1e9 / SR)); u32(60); u32(0); u32(0); u32(0); u32(1); u32(0);
    u32(0); u32(0); u32(0); u32(frames - 1); u32(0); u32(0);
  }
  return buf;
}

const IR = makeIR(2.4);
const SFX_GAIN = 0.55, REV_OUT = 0.8; // như trang demo: gain bộ hiện đại 0,55, đầu ra reverb 0,8

function renderSfx({ audio, send: reverb }) {
  const dry = Float64Array.from(audio, v => v * SFX_GAIN);
  const send = reverb * REV_OUT;
  let L = Float64Array.from(dry), R = Float64Array.from(dry);
  if (send > 0) {
    const wl = convolve(dry, IR[0]), wr = convolve(dry, IR[1]);
    L = new Float64Array(wl.length); R = new Float64Array(wl.length);
    for (let i = 0; i < wl.length; i++) { const d = i < dry.length ? dry[i] : 0; L[i] = d + wl[i] * send; R[i] = d + wr[i] * send; }
  }
  // cắt đuôi dưới -66 dB, fade 20 ms cuối
  let end = L.length;
  while (end > dry.length && Math.abs(L[end - 1]) < 5e-4 && Math.abs(R[end - 1]) < 5e-4) end--;
  L = L.subarray(0, end); R = R.subarray(0, end);
  const f = Math.min(end, Math.floor(0.02 * SR));
  for (let i = 0; i < f; i++) { const g = i / f; L[end - 1 - i] *= g; R[end - 1 - i] *= g; }
  return [L, R];
}

const sfxDir = join(ROOT, "godot", "assets", "sfx");
const manifestPath = join(sfxDir, "MANIFEST.md");
const rendered = Object.entries(samples).map(([key, sample]) => {
  const [left, right] = renderSfx(sample);
  if (!left.some(value => Math.abs(value) > 0.01) || !left.every(Number.isFinite) || !right.every(Number.isFinite)) {
    throw new Error(`Invalid rendered audio for ${key}`);
  }
  return { key, data: wav(left, right, false), duration: (left.length / SR).toFixed(2) };
});
let manifest = readFileSync(manifestPath, "utf8").replaceAll("\r\n", "\n");
manifest = manifest.replace(/^[\s\S]*?(?=\| File)/, "# Âm thanh Cultivation Slots\n\n"
  + "Chạy `node tools/sfx/build_sfx.mjs` để xuất các bản **Mẫu mới** từ demo dưới dạng WAV stereo 16-bit, 44,1 kHz. "
  + "Các hàng đánh dấu Mẫu mới dùng công thức và [nguồn CC0](../../../design/sfx-samples.md) của trang nghe thử. "
  + "Các hàng còn lại ghi thời lượng của tài nguyên có sẵn.\n\n");
for (const { key, data, duration } of rendered) {
  writeFileSync(join(sfxDir, key + ".wav"), data);
  const prefix = "| `" + key + ".wav` |";
  manifest = manifest.split("\n").map(line => line.startsWith(prefix)
    ? prefix + " " + duration + " s (Mẫu mới) |" : line).join("\n");
}
writeFileSync(manifestPath, manifest);
console.log(`Exported ${rendered.length} approved WAV effects.`);
