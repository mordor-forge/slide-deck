# Theme System Reference

## Architecture

The theme system uses a two-layer approach:

- **`themes/_base.css`** -- Structural layout for all 10 slide types. Defines flex layouts, spacing, typography scale, and component styles. References CSS custom properties but never sets values. Not a standalone Marp theme (no `@theme` comment).
- **`themes/<name>.css`** -- Visual theme. Declares `/* @theme <name> */`, imports `_base.css`, sets all 14 custom properties. This is what the frontmatter `theme:` field references.

## CSS Custom Properties

Every theme must define all 14 properties on `section`:

| Property           | Description                        | Example (minimal-dark)          |
|--------------------|------------------------------------|---------------------------------|
| `--bg-primary`     | Slide background                   | `#0a0a0a`                       |
| `--bg-secondary`   | Card/panel backgrounds             | `#1a1a1a`                       |
| `--bg-surface`     | Code block / elevated surfaces     | `#252525`                       |
| `--text-primary`   | Headings, strong text              | `#f0f0f0`                       |
| `--text-secondary` | Body text, list items              | `#a0a0a0`                       |
| `--text-muted`     | Captions, sources, breadcrumbs     | `#666666`                       |
| `--accent`         | Accent color (links, `em`, tags)   | `#3b82f6`                       |
| `--accent-light`   | Hover state for accent             | `#60a5fa`                       |
| `--accent-dark`    | Darker accent variant              | `#2563eb`                       |
| `--font-heading`   | Font stack for h1/h2/h3            | `'Inter', sans-serif`           |
| `--font-body`      | Font stack for body text           | `'Inter', sans-serif`           |
| `--font-mono`      | Font stack for code                | `'JetBrains Mono', monospace`   |
| `--border-subtle`  | Panel/card borders                 | `#333333`                       |
| `--border-accent`  | Highlighted element borders        | `var(--accent)`                 |

## Creating a Shipped Theme

Place in `themes/`, import `_base.css`, declare `@theme`:

```css
/* @theme my-theme */
@import url('./_base.css');
@import url('https://fonts.googleapis.com/css2?family=...');

section {
  --bg-primary: #ffffff;
  --bg-secondary: #f5f5f5;
  --bg-surface: #eeeeee;
  --text-primary: #1a1a1a;
  --text-secondary: #555555;
  --text-muted: #999999;
  --accent: #e53e3e;
  --accent-light: #fc8181;
  --accent-dark: #c53030;
  --font-heading: 'Inter', sans-serif;
  --font-body: 'Inter', sans-serif;
  --font-mono: 'JetBrains Mono', monospace;
  --border-subtle: #e2e2e2;
  --border-accent: var(--accent);
}
```

The `/* @theme name */` comment is required -- Marp uses it to register the theme.

## Creating a Dynamic/Generated Theme

Generated themes live in `themes/generated/` (created at build time by the skill). Same format, but the import path goes up one level:

```css
/* @theme generated-theme */
@import url('../_base.css');

section {
  /* ... all 14 properties ... */
}
```

The build script ensures `themes/generated/` exists before compilation and passes both `themes/` and `themes/generated/` to Marp's `--theme-set`.

## Brand Overlay System

Brand overlays inject logos into the HTML output during post-processing. They do not modify the CSS theme.

### Directory Structure

```
themes/overlays/<theme-name>/logos.mjs
```

The overlay directory name must match the theme name exactly (the value from `data-theme` in the rendered HTML).

### logos.mjs Export Format

The module exports two functions that return SVG markup strings:

```js
export function titleLogo() {
  // Injected before .breadcrumb on title slides
  return '<svg ...>...</svg>';
}

export function closingLogo() {
  // Injected inside .logo-footer on thankyou slides
  return '<svg ...>...</svg>';
}
```

Either function may return `null` or an empty string to skip injection. The post-processor (`scripts/post-process.mjs`) dynamically imports the module based on the detected theme name.
