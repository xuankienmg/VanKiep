// Xuất họa tiết giao diện "Trận đồ sơn thủy" từ mockup ra SVG cho Godot.
// Chạy từ thư mục gốc: node tools/export_ui_skin.mjs   (sửa hình thì sửa khối VE trong design/tran-do/nguon.html rồi chạy lại)
import { mkdirSync, readFileSync, writeFileSync } from 'node:fs';

const SRC = process.argv[2] ?? 'design/tran-do/nguon.html';
const OUT = process.argv[3] ?? 'godot/assets/ui/tran_do';
const K = 2; // xuất gấp đôi cỡ vẽ để nét khi cửa sổ lớn hơn 1440×810
const NAMES = { khung: 'khung', gam: 'vien_gam', mayo: 'may_nhat', ngan: 'vach_ngan', o: 'o_tui',
  phuon: 'phuon', phuonl: 'phuon_sang', tua: 'tua', vong: 'vong_khac', tran: 'tran_do' };

const html = readFileSync(SRC, 'utf8').replace(/\r\n/g, '\n');
const from = html.indexOf('{const sv='), to = html.indexOf('\nhud();', from);
const hill = html.match(/<svg id="hill"[^>]*>([\s\S]*?)<g id="net"[^>]*><\/g><\/svg>/);
if (from < 0 || to < 0 || !hill) throw new Error('Không tìm thấy khối VE hoặc #hill trong ' + SRC);

// chạy khối VE với document giả: hứng các biến CSS và đường vàng của dải núi
const vars = {}, net = {};
const doc = { documentElement: { style: { setProperty: (k, v) => { vars[k.slice(2)] = v; } } } };
new Function('document', '$', html.slice(from, to))(doc, () => net);

const save = (name, svg) => {
  const out = svg.replace(/viewBox="0 0 (\d+) (\d+)"( width="\d+" height="\d+")?/, (_, w, h) => `viewBox="0 0 ${w} ${h}" width="${w * K}" height="${h * K}"`);
  writeFileSync(`${OUT}/${name}.svg`, out + '\n');
  console.log(name, out.match(/width="(\d+)" height="(\d+)"/).slice(1).join('×'));
};
mkdirSync(OUT, { recursive: true });
for (const [key, name] of Object.entries(NAMES)) {
  if (!vars[key]) throw new Error('Thiếu họa tiết ' + key);
  save(name, decodeURIComponent(vars[key].match(/svg\+xml,(.*)"\)$/s)[1]));
}
save('nui_dock', `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1440 246" preserveAspectRatio="none">${hill[1]}<g fill="none" stroke="#e8c67a">${net.innerHTML}</g></svg>`);
// trục cuộn lụa: gradient CSS trong mockup, vẽ lại bằng SVG (hai đầu 22 px không kéo giãn)
save('truc_cuon', `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 96 18"><defs><linearGradient id="g" x1="0" y1="0" x2="0" y2="1"><stop stop-color="#2a120d"/><stop offset=".3" stop-color="#8c3a2a"/><stop offset=".42" stop-color="#b25a40"/><stop offset=".65" stop-color="#6b261b"/><stop offset="1" stop-color="#2a0f0b"/></linearGradient></defs><rect width="96" height="18" rx="4" fill="url(#g)"/>${[0, 78].map(x => `<rect x="${x}" width="18" height="18" rx="4" fill="#5d1f17"/><circle cx="${x + 9}" cy="9" r="6" fill="#a9843f"/><circle cx="${x + 9}" cy="9" r="2" fill="#ffe7a8"/>`).join('')}<path d="M18 0h4v18h-4zM74 0h4v18h-4z" fill="#d9b060"/></svg>`);
