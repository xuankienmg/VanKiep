// So sánh bản đã lưu trong Git với tick.wav đang dùng trong workspace.
import { execFileSync } from 'node:child_process';
import { readFileSync, writeFileSync } from 'node:fs';
const root = new URL('../../', import.meta.url);
const old = execFileSync('git', ['show', 'HEAD:godot/assets/sfx/tick.wav'], { cwd: root, maxBuffer: 1024 * 1024 });
const current = readFileSync(new URL('godot/assets/sfx/tick.wav', root));
function info(b) {
  let format, pcm;
  for (let p = 12; p + 8 <= b.length;) {
    const size = b.readUInt32LE(p + 4), id = b.toString('ascii', p, p + 4);
    if (id === 'fmt ') format = b.subarray(p + 8, p + 8 + size);
    if (id === 'data') pcm = b.subarray(p + 8, p + 8 + size);
    p += 8 + size + (size % 2);
  }
  if (!format || !pcm || format.readUInt16LE(0) !== 1 || format.readUInt16LE(14) !== 16) throw Error('Cần WAV PCM 16 bit');
  const channels = format.readUInt16LE(2), rate = format.readUInt32LE(4);
  let peak = 0, energy = 0;
  for (let i = 0; i < pcm.length; i += 2) { const v = pcm.readInt16LE(i) / 32768; peak = Math.max(peak, Math.abs(v)); energy += v * v; }
  return { format, pcm, channels, rate, duration: pcm.length / (channels * 2 * rate), peak, rms: Math.sqrt(energy / (pcm.length / 2)) };
}
function loop(b) {
  const {format, pcm, channels, rate} = info(b), block = channels * 2;
  const step = Math.round(rate * .055), frames = step * 24;
  const out = Buffer.alloc(44 + frames * block);
  out.write('RIFF'); out.writeUInt32LE(out.length - 8, 4); out.write('WAVEfmt ', 8);
  out.writeUInt32LE(16, 16); format.copy(out, 20, 0, 16); out.write('data', 36); out.writeUInt32LE(frames * block, 40);
  for (let n = 0; n < 24; n++) pcm.copy(out, 44 + n * step * block, 0, Math.min(pcm.length, step * block));
  return out;
}
const uri = b => 'data:audio/wav;base64,' + b.toString('base64');
const previous = readFileSync(new URL('design/audio-variants/tick-mau-2.wav', root));
const entries = [[ 'A · Âm gốc trong Git', old ], [ 'B · Mẫu 2 — mõ trầm, ngọc lướt', previous ], [ 'C · Mẫu 3 mới — dây linh cầm', current ]].map(([name, bytes]) => ({name, audio:uri(bytes), loop:uri(loop(bytes)), ...info(bytes)}));
const cards = entries.map(e => `<article><h2>${e.name}</h2><p>${(e.duration * 1000).toFixed(0)} ms · Đỉnh ${(20*Math.log10(e.peak)).toFixed(1)} dBFS · RMS ${(20*Math.log10(e.rms)).toFixed(1)} dBFS</p><label>Tiếng đơn</label><audio controls src="${e.audio}"></audio><label>Quay liên tục — 24 nhịp, cách nhau 55 ms</label><audio controls src="${e.loop}"></audio></article>`).join('');
const page = `<!doctype html><html lang="vi"><meta charset="utf-8"><title>So sánh tiếng quẻ quay</title><style>body{background:#110e0c;color:#f1e8d8;font:17px system-ui;max-width:850px;margin:40px auto;padding:20px}h1,h2{color:#d4a64a}h2{font-size:21px}article{padding:20px;margin:20px 0;border:1px solid #665336;border-radius:12px}audio{display:block;width:100%;margin:8px 0 20px}p{line-height:1.6}</style><h1>So sánh tiếng quẻ quay</h1><p>A là âm gốc trong Git, B là mẫu 2 trước đó, C là mẫu 3 mới đang dùng. Các đoạn quay cùng nhịp 55 ms như game; giữ âm lượng thực tế của từng mẫu.</p>${cards}<script>document.addEventListener('play',e=>{for(const a of document.querySelectorAll('audio'))if(a!==e.target)a.pause()},true)</script></html>`;
writeFileSync(new URL('design/bat-quai-audio-compare.html', root), page);
for (const e of entries) console.log(e.name, JSON.stringify({ms: Math.round(e.duration*1000), peakDB: +(20*Math.log10(e.peak)).toFixed(1), rmsDB: +(20*Math.log10(e.rms)).toFixed(1)}));
