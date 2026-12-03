// Xuất hiệu ứng (pixelfx, MIT) thành sprite sheet theo linh căn cho Godot.
// Dùng (từ thư mục gốc dự án): node tools/export_skill_fx.mjs <thư mục repo pixelfx> [--config <file>] [--prefix <p>]
// Mặc định: --config tools/skill_fx_config.json --prefix skill. Đòn đánh: --config tools/attack_fx_config.json --prefix atk
// Kết quả: godot/assets/fx/<prefix>_<kind>_<hành>.png + .json (Aseprite-style, meta.pixelfx có fps, frames, frameSize, pivot, columns)
import { execFileSync } from "node:child_process";
import { copyFileSync, mkdirSync, mkdtempSync, existsSync, readFileSync, writeFileSync, rmSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { join, resolve } from "node:path";
import { tmpdir } from "node:os";
import { PAL } from "./fx_palettes.mjs";

const args = process.argv.slice(2);
function opt(name, def) {
  const i = args.indexOf(name);
  return i >= 0 && args[i + 1] ? args[i + 1] : def;
}
const pfx = args[0] && !args[0].startsWith("--") ? resolve(args[0]) : "";
const prefix = opt("--prefix", "skill");
const cfgArg = opt("--config", "");
const cfgPath = cfgArg ? resolve(cfgArg) : fileURLToPath(new URL("./skill_fx_config.json", import.meta.url));
if (!pfx || !existsSync(join(pfx, "tools", "render.mjs"))) {
  console.error("usage: node tools/export_skill_fx.mjs <pixelfx repo dir> [--config <file>] [--prefix <p>]");
  process.exit(1);
}
const out = fileURLToPath(new URL("../godot/assets/fx/", import.meta.url));
const cfg = JSON.parse(readFileSync(cfgPath, "utf8"));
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
      copyFileSync(join(dir, `${name}.png`), join(out, `${prefix}_${kind}_${key}.png`));
      copyFileSync(join(dir, `${name}.json`), join(out, `${prefix}_${kind}_${key}.json`));
    } finally {
      rmSync(tmp, { recursive: true, force: true });
    }
  }
}

// Giấy phép MIT + ghi công; liệt kê effect đã dùng. Giữ các dòng "- <tiền tố>_*" của bộ khác trong file cũ.
const licPath = join(out, "LICENSE-pixelfx.txt");
const old = existsSync(licPath) ? readFileSync(licPath, "utf8").replace(/\r\n/g, "\n") : "";
const lines = new Map([["summon", "arcane/magic-circle-cast"]]);
for (const m of old.matchAll(/^- (\w+)_\*: (.*)$/gm)) lines.set(m[1], m[2]);
lines.set(prefix, Object.values(cfg).join(", "));
const first = ["summon", "skill", "atk"];
const order = [...first, ...[...lines.keys()].filter((k) => !first.includes(k))];
const list = order.filter((k) => lines.has(k)).map((k) => `- ${k}_*: ${lines.get(k)}`).join("\n");
const lic = readFileSync(join(pfx, "LICENSE"), "utf8") + "\n\n" + readFileSync(join(pfx, "NOTICE.md"), "utf8");
writeFileSync(licPath,
  "Hiệu ứng trong thư mục này xuất từ pixelfx (https://github.com/patch-gg/pixelfx), tô lại màu theo linh căn.\n" +
  list + "\n\n" + lic);
console.log("ok →", out);
