import { defineConfig } from 'vitepress'

export default defineConfig({
  lang: 'vi-VN',
  title: 'Vận Kiếp Wiki',
  description: 'Cẩm nang Vận Kiếp — roguelite thủ thành tu tiên',
  base: '/VanKiep/',
  cleanUrls: true,
  lastUpdated: true,
  ignoreDeadLinks: true, // tạm: bỏ khi đủ trang
  head: [['link', { rel: 'icon', href: '/VanKiep/img/sects/kiem.png' }]],
  themeConfig: {
    logo: '/img/sects/kiem.png',
    nav: [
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
    search: { provider: 'local', options: { translations: {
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
