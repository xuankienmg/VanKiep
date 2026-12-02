// Xuất hiệu ứng triệu hồi (pixelfx arcane/magic-circle-cast, MIT) thành 5 sprite sheet theo linh căn cho Godot.
// Dùng (từ thư mục gốc dự án): node tools/export_summon_fx.mjs <thư mục repo pixelfx>
// Kết quả: godot/assets/fx/summon_<hành>.png + .json (Aseprite-style, meta.pixelfx có fps, frames, frameSize, pivot, columns)
import { execFileSync } from "node:child_process";
import { copyFileSync, mkdirSync, mkdtempSync, existsSync, readFileSync, writeFileSync, rmSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { join, resolve } from "node:path";
import { tmpdir } from "node:os";

const pfx = process.argv[2] ? resolve(process.argv[2]) : "";
if (!pfx || !existsSync(join(pfx, "tools", "render.mjs"))) {
  console.error("usage: node tools/export_summon_fx.mjs <pixelfx repo dir>");
  process.exit(1);
}
const out = fileURLToPath(new URL("../godot/assets/fx/", import.meta.url));
mkdirSync(out, { recursive: true });

// Dải màu tối → sáng (8 màu như PAL.arcane gốc), theo màu linh căn trong data.gd (EL_COLOR).
const PAL = {
  kim: ["#1a1206", "#3a2a0c", "#6a4c12", "#a8781e", "#d9a23c", "#ffd77a", "#fff4c8", "#ffffff"],
  moc: ["#06140a", "#0c2e16", "#175a2a", "#2a8a48", "#3fa772", "#8fe0a8", "#d8ffe4", "#ffffff"],
  thuy: ["#06101e", "#0c2240", "#164a80", "#2a72c0", "#4aa3e8", "#8fd0ff", "#d8f0ff", "#ffffff"],
  hoa: ["#1e0606", "#40100c", "#7a1a10", "#c0381a", "#e8574a", "#ff9a6a", "#ffe0c8", "#ffffff"],
  tho: ["#140c06", "#2e1c0c", "#5a3818", "#8a5a2a", "#c08a52", "#e8c08a", "#fff0d8", "#ffffff"],
};

for (const [key, palette] of Object.entries(PAL)) {
  const tmp = mkdtempSync(join(tmpdir(), "pfx-"));
  try {
  execFileSync(process.execPath, [
    join(pfx, "tools", "render.mjs"), "arcane/magic-circle-cast",
    "--sheet", "--no-actor", "--out", tmp, "--opts", JSON.stringify({ palette }),
  ], { cwd: pfx, stdio: "inherit" });
  const dir = join(tmp, "arcane", "magic-circle-cast");
  copyFileSync(join(dir, "magic-circle-cast.png"), join(out, `summon_${key}.png`));
  copyFileSync(join(dir, "magic-circle-cast.json"), join(out, `summon_${key}.json`));
  } finally {
    rmSync(tmp, { recursive: true, force: true });
  }
}

// Giấy phép MIT + ghi công (pixelfx của Patch; sim.js chuyển thể từ Sprite Fusion — Hugo Duprez)
const lic = readFileSync(join(pfx, "LICENSE"), "utf8") + "\n\n" + readFileSync(join(pfx, "NOTICE.md"), "utf8");
writeFileSync(join(out, "LICENSE-pixelfx.txt"),
  "Hiệu ứng triệu hồi trong thư mục này xuất từ pixelfx (https://github.com/patch-gg/pixelfx), effect arcane/magic-circle-cast, tô lại màu.\n\n" + lic);
console.log("ok →", out);
