# Marp Markdown Syntax Reference

Quick reference for authoring slides in this project's Marp-based pipeline.

## Frontmatter

Every deck starts with YAML frontmatter:

```yaml
---
marp: true
theme: minimal-dark
paginate: false
title: Optional document title
---
```

| Field      | Required | Description                                      |
|------------|----------|--------------------------------------------------|
| `marp`     | yes      | Must be `true` to enable Marp processing         |
| `theme`    | yes      | Name from `themes/` or `themes/generated/`       |
| `paginate` | no       | Set `true` to show slide numbers (default false)  |
| `title`    | no       | HTML `<title>` for the output document           |

## Slide Separators

Horizontal rules (`---`) delimit slides. The first slide begins after the closing frontmatter `---`.

```markdown
Slide 1 content

---

Slide 2 content
```

## Local Directives (`_class`)

Set the slide type with an HTML comment at the top of each slide:

```markdown
<!-- _class: content -->
```

Available types: `title`, `content`, `stat`, `quote`, `comparison`, `architecture`, `diagram`, `image`, `code`, `thankyou`. See `references/slide-types.md`.

## Accent Words

Wrap a word in `_underscores_` to render it in the theme's accent color with italic styling. Marp renders `_word_` as `<em>`, and `_base.css` styles `em` with `color: var(--accent)`.

```markdown
# Building _Resilient_ Systems
```

## Speaker Notes

Add notes visible only in presenter view:

```markdown
<!-- notes: Key point to emphasize during delivery -->
```

The build pipeline's post-processor extracts these into `data-notes` attributes on each `<section>`.

## Images

Local images (relative paths) are automatically inlined as base64 by the post-processor:

```markdown
![](photo.png)
![Dashboard](screenshots/grafana.png)
```

Remote URLs work directly:

```markdown
![](https://example.com/diagram.svg)
```

## Code Blocks

Fenced code blocks with a language identifier get Prism.js syntax highlighting:

````markdown
```go
func main() {
    fmt.Println("hello")
}
```
````

## Mermaid Diagrams

Mermaid blocks are preprocessed into SVG images before Marp compilation:

````markdown
```mermaid
graph LR
    A[Client] --> B[Gateway] --> C[Service]
```
````

The `scripts/mermaid-preprocess.sh` step handles the conversion.

Keep Mermaid diagrams compact. If a diagram becomes too wide, too dense, or
starts to look like a class diagram or relationship map, prefer the
`architecture` slide type instead of forcing the SVG to fit the slide.

## Inline HTML

Raw HTML is supported in slides (`--html` flag is enabled by the build pipeline). Used for structural elements like `.compare`, `.arch-flow`, `.media-container`, etc.

```markdown
<div class="tags">
  <span class="tag">topic</span>
  <span class="tag accent">highlighted</span>
</div>
```

## Shared HTML Components

| Class             | Purpose                                     |
|-------------------|---------------------------------------------|
| `.slide-label`    | Uppercase label above slide content         |
| `.breadcrumb`     | Navigation path (title slides)              |
| `.tags` / `.tag`  | Pill-shaped topic tags (`.accent` variant)  |
| `.attribution`    | Author/source line, auto-pushed to bottom   |
| `.source`         | Italic source citation, auto-pushed to bottom |
| `.logo-footer`    | Container for closing-slide logos           |
