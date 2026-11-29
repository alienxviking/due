// Rasterises public/icons/icon.svg into the PNG sizes the PWA manifest and iOS need.
// Run: node scripts/icons.mjs
import sharp from "sharp";
import { readFile } from "node:fs/promises";

const svg = await readFile("public/icons/icon.svg");
const out = [
  ["public/icons/due-192.png", 192],
  ["public/icons/due-512.png", 512],
  ["public/icons/due-apple-180.png", 180],
  ["src/app/icon.png", 64],
];
for (const [file, size] of out) {
  await sharp(svg, { density: 300 }).resize(size, size).png().toFile(file);
}
// Maskable: the artwork already sits inside Android's 80% safe zone, so the full icon works as is.
await sharp(svg, { density: 300 }).resize(512, 512).png().toFile("public/icons/due-maskable-512.png");
// Monochrome badge for the Android status bar.
await sharp(await readFile("public/icons/badge.svg"), { density: 300 }).resize(96, 96).png().toFile("public/icons/due-badge-96.png");
console.log("icons written");
