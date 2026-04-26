#!/usr/bin/env node
/**
 * post-process.mjs -- Post-process Marp HTML output.
 *
 * Transforms:
 *   1. Speaker notes extraction  (bespoke-marp-note -> data-notes on <section>)
 *   2. Local image base64 inlining
 *   3. Brand overlay logo injection
 *   4. Navigation JS injection
 *   5. Livereload script injection (conditional)
 *
 * Usage: node post-process.mjs <file.html> [--livereload]
 */

import { readFileSync, writeFileSync, existsSync } from "node:fs";
import { dirname, resolve, extname } from "node:path";
import { fileURLToPath } from "node:url";

const SKILL_ROOT = dirname(dirname(fileURLToPath(import.meta.url)));

// ---------------------------------------------------------------------------
// CLI
// ---------------------------------------------------------------------------

const args = process.argv.slice(2);
const htmlPath = args.find((a) => !a.startsWith("--"));
const livereload = args.includes("--livereload");

if (!htmlPath) {
  console.error("Usage: node post-process.mjs <file.html> [--livereload]");
  process.exit(1);
}

const resolvedPath = resolve(htmlPath);
const htmlDir = dirname(resolvedPath);

let html = readFileSync(resolvedPath, "utf-8");

// ---------------------------------------------------------------------------
// 1. Speaker notes extraction
// ---------------------------------------------------------------------------
// Marp renders notes as:
//   <div class="bespoke-marp-note" data-index="N" tabindex="0">
//     <p>notes: Note text here</p>
//   </div>
// These sit outside the SVG/section elements.  We need to:
//   a) Parse the note text for each slide index
//   b) Set data-notes="..." on the corresponding <section id="N+1">
//   c) Remove the bespoke-marp-note divs from the DOM

// Collect notes keyed by slide index (0-based)
const noteMap = new Map();
const noteBlockRe =
  /<div\s+class="bespoke-marp-note"\s+data-index="(\d+)"[^>]*>[\s\S]*?<\/div>/g;

let noteMatch;
while ((noteMatch = noteBlockRe.exec(html)) !== null) {
  const slideIdx = parseInt(noteMatch[1], 10);
  const block = noteMatch[0];

  // Extract plain text from inner HTML -- strip all tags, decode entities
  const innerText = block
    .replace(/<[^>]+>/g, "")
    .replace(/&amp;/g, "&")
    .replace(/&lt;/g, "<")
    .replace(/&gt;/g, ">")
    .replace(/&quot;/g, '"')
    .replace(/&#39;/g, "'")
    .trim();

  // Strip the "notes: " prefix that Marp preserves from the comment
  const cleaned = innerText.replace(/^notes:\s*/i, "").trim();
  if (cleaned) {
    noteMap.set(slideIdx, cleaned);
  }
}

// Remove the note divs from the HTML
html = html.replace(noteBlockRe, "");

// Inject data-notes onto every <section>.  Sections are identified by
// sequential id="1", id="2", ...  (1-based in Marp output).
// We iterate all sections and assign notes where available, empty string
// otherwise (so shell-nav.js always has the attribute to read).
html = html.replace(
  /<section\s+id="(\d+)"/g,
  (_match, idStr) => {
    const sectionId = parseInt(idStr, 10); // 1-based
    const slideIdx = sectionId - 1; // 0-based
    const noteText = noteMap.get(slideIdx) || "";
    // Escape for safe attribute embedding
    const escaped = noteText
      .replace(/&/g, "&amp;")
      .replace(/"/g, "&quot;")
      .replace(/</g, "&lt;")
      .replace(/>/g, "&gt;");
    return `<section data-notes="${escaped}" id="${idStr}"`;
  }
);

// ---------------------------------------------------------------------------
// 2. Local image base64 inlining
// ---------------------------------------------------------------------------

const MIME_TYPES = {
  ".png": "image/png",
  ".jpg": "image/jpeg",
  ".jpeg": "image/jpeg",
  ".gif": "image/gif",
  ".webp": "image/webp",
  ".svg": "image/svg+xml",
};

html = html.replace(
  /<img\s+([^>]*?)src="([^"]+)"([^>]*?)>/g,
  (full, before, src, after) => {
    // Skip non-local sources
    if (/^(https?:|data:|\/\/)/i.test(src)) return full;

    const ext = extname(src).toLowerCase();
    const mime = MIME_TYPES[ext];
    if (!mime) return full;

    const filePath = resolve(htmlDir, src);
    if (!existsSync(filePath)) return full; // skip missing files silently

    const data = readFileSync(filePath);
    const b64 = data.toString("base64");
    return `<img ${before}src="data:${mime};base64,${b64}"${after}>`;
  }
);

// ---------------------------------------------------------------------------
// 3. Brand overlay logo injection
// ---------------------------------------------------------------------------

// Detect theme from the first section's data-theme attribute
const themeMatch = html.match(/data-theme="([^"]+)"/);
const themeName = themeMatch ? themeMatch[1] : null;

if (themeName) {
  const overlayPath = resolve(
    SKILL_ROOT,
    "themes",
    "overlays",
    themeName,
    "logos.mjs"
  );

  if (existsSync(overlayPath)) {
    try {
      const logos = await import(overlayPath);

      if (typeof logos.titleLogo === "function") {
        const svg = logos.titleLogo();
        if (svg) {
          html = html.replace(
            /(<div\s+class="breadcrumb">)/g,
            `${svg}$1`
          );
        }
      }

      if (typeof logos.closingLogo === "function") {
        const svg = logos.closingLogo();
        if (svg) {
          html = html.replace(
            /(<div\s+class="logo-footer">)([\s\S]*?)(<\/div>)/g,
            `$1${svg}$2$3`
          );
        }
      }
    } catch {
      // Skip silently if import fails
    }
  }
}

// ---------------------------------------------------------------------------
// 4. Navigation JS injection
// ---------------------------------------------------------------------------

const navJsPath = resolve(SKILL_ROOT, "templates", "shell-nav.js");
if (existsSync(navJsPath)) {
  const navJs = readFileSync(navJsPath, "utf-8");
  html = html.replace("</body>", `<script>${navJs}</script>\n</body>`);
}

// ---------------------------------------------------------------------------
// 5. Livereload injection (conditional)
// ---------------------------------------------------------------------------

if (livereload) {
  const lrScript = `<script>
(function() {
  var lastModified = null;
  setInterval(function() {
    fetch(location.href, { method: "HEAD" })
      .then(function(r) {
        var lm = r.headers.get("last-modified");
        if (lastModified === null) {
          lastModified = lm;
        } else if (lm !== lastModified) {
          location.reload();
        }
      })
      .catch(function() {});
  }, 800);
})();
</script>`;

  html = html.replace("</body>", `${lrScript}\n</body>`);
}

// ---------------------------------------------------------------------------
// Write result
// ---------------------------------------------------------------------------

writeFileSync(resolvedPath, html);

const suffix = livereload ? " (livereload enabled)" : "";
console.log(`Post-processed: ${resolvedPath}${suffix}`);
