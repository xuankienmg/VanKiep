# ImageGen — lớp idle 2026-12-05

Dùng công cụ ImageGen tích hợp, `transparent_background: true`, mỗi lần tham chiếu trực tiếp ảnh chibi gốc. Sáu prompt dưới đây là nội dung đã gửi. Không vẽ lại từng khung.

## 1. Kiếm tu — thân

Edit target original 256x256 Kiếm tu sprite. Produce ONLY body layer on same square canvas at precisely original relative coordinates. Preserve face, pose, hands, bun crown, bangs, clothing, feet and exact original illustration identity colors lighting. REMOVE long flowing black ponytail and both long hair ribbons streaming left; keep bun and bangs. Inpaint shoulder nape back and robe behind removed hair. REMOVE floating sword tassel and all gold qi at right. Do not remove sleeve or robe. No shadow no text. True transparent exterior. This is surgical puppet layer extraction and hidden surface completion, NOT redesign. Match original silhouette and feet placement precisely.

## 2. Kiếm tu — tóc

Extract ONLY long flowing black ponytail and the two grey ivory hair silk ribbons streaming LEFT from the bun of this exact sprite. Remove all body face bun crown robe sword qi. Keep original square canvas relative position: hair root near (118,43) on 256 square, streaming down-left to (27,130). Faithfully preserve exact original hair silhouette strands colors and ribbons. Complete hidden root with 6 pixels overlap under bun. True transparent background, no shadow no text. Puppet layer, not a hairstyle redesign. Entire canvas stays same relative framing as original.

## 3. Yêu lang — thân

Surgical puppet layer edit of this LEFT-facing wolf. Output ONLY original wolf body with entire curled bushy tail on RIGHT removed; inpaint complete rounded hindquarter and hip underneath removed tail, matching original fur and light. Preserve head neck mane necklace every leg paw pose colors markings exactly. No redesign, no recentering, use original square relative framing. Feet remain in exact original locations. True transparent outside, no ground shadow, no text. Do not separate head.

## 4. Yêu lang — đuôi

Extract ONLY bushy curled tail at RIGHT of this LEFT-facing wolf. Preserve exact charcoal ivory fur strand silhouette and curled shape in original image, no redesign. Remove wolf body head legs mane jewelry. Complete root extending 6 px under hip. Same square relative framing as original 192x192 sprite: tail occupies approximately x126..184 y54..136 with root near (140,128). Transparent background no shadow no text. Output only tail puppet layer.

## 5. Kiếm tu — kiếm

Extract ONLY floating vertical jian sword and its small dark tassel at right of original sprite; REMOVE all golden spiralling qi rings completely. Preserve original sword exact hilt blade gold fittings tassel proportions palette. Keep original relative square canvas framing at x190..226 y42..150 on 256x256. Everything else transparent, no character no glow no rings no shadow no text. Isolated puppet sword layer.

## 6. Kiếm tu — khí

Extract ONLY thin muted antique GOLD QI SPIRAL winding around floating sword at right in reference. No sword, no tassel, no character, no other objects. Same hand painted delicate gold stroke palette with small bright glints, three narrow elliptical loops forming vertical helix. This is phase 0 degrees of looping qi. Transparent background no shadow no text. Keep relative shape/proportions of reference gold spiral spanning x196..233 y60..126 on 256 square. Not a solid ring, airy fine calligraphic spiral.

## Hậu xử lý

ImageGen sinh ảnh 1280×1280, đã có alpha thật. Script .NET tạm ngoài `godot/` cắt theo alpha, thu nhỏ và đặt vào canvas gốc; alpha < 8 được đưa về 0. Thân dùng pixel gốc, chỉ chèn vùng ImageGen vẽ bù gáy/hông. Tóc và kiếm dùng ảnh ImageGen đã căn lại. Đuôi dùng pixel gốc để giữ đúng nét, chèn phần gốc ImageGen vào dưới hông. Không dùng toàn bộ thân ImageGen vì mặt và hoạ tiết có sai khác. Không tạo ảnh bằng hình học thay cho ImageGen.

Bốn `qi_*` cùng lấy từ một bản khí ImageGen, xoay quanh [213,93] lần lượt −5°, 0°, +5°, 0°, alpha nhân 0,88 / 1 / 0,94 / 0,80. Chuỗi 0→1→2→3→0 thay đổi nhẹ, tránh bốn bản sinh riêng bị lệch nét. Mỗi bản được giữ 3 khung.

Ảnh thô còn tại `C:/Users/Lenovo/.codex/generated_images/01a246c9-6a1b-73a2-969f-ddaa829a0f09/`, lần lượt: `exec-c67c2df9-7278-4837-ae0d-5f128b613a24.png`, `exec-fc5e3ed3-6351-444c-9ff5-c043cd8fc3c2.png`, `exec-236c9e5b-e7a9-4a47-a943-fd9a9b598cc4.png`, `exec-fe80a795-ecde-48ea-bbd6-5feff439661c.png`, `exec-538e2d2c-2488-440c-a8a7-166b34d5e6b8.png`, `exec-5b5cb40d-7135-4dcd-a410-70d4bc6fae93.png`. Các lớp dùng trong dự án đã lưu trong `tools/anim/`, không phụ thuộc đường dẫn ảnh thô.
