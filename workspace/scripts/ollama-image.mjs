#!/usr/bin/env node
/**
 * Generate an image via local Ollama (e.g. x/flux2-klein:4b-fp8 on macOS host).
 * Usage: node ollama-image.mjs "your prompt here"
 */
import fs from "node:fs";
import path from "node:path";

const prompt = process.argv.slice(2).join(" ").trim();
if (!prompt) {
  console.error("Usage: node ollama-image.mjs <prompt>");
  process.exit(1);
}

const baseUrl = process.env.OLLAMA_BASE_URL || "http://host.docker.internal:11434";
const model = process.env.OLLAMA_IMAGE_MODEL || "x/flux2-klein:4b-fp8";
const outDir = "/home/node/.openclaw/workspace/exports";
const outPath = path.join(outDir, `image-${Date.now()}.png`);

fs.mkdirSync(outDir, { recursive: true });

const res = await fetch(`${baseUrl}/api/generate`, {
  method: "POST",
  headers: { "Content-Type": "application/json" },
  body: JSON.stringify({ model, prompt, stream: false }),
});

if (!res.ok) {
  const text = await res.text();
  console.error(`Ollama error ${res.status}: ${text.slice(0, 500)}`);
  process.exit(1);
}

const data = await res.json();
const b64 = data.images?.[0] || data.image;
if (!b64) {
  console.error("No image in Ollama response. Is the image model pulled on the host?");
  console.error(JSON.stringify(data).slice(0, 500));
  process.exit(1);
}

fs.writeFileSync(outPath, Buffer.from(b64, "base64"));
console.log(outPath);
