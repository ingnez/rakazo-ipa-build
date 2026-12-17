// Build ordinary opaque PNGs alongside actool's asset catalog for signing tools
// that only read loose files. Use the Expo project's existing image pipeline.
const fs = require("node:fs");
const path = require("node:path");
const { createRequire } = require("node:module");
const project = createRequire(path.resolve("package.json"));
const sharp = createRequire(project.resolve("expo/package.json"))("sharp");

async function main() {
  const entries = JSON.parse(fs.readFileSync(0, "utf8"));
  for (const { source, file, size } of entries) {
    const input = sharp(source, { failOn: "error" });
    const { width, height } = await input.metadata();
    if (width !== height || width < size) throw new Error(`Unexpected source size for ${source}`);
    await input.resize(size, size).flatten({ background: "#faf9f6" }).removeAlpha().toColourspace("srgb").png().toFile(file);
    const result = sharp(file);
    const info = await result.metadata();
    if (info.format !== "png" || info.hasAlpha || info.width !== size || info.height !== size) {
      throw new Error(`Invalid icon at ${file}`);
    }
    const { channels } = await result.stats();
    if (!channels.some(c => c.max - c.min > 80)) throw new Error(`Blank icon at ${file}`);
  }
  console.log(`Verified ${entries.length} opaque home-screen icons`);
}
main().catch(error => { console.error(error); process.exitCode = 1; });
