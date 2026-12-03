// Xuất hiệu ứng bị động (pixelfx, MIT) thành sprite sheet theo linh căn cho Godot.
// Dùng (từ thư mục gốc dự án): node tools/export_skill_fx.mjs <thư mục repo pixelfx>
// Kết quả: godot/assets/fx/skill_<kind>_<hành>.png + .json (Aseprite-style, meta.pixelfx có fps, frames, frameSize, pivot, columns)
import { execFileSync } from "node:child_process";
import { copyFileSync, mkdirSync, mkdtempSync, existsSync, readFileSync, writeFileSync, rmSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { join, resolve } from "node:path";
import { tmpdir } from "node:os";
import { PAL } from "./fx_palettes.mjs";

const pfx = process.argv[2] ? resolve(process.argv[2]) : "";
if (!pfx || !existsSync(join(pfx, "tools", "render.mjs"))) {
  console.error("usage: node tools/export_skill_fx.mjs <pixelfx repo dir>");
  process.exit(1);
}
const out = fileURLToPath(new URL("../godot/assets/fx/", import.meta.url));
const cfg = JSON.parse(readFileSync(fileURLToPath(new URL("./skill_fx_config.json", import.meta.url)), "utf8"));
mkdirSync(out, { recursive: true });

for (const [kind, id] of Object.entries(cfg)) {
  const name = id.split("/")[1];
  for (const [key, palette] of Object.entries(PAL)) {
    const tmp = mkdtempSync(join(tmpdir(), "pfx-"));
    try {
      execFileSync(process.execPath, [
        join(pfx, "tools", "render.mjs"), id,
        "--sheet", "--no-actor", "--out", tmp, "--opts", JSON.stringify({ palette }),
      ], { cwd: pfx, stdio: "inherit" });
      const dir = join(tmp, id.split("/")[0], name);
      copyFileSync(join(dir, `${name}.png`), join(out, `skill_${kind}_${key}.png`));
      copyFileSync(join(dir, `${name}.json`), join(out, `skill_${kind}_${key}.json`));
    } finally {
      rmSync(tmp, { recursive: true, force: true });
    }
  }
}

// Giấy phép MIT + ghi công; liệt kê effect đã dùng (giữ nguyên phần của hiệu ứng triệu hồi).
const used = Object.values(cfg).join(", ");
const lic = readFileSync(join(pfx, "LICENSE"), "utf8") + "\n\n" + readFileSync(join(pfx, "NOTICE.md"), "utf8");
writeFileSync(join(out, "LICENSE-pixelfx.txt"),
  "Hiệu ứng trong thư mục này xuất từ pixelfx (https://github.com/patch-gg/pixelfx), tô lại màu theo linh căn.\n" +
  "- summon_*: arcane/magic-circle-cast\n- skill_*: " + used + "\n\n" + lic);
console.log("ok →", out);
