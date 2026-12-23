import { defineConfig } from 'vitepress'
import actives from '../data/actives.json'
import passives from '../data/passives.json'
import ults from '../data/ults.json'
import enemies from '../data/enemies.json'
import items from '../data/items.json'
import tree from '../data/skill_tree.json'

// Tìm kiếm cục bộ chỉ đánh chỉ mục văn xuôi markdown; dữ liệu nằm trong JSON nên
// nối thêm HTML sinh từ JSON (chỉ vào chỉ mục, không hiện trên trang).
const esc = (s: unknown) => String(s ?? '').replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;')
const anchor = (id: string) => String(id).replace(/\./g, '-')
const sec = (id: string, name: string, text: string) => `<h2 id="${esc(anchor(id))}">${esc(name)} <a class="header-anchor" href="#${esc(anchor(id))}">#</a></h2><p>${esc(text)}</p>`
const INDEX: Record<string, () => string> = {
  'tuyet-ky.md': () => actives.map((a: any) => sec(a.id, a.name, `${a.text.replace(/^CD [^·]*·\s*/, '')} · Hoá: ${a.hoa_name} — ${a.hoa_text}`)).join(''),
  'bi-dong.md': () => passives.map((p: any) => sec(p.id, p.name, p.text)).join(''),
  'than-thong.md': () => ults.map((u: any) => sec(u.id, u.name, u.desc)).join(''),
  'yeu-thu.md': () => enemies.map((e: any) => sec(e.id, e.name, `${e.desc} · ${e.role}`)).join(''),
  'phuong-thi.md': () => items.map((i: any) => sec(i.id, i.name, `${i.desc} · ${i.kind} · ${i.rarity}`)).join(''),
  'cay-truyen-thua.md': () => (tree as any).nodes.map((n: any) => sec(n.id, n.name, n.desc)).join(''),
}

export default defineConfig({
  lang: 'vi-VN',
  title: 'Cultivation Slots Wiki',
  description: 'Cẩm nang Cultivation Slots — roguelite thủ thành tu tiên',
  base: '/VanKiep/',
  cleanUrls: true,
  lastUpdated: true,
  head: [['link', { rel: 'icon', href: '/VanKiep/img/sects/kiem.png' }]],
  themeConfig: {
    logo: '/img/sects/kiem.png',
    nav: [
      { text: 'VFX', link: '/vfx' },
      { text: 'Cách chơi', link: '/cach-choi' },
      { text: 'Đệ tử', link: '/mon-phai' },
      { text: 'Yêu thú', link: '/yeu-thu' },
      { text: 'Phường Thị', link: '/phuong-thi' },
      { text: 'Truyền thừa', link: '/cay-truyen-thua' },
    ],
    sidebar: [
      { text: 'Nhập môn', items: [
        { text: 'Cách chơi', link: '/cach-choi' },
        { text: 'Ngũ hành', link: '/ngu-hanh' },
        { text: 'Thư viện VFX', link: '/vfx' },
      ] },
      { text: 'Đệ tử', items: [
        { text: 'Môn phái', link: '/mon-phai' },
        { text: 'Tuyệt kĩ', link: '/tuyet-ky' },
        { text: 'Bị động', link: '/bi-dong' },
        { text: 'Thần thông', link: '/than-thong' },
      ] },
      { text: 'Yêu thú', items: [
        { text: 'Yêu & Boss', link: '/yeu-thu' },
        { text: 'Các đợt', link: '/cac-dot' },
      ] },
      { text: 'Tài nguyên', items: [
        { text: 'Phường Thị', link: '/phuong-thi' },
        { text: 'Cây Truyền Thừa', link: '/cay-truyen-thua' },
      ] },
    ],
    socialLinks: [{ icon: 'github', link: 'https://github.com/xuankienmg/VanKiep' }],
    search: { provider: 'local', options: {
      _render(src: string, env: any, md: any) {
        const html = md.render(src, env)
        const extra = INDEX[env.relativePath]
        return extra ? html + extra() : html
      },
      translations: {
      button: { buttonText: 'Tìm kiếm', buttonAriaLabel: 'Tìm kiếm' },
      modal: { noResultsText: 'Không thấy kết quả cho', resetButtonTitle: 'Xoá', footer: { selectText: 'chọn', navigateText: 'di chuyển', closeText: 'đóng' } },
    } } },
    outline: { label: 'Trong trang' },
    docFooter: { prev: 'Trang trước', next: 'Trang sau' },
    lastUpdated: { text: 'Cập nhật' },
    darkModeSwitchLabel: 'Giao diện',
    sidebarMenuLabel: 'Mục lục',
    returnToTopLabel: 'Lên đầu trang',
    footer: { message: 'Số liệu xuất tự động từ mã nguồn game.' },
  },
})
