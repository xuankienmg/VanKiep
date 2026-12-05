// Bộ âm Bát Quái tổng hợp nguyên bản; không cần tải mẫu âm bên ngoài.
// Chạy sau build_sfx.mjs: node tools/sfx/build_bat_quai.mjs
import { readFileSync, writeFileSync } from 'node:fs';
const root = new URL('../../', import.meta.url);
const html = readFileSync(new URL('design/sfx-demo.html', root), 'utf8');
const dsp = html.slice(html.indexOf('// ================= DSP chung'), html.indexOf('// ================= Phát'));
let seed = 20261205;
const random = Math.random;
Math.random = () => { seed = (Math.imul(seed, 1664525) + 1013904223) >>> 0; return seed / 4294967296; };
const { SR, sounds } = new Function(dsp + `
return { SR, sounds: {
 tick: nMix([wood(1800, .045, .035), (() => {
   // Dây linh cầm: họa âm dây gảy và cao độ lướt nhẹ, không ngân chuông.
   const out = N(.048);
   for (let i = 0; i < out.length; i++) {
     const t = i / SR, phase = TAU * (780 * t + 100 * .008 * (1 - Math.exp(-t / .008)));
     out[i] = (Math.sin(phase) + .42 * Math.sin(phase * 2) + .16 * Math.sin(phase * 3)) * Math.exp(-t * 92) * Math.min(1, t / .0015) * .23;
   }
   return out;
 })()], [0, 0]),
 stop: nMix([wood(520, .075, .3), bell(P.E5, .29, .15, STONE)], [0, .003]),
 hit_row: nMix([pluck(P.C5, .75, .26), pluck(P.E5, .75, .24), pluck(P.G5, .85, .25), bell(P.C6, .8, .065, STONE)], [0, .075, .15, .15]),
 tam_tai: nMix([pluck(P.C5, 1.1, .22), pluck(P.D5, 1.1, .22), pluck(P.E5, 1.1, .23), pluck(P.G5, 1.2, .24), pluck(P.A5, 1.3, .24), bell(P.C5, 1.9, .18), bell(P.C6, 1.6, .07, STONE)], [0, .045, .09, .135, .18, .22, .22]),
 miss: nMix([pluck(P.E4, .55, .2), pluck(P.D4, .65, .16)], [0, .12]),
 recruit: nMix([pluck(P.G5, .75, .21), pluck(P.A5, .85, .2), bell(P.C6, 1.1, .13, STONE)], [0, .1, .18])
} };`)();
Math.random = random;
let manifest = readFileSync(new URL('godot/assets/sfx/MANIFEST.md', root), 'utf8');
for (const [key, dry] of Object.entries(sounds)) {
  // Vang ngắn cho âm mốc; tick và stop giữ gọn khi chồng nhiều cung.
  const wet = !['tick', 'stop'].includes(key);
  const data = new Float64Array(dry.length + (wet ? Math.round(.18 * SR) : 0));
  for (let i = 0; i < dry.length; i++) {
    data[i] += dry[i];
    if (wet) for (const [delay, gain] of [[.061, .13], [.113, .08], [.173, .04]]) data[i + Math.round(delay * SR)] += dry[i] * gain;
  }
  let peak = 0;
  // Loại DC và hạ âm trầm để tiếng ngọc không ù.
  let prev = 0, hp = 0;
  for (let i = 0; i < data.length; i++) { const x = data[i]; hp = .9957 * (hp + x - prev); prev = x; data[i] = hp; peak = Math.max(peak, Math.abs(hp)); }
  const target = key === 'tick' ? .23 : key === 'stop' ? .38 : .7;
  const out = Buffer.alloc(44 + data.length * 2);
  out.write('RIFF'); out.writeUInt32LE(out.length - 8, 4); out.write('WAVEfmt ', 8);
  out.writeUInt32LE(16, 16); out.writeUInt16LE(1, 20); out.writeUInt16LE(1, 22);
  out.writeUInt32LE(SR, 24); out.writeUInt32LE(SR * 2, 28); out.writeUInt16LE(2, 32); out.writeUInt16LE(16, 34);
  out.write('data', 36); out.writeUInt32LE(data.length * 2, 40);
  for (let i = 0; i < data.length; i++) {
    const fade = Math.min(1, i / (SR * .001), (data.length - 1 - i) / (SR * .012));
    const v = data[i] * target / peak * fade;
    if (!Number.isFinite(v) || Math.abs(v) > 1) throw new Error('Mẫu âm không hợp lệ: ' + key);
    out.writeInt16LE(Math.round(v * 32767), 44 + i * 2);
  }
  writeFileSync(new URL('godot/assets/sfx/' + key + '.wav', root), out);
  const duration = (data.length / SR).toFixed(2);
  manifest = manifest.replace(new RegExp('^\\| `' + key + '\\.wav` \\|.*$', 'm'), '| `' + key + '.wav` | ' + duration + ' s (Bát Quái: tổng hợp nguyên bản) |');
  console.log(key, duration + ' s', 'peak ≤ ' + target);
}
const note = '\nBộ Bát Quái (`tick`, `stop`, `hit_row`, `tam_tai`, `miss`, `recruit`): tái tạo bằng `node tools/sfx/build_bat_quai.mjs` sau lệnh build chung. Ngọc, khánh đồng và đàn tranh ngũ cung; WAV mono 16-bit 44,1 kHz. Không dùng mẫu âm bên ngoài.\n';
if (!manifest.includes('Bộ Bát Quái (`tick`')) manifest += note;
writeFileSync(new URL('godot/assets/sfx/MANIFEST.md', root), manifest);

// Nhúng âm thật: không fetch tài nguyên local (bị chặn khi mở file://).
const uri = bytes => 'data:audio/wav;base64,' + bytes.toString('base64');
const embedded = Object.fromEntries(Object.keys(sounds).map(key => [key, uri(readFileSync(new URL('godot/assets/sfx/' + key + '.wav', root)))]));
const tick = readFileSync(new URL('godot/assets/sfx/tick.wav', root));
const step = Math.round(SR * .065), frames = step * 20;
const preview = Buffer.alloc(44 + frames * 2);
tick.copy(preview, 0, 0, 44);
preview.writeUInt32LE(preview.length - 8, 4);
preview.writeUInt32LE(frames * 2, 40);
for (let n = 0; n < 20; n++) tick.copy(preview, 44 + n * step * 2, 44);
const pageUrl = new URL('design/bat-quai-audio.html', root);
let page = readFileSync(pageUrl, 'utf8');
page = page.replace(/\/\* AUDIO_DATA \*\/[\s\S]*?(?=const names=)/, '/* AUDIO_DATA */\nconst AUDIO_DATA=' + JSON.stringify(embedded) + ';\nconst TICK_PREVIEW=' + JSON.stringify(uri(preview)) + ';\n');
writeFileSync(pageUrl, page);
