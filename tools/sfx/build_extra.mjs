// Âm bổ sung 2026-12-24: đòn thường ba môn mở khoá, sự kiện trận, cửa hàng, kết quả ván.
// DSP trích từ design/sfx-demo.html, không dùng mẫu ngoài. Chạy: node tools/sfx/build_extra.mjs
import { readFileSync, writeFileSync, mkdirSync } from 'node:fs';
const root = new URL('../../', import.meta.url);
const html = readFileSync(new URL('design/sfx-demo.html', root), 'utf8');
const dsp = html.slice(html.indexOf('// ================= DSP chung'), html.indexOf('// ================= Phát'));
let seed = 20261224;
const random = Math.random;
Math.random = () => { seed = (Math.imul(seed, 1664525) + 1013904223) >>> 0; return seed / 4294967296; };
const { SR, sounds } = new Function(dsp + `
// Gầm thú: răng cưa trượt cao độ, rung thô, lọc thông thấp mở rồi khép.
function growl(f0, f1, dur, vol) {
  const o = N(dur); let ph = 0;
  for (let i = 0; i < o.length; i++) {
    const t = i / SR, k = t / dur;
    ph += (f0 + (f1 - f0) * k) * (1 + .05 * Math.sin(TAU * 31 * t)) / SR;
    o[i] = (2 * (ph % 1) - 1) * (.7 + .3 * Math.sin(TAU * 27 * t)) * Math.min(1, t / .02) * Math.pow(1 - k, 1.4) * vol;
  }
  return filt(o, 'lp', 1300, .9, 420);
}
// Tiền đồng: khánh cao, tắt nhanh.
const coin = (f, v) => bell(f, .26, v, [[1, 1, 1], [1.51, .6, .7], [2.74, .35, .4], [4.1, .15, .25]]);
const seq = (fs, step, dur, vol) => nMix(fs.map(f => pluck(f, dur, vol)), fs.map((_, i) => i * step));
return { SR, sounds: {
  // [đỉnh, vang, âm]
  hit_thu: [.45, .12, nMix([growl(210, 120, .26, .5), noise(.13, 'bp', 2600, 1.1, .8, .008, 900), drum(150, 62, .2, .55)], [0, .03, .07])],
  hit_tran: [.45, .16, nMix([noise(.12, 'bp', 3400, 2, .35, .02, 5200), bell(P.A5, .34, .24, STONE), bell(P.E6, .26, .1, STONE), drum(170, 90, .15, .4)], [0, .06, .085, .06])],
  hit_khoi: [.45, .1, nMix([wood(1150, .05, .3), wood(860, .06, .34), wood(330, .13, .75), noise(.05, 'bp', 1900, 1.2, .4, .001), drum(130, 70, .16, .4)], [0, .045, .09, .09, .09])],
  boss_shell: [.64, .28, nMix([noise(.4, 'lp', 240, .8, 1.3, .16, 700), drum(95, 40, .7, .85), bell(P.C4 / 2, 1.5, .5), bell(P.G4 / 2, 1.2, .22), noise(.25, 'bp', 700, .8, .5, .002)], [0, .32, .33, .33, .33])],
  revive: [.6, .3, nMix([noise(.55, 'bp', 700, 1, .3, .4, 2600), seq([P.G4, P.C5, P.E5, P.G5], .07, .8, .24), bell(P.C6, 1.2, .2, STONE), bell(P.G6, .9, .08, STONE)], [0, .12, .4, .46])],
  dodge: [.34, .05, noise(.2, 'bp', 900, 1.3, 1, .05, 3600)],
  block: [.4, .12, nMix([bell(620, .3, .4), bell(1490, .16, .14, STONE), wood(260, .08, .4)], [0, 0, 0])],
  coin: [.42, .1, nMix([coin(2350, .24), coin(2790, .3), coin(2490, .16)], [0, .055, .12])],
  bag_in: [.42, .14, nMix([noise(.12, 'lp', 900, .8, .8, .01, 300), wood(410, .08, .3), bell(P.E6, .5, .12, STONE)], [0, .02, .05])],
  merchant: [.55, .3, nMix([coin(P.A6, .14), coin(P.G6, .14), coin(P.A6, .1), seq([P.A4, P.C5, P.D5, P.G5, P.E5], .12, 1, .24)], [0, .16, .3, .38])],
  run_win: [.55, .36, nMix([drum(110, 48, .7, .8), drum(110, 48, .7, .6), drum(110, 46, .9, .95), seq([P.C5, P.D5, P.E5, P.G5, P.A5, P.C6], .1, 1.5, .24), flute(P.G5, .55, .16), flute(P.C6, 1.7, .2), bell(P.C4, 2.6, .34), bell(P.C5, 2.2, .18), bell(P.G5, 2, .08, STONE)], [0, .28, .62, .62, .7, 1.25, .62, 1.22, 1.24])],
  run_lose: [.6, .36, nMix([drum(80, 36, 1.1, .8), bell(P.C4 / 2, 2.8, .4), flute(P.E5, .6, .16), flute(P.D5, .6, .15), flute(P.A4, 1.6, .18), pluck(P.A4 / 2, 1.8, .26)], [0, 0, .4, 1, 1.6, 1.6])],
  // phá cảnh ở 0,76 s (peak trong realm_reveal.gd)
  summon_nguyen_anh: [.5, .4, nMix([noise(.8, 'bp', 320, .9, .7, .7, 2400), drum(90, 38, 1.1, .95), drum(90, 38, .8, .45), bell(P.C4 / 2, 2.1, .42), bell(P.C4, 2, .26), seq([P.C5, P.E5, P.G5, P.A5, P.C6, P.E6], .06, 1.1, .22), flute(P.G5, .35, .13), flute(P.C6, 1.2, .18), bell(P.C6, 1.5, .12, STONE), bell(P.G6, 1.3, .06, STONE)], [0, .76, 1.12, .76, .78, .82, .92, 1.2, 1.2, 1.3])],
  // độ kiếp: cảnh báo, sét giáng, thành công, thất bại (kiep_fx.gd)
  kiep_warn: [.36, .2, nMix([noise(.7, 'bp', 420, 1.2, .8, .5, 1500), drum(70, 52, .6, .35)], [0, .1])],
  kiep_bolt: [.62, .3, nMix([noise(.09, 'bp', 4200, .8, 1.2, .001, 900), noise(.7, 'lp', 900, .8, 1.1, .004, 120), drum(120, 34, .9, .95)], [0, .02, .02])],
  kiep_win: [.56, .38, nMix([drum(100, 44, .8, .7), bell(P.C4, 2.2, .3), seq([P.G4, P.C5, P.E5, P.G5, P.C6], .08, 1.2, .24), flute(P.G5, 1.1, .16), bell(P.C6, 1.6, .14, STONE)], [0, 0, .06, .4, .46])],
  kiep_fail: [.56, .34, nMix([noise(.1, 'bp', 3000, .8, 1, .001, 600), drum(84, 32, 1.1, .9), bell(P.C4 / 2, 2, .36), flute(P.D5, .5, .14), flute(P.A4, 1.1, .16)], [0, 0, .04, .3, .75])],
} };`)();
Math.random = random;
const wavOf = s => {
  const out = Buffer.alloc(44 + s.length * 2);
  out.write('RIFF'); out.writeUInt32LE(out.length - 8, 4); out.write('WAVEfmt ', 8);
  out.writeUInt32LE(16, 16); out.writeUInt16LE(1, 20); out.writeUInt16LE(1, 22);
  out.writeUInt32LE(SR, 24); out.writeUInt32LE(SR * 2, 28); out.writeUInt16LE(2, 32); out.writeUInt16LE(16, 34);
  out.write('data', 36); out.writeUInt32LE(s.length * 2, 40);
  s.forEach((v, i) => out.writeInt16LE(Math.round(v * 32767), 44 + i * 2));
  return out;
};
const demo = [];
const rows = [];
for (const [key, [target, wet, dry]] of Object.entries(sounds)) {
  const data = new Float64Array(dry.length + Math.round((wet > .2 ? .35 : .1) * SR));
  dry.forEach((v, i) => { data[i] += v; });
  for (const [delay, gain] of wet > .2 ? [[.061, .5], [.113, .34], [.179, .22], [.263, .14], [.341, .09]] : [[.031, .5], [.061, .3], [.093, .16]])
    dry.forEach((v, i) => { data[i + Math.round(delay * SR)] += v * gain * wet; });
  let prev = 0, hp = 0, peak = 0;
  for (let i = 0; i < data.length; i++) { // bỏ DC và hạ âm
    const x = data[i]; hp = .9965 * (hp + x - prev); prev = x; data[i] = Math.tanh(hp * 1.3); peak = Math.max(peak, Math.abs(data[i]));
  }
  const s = Array.from(data, (v, i) => v * target / peak * Math.min(1, i / (SR * .001), (data.length - 1 - i) / (SR * .04)));
  if (!(peak > .01) || s.some(v => !Number.isFinite(v) || Math.abs(v) > 1)) throw new Error('Mẫu âm không hợp lệ: ' + key);
  writeFileSync(new URL('godot/assets/sfx/' + key + '.wav', root), wavOf(s));
  for (const v of s) demo.push(v);
  for (let i = 0; i < SR * .5; i++) demo.push(0);
  rows.push('| `' + key + '.wav` | ' + (s.length / SR).toFixed(2) + ' s |');
}
mkdirSync(new URL('output/', root), { recursive: true });
writeFileSync(new URL('output/extra-preview.wav', root), wavOf(demo));
console.log(rows.join('\n'));
