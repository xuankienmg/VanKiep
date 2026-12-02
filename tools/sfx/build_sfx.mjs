// Xuất bộ âm thanh "Hiện đại" từ design/sfx-demo.html ra file WAV cho Godot.
// Chạy từ thư mục gốc dự án:  node tools/sfx/build_sfx.mjs
// - SFX:  godot/assets/sfx/<tên>.wav   (stereo, đã trộn reverb như trang demo)
// - Nhạc: godot/assets/music/<tên>_loop.wav (stereo, có điểm lặp trong chunk "smpl")
import { readFileSync, writeFileSync, mkdirSync } from "node:fs";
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
const lib = new Function(html.slice(a, b) + "\nreturn { NEW, REV, BGM, normalize, SR };")();
const { NEW, REV, BGM, normalize, SR } = lib;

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

function renderSfx(key) {
  const dry = Float64Array.from(normalize(NEW[key](), key), v => v * SFX_GAIN);
  const send = (REV[key] ?? 0.18) * REV_OUT;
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

function renderLoop(name) {
  const dry = Float64Array.from(normalize(BGM[name](), "bgm"));
  const n = dry.length, L = Float64Array.from(dry), R = Float64Array.from(dry);
  const send = 0.15 * REV_OUT;
  for (const [c, out] of [[0, L], [1, R]]) {
    const w = convolve(dry, IR[c]);
    for (let i = 0; i < w.length; i++) out[i % n] += w[i] * send; // đuôi vang quấn về đầu: lặp liền mạch
  }
  let m = 0;
  for (let i = 0; i < n; i++) m = Math.max(m, Math.abs(L[i]), Math.abs(R[i]));
  if (m > 0.95) for (let i = 0; i < n; i++) { L[i] *= 0.95 / m; R[i] *= 0.95 / m; }
  return [L, R];
}

const sfxDir = join(ROOT, "godot", "assets", "sfx"), musicDir = join(ROOT, "godot", "assets", "music");
mkdirSync(sfxDir, { recursive: true });
mkdirSync(musicDir, { recursive: true });
const rows = [];
for (const key of Object.keys(NEW)) {
  const [L, R] = renderSfx(key);
  writeFileSync(join(sfxDir, key + ".wav"), wav(L, R, false));
  rows.push(`| \`${key}.wav\` | ${(L.length / SR).toFixed(2)} s |`);
}
for (const name of Object.keys(BGM)) {
  const [L, R] = renderLoop(name);
  writeFileSync(join(musicDir, name + "_loop.wav"), wav(L, R, true));
  rows.push(`| \`../music/${name}_loop.wav\` | ${(L.length / SR).toFixed(2)} s (lặp) |`);
}
writeFileSync(join(sfxDir, "MANIFEST.md"),
  "# Âm thanh Vận Kiếp — bộ Hiện đại\n\n" +
  "Sinh tự động bằng `node tools/sfx/build_sfx.mjs` từ mã tổng hợp trong `design/sfx-demo.html` (cột Hiện đại). " +
  "Không sửa tay các file này; sửa công thức trong trang demo rồi chạy lại script.\n\n" +
  "WAV 16-bit stereo 44,1 kHz, đã trộn reverb. Nhạc nền có điểm lặp trong chunk `smpl`.\n\n" +
  "| File | Độ dài |\n|---|---|\n" + rows.join("\n") + "\n");
console.log(`Đã xuất ${Object.keys(NEW).length} SFX và ${Object.keys(BGM).length} vòng nhạc.`);
