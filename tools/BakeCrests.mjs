// Compile local title art into compressed StringValues read by Banners.
// Node 22.15+ and Lune. Use --check to verify the pixels without modifying src/.
import { execFileSync } from "node:child_process";
import { mkdirSync, readFileSync, readdirSync, writeFileSync } from "node:fs";
import { constants, zstdCompressSync, zstdDecompressSync } from "node:zlib";

const target = "src/client/CrestArt/";
const check = process.argv.includes("--check");
const names = execFileSync("lune", ["run", "tools/RenderCrests.luau"], {
  encoding: "utf8",
}).trim().split(/\s+/).sort();
if (!check) mkdirSync(target, { recursive: true });
let total = 0;
for (const id of names) {
  if (!/^[a-zA-Z0-9]+$/.test(id)) throw new Error("Unexpected title ID");
  const raw = readFileSync("dist/crests/" + id + ".rgba");
  const path = target + id + ".txt";
  if (!check) {
    const packed = zstdCompressSync(raw, {
      params: { [constants.ZSTD_c_compressionLevel]: 13 },
    });
    writeFileSync(path, packed.toString("base64") + "\n");
  }
  const encoded = readFileSync(path, "utf8").trim();
  const restored = zstdDecompressSync(Buffer.from(encoded, "base64"));
  if (!restored.equals(raw)) throw new Error("Rebuild title art for " + id);
  total += encoded.length;
}
for (const entry of readdirSync(target)) {
  if (!entry.endsWith(".txt") || !names.includes(entry.slice(0, -4))) {
    throw new Error("Unexpected title file " + entry);
  }
}
console.log(names.length + " title images verified, " + total + " encoded bytes");
