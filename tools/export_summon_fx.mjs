// Xuất hiệu ứng triệu hồi (pixelfx arcane/magic-circle-cast, MIT) thành 5 sprite sheet theo linh căn cho Godot.
// Dùng (từ thư mục gốc dự án): node tools/export_summon_fx.mjs <thư mục repo pixelfx>
// Kết quả: godot/assets/fx/summon_<hành>.png + .json (Aseprite-style, meta.pixelfx có fps, frames, frameSize, pivot, columns)
import { execFileSync } from "node:child_process";
import { copyFileSync, mkdirSync, mkdtempSync, existsSync, readFileSync, writeFileSync, rmSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { join, resolve } from "node:path";
import { tmpdir } from "node:os";
import { PAL } from "./fx_palettes.mjs";

const pfx = process.argv[2] ? resolve(process.argv[2]) : "";
if (!pfx || !existsSync(join(pfx, "tools", "render.mjs"))) {
  console.error("usage: node tools/export_summon_fx.mjs <pixelfx repo dir>");
  process.exit(1);
}
const out = fileURLToPath(new URL("../godot/assets/fx/", import.meta.url));
mkdirSync(out, { recursive: true });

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
