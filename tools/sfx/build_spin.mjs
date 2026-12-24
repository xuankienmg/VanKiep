// Tiếng quay bàn chiêu mộ (bóng vỡ): trích DSP từ design/demo-quay-bong-bong.html, xuất godot/assets/sfx/spin_*.wav
// Chạy: node tools/sfx/build_spin.mjs
import { readFileSync, writeFileSync } from 'fs';
const root = new URL('../../', import.meta.url);
const html = readFileSync(new URL('design/demo-quay-bong-bong.html', root), 'utf8');
const dsp = html.match(/\/\/ ===== DSP bong bóng[\s\S]*?\/\/ ===== Hết DSP bong bóng/)[0];
const { SETS, SR } = new Function('TAU', dsp + '\nreturn { SETS, SR };')(Math.PI * 2);
const s = SETS.poc;
// Đỉnh biên độ ngang các tiếng bàn quay cũ (thẻ tre 0,20 · chốt 0,31)
const files = [...s.tick.map((b, i) => ['spin_pop_' + i, b, 0.22]), ...s.latch.slice(0, 8).map((b, i) => ['spin_latch_' + i, b, 0.33]),
  ['spin_lock', s.lock, 0.42], ['spin_win', s.win, 0.52], ['spin_win_chan', s.winChan, 0.62], ['spin_win_kieu', s.winKieu, 0.75]];
for (const [name, data, target] of files) {
  const peak = data.reduce((m, x) => Math.max(m, Math.abs(x)), 0), out = Buffer.alloc(44 + data.length * 2);
  out.write('RIFF'); out.writeUInt32LE(out.length - 8, 4); out.write('WAVEfmt ', 8);
  out.writeUInt32LE(16, 16); out.writeUInt16LE(1, 20); out.writeUInt16LE(1, 22);
  out.writeUInt32LE(SR, 24); out.writeUInt32LE(SR * 2, 28); out.writeUInt16LE(2, 32); out.writeUInt16LE(16, 34);
  out.write('data', 36); out.writeUInt32LE(data.length * 2, 40);
  data.forEach((x, i) => out.writeInt16LE(Math.round(x / peak * target * 32767), 44 + i * 2));
  writeFileSync(new URL(`godot/assets/sfx/${name}.wav`, root), out);
  console.log(name, (data.length / SR).toFixed(2) + ' s');
}
