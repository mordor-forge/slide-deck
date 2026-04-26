---
name: slide-deck
description: >
  Create slide presentations from natural language descriptions. Generates
  Markdown source, compiles via Marp CLI to self-contained HTML, PDF, or PPTX.
  Supports 10 slide types, 8+ themes (including Catppuccin), Mermaid diagrams,
  and on-demand Playwright screenshots for visual refinement. Use this skill
  when the user wants to create a slide deck, presentation, talk, pitch deck,
  or briefing of any kind.
---

# Slide Deck Skill

## Before You Begin

Read these reference files (relative to the skill root):

- `references/marp-syntax.md` — Marp Markdown directives, frontmatter, image syntax
- `references/slide-types.md` — all 10 slide types with example markup
- `references/theming.md` — theme CSS structure, accent colors, custom theme generation

### Preview Dependencies

Preview/serve mode has a few runtime requirements beyond Node/npm:

- `uv` — required for `scripts/build.sh deck.md --serve`
- `inotifywait` on Linux or `fswatch` on macOS — required for file watching in `--serve`

If `--serve` fails, check these first.

## What This Skill Produces

- **Primary**: `.md` source file + `.html` self-contained output (inlined CSS/JS/images)
- **Optional**: `.pdf` and/or `.pptx` exports (best-effort; some CSS features degrade)

Always deliver both the `.md` source and the `.html` build artifact.

## Available Themes

| Theme | Description |
|-------|-------------|
| `minimal-dark` | Black background, blue accent. **Default.** |
| `minimal-light` | White background, print-friendly. |
| `catppuccin-mocha` | Catppuccin Mocha (dark, rich). |
| `catppuccin-macchiato` | Catppuccin Macchiato (dark, muted). |
| `catppuccin-frappe` | Catppuccin Frappe (mid-tone). |
| `catppuccin-latte` | Catppuccin Latte (light). |
| `conference` | Bold, high-contrast, projector-optimized. |
| `redhat` | Red Hat branded (local logo overlay required). |

**Custom themes**: Write CSS to `themes/generated/<name>.css` following the structure
in `themes/_base.css`. Set the theme in the deck frontmatter to use it.

## Workflow

### Phase 1: Understand and Outline

1. Ask the user about: audience, length (number of slides), tone, preferred theme.
2. Draft an outline as a list of slide headlines — headlines alone should tell the story.
3. Get user approval before generating slides.

### Phase 2: Generate

1. Select the theme (default: `minimal-dark`).
2. Write the `.md` file with Marp frontmatter and slide content.
3. Build and preview (requires `uv` plus a file watcher):
   ```bash
   scripts/build.sh deck.md --serve
   ```

### Phase 3: Iterate

1. User reviews the live preview or a Playwright screenshot and gives feedback.
2. Edit the `.md` source to incorporate changes.
3. The `--serve` watcher auto-rebuilds on save.
4. Take Playwright screenshots if the user cannot view the preview directly.

### Phase 4: Export

```bash
scripts/build.sh deck.md --pdf --pptx
```

PDF and PPTX are best-effort — complex CSS (gradients, grid layouts) may degrade.

## Build Commands

| Command | What it does |
|---------|-------------|
| `scripts/build.sh deck.md` | Build HTML only |
| `scripts/build.sh deck.md --serve` | Build + HTTP server on :8080 with auto-rebuild (`uv` + file watcher required) |
| `scripts/build.sh deck.md --pdf` | Build HTML + PDF |
| `scripts/build.sh deck.md --pptx` | Build HTML + PPTX |
| `scripts/build.sh deck.md --pdf --pptx` | Build HTML + PDF + PPTX |

The build scripts resolve local CLI tools from the skill repo itself, so the
deck path can live anywhere on disk and the command does not depend on the
caller running it from the skill directory.

## Slide Types

Set the type on each slide with the `_class` directive:

```markdown
<!-- _class: typename -->
```

The 10 available types:

| Type | Purpose |
|------|---------|
| `title` | Opening slide with deck title and subtitle |
| `content` | Standard body slide with heading and bullets |
| `stat` | Single big number or metric with context |
| `quote` | Highlighted quotation with attribution |
| `comparison` | Two-column side-by-side layout |
| `architecture` | System diagram or architecture overview |
| `diagram` | Mermaid diagram (auto-rendered to SVG) |
| `image` | Full or prominent image with caption |
| `code` | Syntax-highlighted code block |
| `thankyou` | Closing slide with contact or call to action |

## Diagram Selection Guidance

Choose the slide type based on readability, not just source format:

- Prefer `architecture` for provider/component maps, interface relationships,
  hand-curated overviews, and class-diagram-like content with roughly 3-5 boxes.
- Use `diagram` when Mermaid's auto-layout is genuinely helpful, especially for
  compact flowcharts, sequence diagrams, and small state diagrams.
- Avoid large Mermaid class diagrams unless they are very small and clearly
  readable at slide scale; they tend to render too wide for a 16:9 deck.
- If a Mermaid render looks dense, wide, or visually fragile, rewrite the slide
  as `architecture`, `comparison`, or a normal `content` slide instead of
  forcing the SVG to fit.

## Accent Words

Wrap words in single underscores for accent styling:

```markdown
We need to _rethink_ our approach to _deployment_.
```

The accent color is defined by the active theme.

## Speaker Notes

Add notes below slide content using HTML comments:

```markdown
<!-- notes: Mention the Q3 deadline here. Keep this under 2 minutes. -->
```

Press **N** during presentation to toggle the notes overlay.

## Preview Controls

In the live HTML preview:

- Use **Left/Right arrows** to move between slides
- Use **h/l** or **j/k** as vim-style navigation aliases
- Use **N** to toggle the notes overlay

The underlying Marp runtime also supports its own presentation behaviors; the
custom overlay adds the vim-style shortcuts and the notes panel.

## Playwright Screenshots

Use for visual refinement when the user cannot see the live preview.

1. Navigate to `http://localhost:8080` (requires `--serve` to be running).
2. Take a screenshot of the current slide.
3. Assess layout, spacing, readability.
4. Edit the `.md` and let the watcher rebuild.
5. Screenshot again to confirm the fix.
6. Navigate slides with the keyboard (`ArrowLeft`/`ArrowRight` or `h/j/k/l`) as needed.

## Quality Checklist

Before delivering the final deck, verify:

- [ ] Every slide has a `<!-- _class: ... -->` directive
- [ ] Headlines read as a coherent story in sequence
- [ ] Theme is set via Marp frontmatter (`theme: <name>`)
- [ ] Both `.md` source and `.html` output are delivered
- [ ] Last slide uses the `thankyou` type
