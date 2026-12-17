// node tools/sfx/build_summon.mjs
import { readFileSync, writeFileSync } from 'node:fs';
const root = new URL('../../', import.meta.url);
const html = readFileSync(new URL('design/sfx-demo.html', root), 'utf8');
const dsp = html.slice(html.indexOf('// ================= DSP chung'), html.indexOf('// ================= Phát'));
let seed = 20261205;
const random = Math.random;
Math.random = () => { seed = (Math.imul(seed, 1664525) + 1013904223) >>> 0; return seed / 4294967296; };
const { SR, sounds } = new Function(dsp + `
return { SR, sounds: {
 seal: nMix([wood(560,.085,.35),bell(P.G4,.58,.18,STONE),bell(P.D5,.5,.08)], [0,.008,.045]),
 ...Object.fromEntries([975,1130,890,1050].map((f,i)=>["bamboo_"+i,
   nMix([wood(f,.046,.32),wood(f*1.56,.028,.12)],[0,.009+i*.002])])),
 latch: nMix([wood(485,.09,.32),wood(780,.05,.2)], [0,.022]),
 lock: nMix([wood(325,.13,.4),drum(175,91,.27,.32),wood(645,.08,.22)],[0,.003,.035]),
 win: nMix([pluck(P.C5,.76,.35),bell(P.C6,.58,.08,STONE)], [0,.018]),
 wind: noise(.56,"bp",1450,.9,.25,.045,380),
 triad: nMix([drum(162,64,.85,.48),bell(196,1.5,.15),noise(.94,"bp",480,.8,.22,.11,2400),pluck(P.G5,.82,.19)],[0,.035,0,.15]),
 gather: noise(.69,"bp",380,1.4,.36,.48,2150,.8),
 q0: bell(P.G5,.42,.19,STONE),
 q1: nMix([pluck(P.G5,.55,.3),pluck(P.C6,.76,.23)],[0,.105]),
 q2: nMix([bell(P.C5,1.42,.19),...[P.E5,P.G5,P.A5,P.C6].map(f=>pluck(f,.85,.18))],[0,.012,.061,.104,.145]),
 q3: nMix([drum(190,65,.95,.42),noise(.56,"bp",3600,3,.17,.008,1400),bell(P.G5,1.64,.14,STONE),
   ...[P.C4,P.G4,P.E5,P.C6].map(f=>pluck(f,1.36,.21))],[0,.012,.03,0,.036,.069,.092]),
 // The reveal lands at 1.07 s (0.36 s in quick mode). Keep the tuning at both speeds.
 moon: nMix([noise(1.26,"bp",480,1.7,.12,.73,2100),bell(P.E6,.85,.07,STONE),
   flute(P.A4,.44,.105),flute(P.C5,.34,.095),flute(P.D5,.67,.085),
   ...[P.E5,P.G5,P.A5].map(f=>pluck(f,.88,.17)),bell(P.E6,1.29,.11,STONE)],
   [0,.05,.13,.52,.82,1.07,1.16,1.26,1.32]),
 moon_fast: nMix([flute(P.A4,.3,.11),flute(P.D5,.39,.09),pluck(P.E5,.57,.19),
   bell(P.A5,.7,.12,STONE)],[0,.21,.36,.45]),
 eclipse: nMix([gong(98,1.3,.16),drum(138,65,.5,.26),drum(178,84,.39,.23),
   noise(.88,"bp",290,1.2,.22,.65,2900),drum(208,59,1.12,.48),gong(130.815,1.92,.22),
   bell(P.G5,1.6,.1,STONE),...[P.C4,P.G4,P.C5,P.E5,P.G5,P.C6].map(f=>pluck(f,1.2,.18))],
   [0,.15,.55,.12,1.07,1.07,1.1,1.08,1.12,1.17,1.24,1.34,1.47]),
 eclipse_fast: nMix([drum(128,69,.31,.24),noise(.36,"bp",390,1.5,.14,.27,2700),
   drum(205,60,.57,.41),gong(130.815,.95,.21),pluck(P.G4,.56,.21),bell(P.C6,.7,.095,STONE)],
   [0,0,.36,.36,.42,.49]),
 // Ascension: the lotus opens at 0.55 s, the golden core locks at 0.76 s.
 truc_co: nMix([noise(.72,"bp",460,1.3,.14,.49,2450),flute(P.D5,.48,.09),
   ...[P.G4,P.C5,P.D5,P.G5].map(f=>pluck(f,.83,.2)),bell(P.D6,1.12,.11,STONE)],
   [0,.08,.31,.42,.49,.55,.55]),
 ket_dan: nMix([gong(110,.87,.14),noise(.8,"bp",320,1.5,.17,.64,1900),
   drum(176,68,.7,.38),gong(146.83,1.34,.19),bell(P.A5,1.22,.1,STONE),
   ...[P.D4,P.A4,P.D5,P.A5].map(f=>pluck(f,.92,.18))],
   [0,0,.76,.76,.77,.76,.82,.91,1.04])
} }; `)();
Math.random = random;
for (const [name, dry] of Object.entries(sounds)) {
  if (process.argv.includes('--realm-only') && !['truc_co','ket_dan'].includes(name)) continue;
  if (process.argv.includes('--sky-only') && !/^(moon|eclipse)/.test(name)) continue;
  const key = 'summon_' + name;
  const wet = !/^(bamboo|lock|latch|wind|gather)/.test(name);
  const data = new Float64Array(dry.length + (wet ? Math.round(.18 * SR) : 0));
  for (let i = 0; i < dry.length; i++) {
    data[i] += dry[i];
    if (wet) for (const [delay, gain] of [[.061, .13], [.113, .08], [.173, .04]]) data[i + Math.round(delay * SR)] += dry[i] * gain;
  }
  let peak = 0;
  // Loại DC và hạ âm trầm để tiếng ngọc không ù.
  let prev = 0, hp = 0;
  for (let i = 0; i < data.length; i++) { const x = data[i]; hp = .9957 * (hp + x - prev); prev = x; data[i] = hp; peak = Math.max(peak, Math.abs(hp)); }
  const target = name.startsWith('bamboo') ? .20 :
    ({latch:.31, lock:.52, wind:.19, gather:.16, seal:.48, q0:.36, q1:.45, q2:.55, q3:.7, triad:.6}[name] ?? .62);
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
  console.log(key, duration);
}
