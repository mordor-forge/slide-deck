# Slide Types Reference

Complete Markdown examples for all 10 slide types. Each example shows the `_class` directive and the full Markdown structure.

## title

Opening slide. Large heading with optional breadcrumb, tags, and attribution.

```markdown
<!-- _class: title -->

<div class="breadcrumb">Team / Project / Topic</div>
<div class="slide-label">Introduction</div>

# Main _Title_ Here

Subtitle or one-line description

<div class="tags">
  <span class="tag">topic</span>
  <span class="tag accent">highlighted</span>
  <span class="tag">another</span>
</div>

<div class="attribution">Author Name — Team — 2025</div>
```

- **Required:** `# heading`
- **Optional:** `.breadcrumb`, `.slide-label`, subtitle paragraph, `.tags`, `.attribution`

## content

General-purpose body slide with heading and bullet points.

```markdown
<!-- _class: content -->

<div class="slide-label">Section Name</div>

## Slide _Heading_

- First point about the topic
- Second point with more detail
- Third point for emphasis
- Fourth point wrapping up

<div class="source">Source: Reference Name, Year</div>
```

- **Required:** `## heading`, at least one content element (list, paragraph, etc.)
- **Optional:** `.slide-label`, `.source`

## stat

Centered large number with supporting context.

```markdown
<!-- _class: stat -->

<div class="slide-label">Category</div>

# <span class="big-number">42</span>

Description of what the number represents

<div class="source">Source: Study Name, Year</div>
```

- **Required:** `# <span class="big-number">N</span>`, description paragraph
- **Optional:** `.slide-label`, `.source`

## quote

Centered blockquote with attribution.

```markdown
<!-- _class: quote -->

> The quoted text goes here, with optional _accent_ words for emphasis.

<div class="attribution">Speaker Name, Title or Organization</div>
```

- **Required:** `> blockquote`
- **Optional:** `.attribution`

## comparison

Side-by-side columns with an optional "preferred" highlight.

```markdown
<!-- _class: comparison -->

## Comparison Title

<div class="compare">
  <div class="compare-col">
    <h3>Option A</h3>
    <ul>
      <li>Pro or con</li>
      <li>Another point</li>
      <li>Third point</li>
    </ul>
  </div>
  <div class="compare-vs">VS</div>
  <div class="compare-col preferred">
    <h3>Option B</h3>
    <ul>
      <li>Pro or con</li>
      <li>Another point</li>
      <li>Third point</li>
    </ul>
  </div>
</div>
```

- **Required:** `## heading`, `.compare` container with two `.compare-col` divs
- **Optional:** `.compare-vs` separator, `.preferred` class on the favored column

## architecture

Horizontal flow diagram with boxes and arrows.
Best for relationship-heavy overviews where you want exact visual control.

```markdown
<!-- _class: architecture -->

## Flow Title

<div class="arch-flow">
  <div class="arch-box">
    <h3>Component A</h3>
    <p>Short description</p>
  </div>
  <div class="arch-arrow">&rarr;</div>
  <div class="arch-box highlight">
    <h3>Component B</h3>
    <p>Highlighted component</p>
  </div>
  <div class="arch-arrow">&rarr;</div>
  <div class="arch-box">
    <h3>Component C</h3>
    <p>Short description</p>
  </div>
</div>
```

- **Required:** `## heading`, `.arch-flow` with at least two `.arch-box` elements
- **Optional:** `.highlight` class on key boxes, `.arch-arrow` between boxes
- **Use when:** you are showing provider/component maps, interfaces, or
  class-diagram-like relationships that fit naturally into 3-5 curated boxes

## diagram

Mermaid diagram rendered as SVG. Centered on the slide.
Best when Mermaid's auto-layout actually helps readability.

````markdown
<!-- _class: diagram -->

## Diagram Title

```mermaid
graph LR
    A[Client] --> B[Gateway] --> C[Service]
```
````

- **Required:** `## heading`, fenced mermaid code block
- **Optional:** none (keep the diagram simple enough to read at slide scale)
- **Use when:** a compact flowchart, sequence diagram, or small state diagram
  is clearer than a hand-laid-out architecture slide
- **Avoid when:** the diagram is class-diagram-like, relationship-heavy, or
  wide enough that the rendered SVG becomes hard to fit on a 16:9 slide

## image

Centered image or screenshot with caption.

```markdown
<!-- _class: image -->

## Image Title

<div class="media-container">
  <img class="slide-media" src="screenshot.png" alt="Description">
  <div class="media-caption">Caption explaining the image</div>
</div>
```

Or with Markdown image syntax (no caption styling):

```markdown
<!-- _class: image -->

## Image Title

![Description](screenshot.png)
```

- **Required:** `## heading`, an image (HTML `<img>` or Markdown `![]()`)
- **Optional:** `.media-container` wrapper, `.media-caption`

## code

Code listing with optional filename label. The code block fills available space.

````markdown
<!-- _class: code -->

## Code Title

<div class="file-label">filename.go</div>

```go
package main

import "fmt"

func main() {
    fmt.Println("hello")
}
```
````

- **Required:** `## heading`, fenced code block with language identifier
- **Optional:** `.file-label` div above the code block

## thankyou

Closing slide. Large centered heading with contact info.

```markdown
<!-- _class: thankyou -->

# Thank _You_

Questions, feedback, or discussion welcome

<div class="attribution">Author Name — email@example.com — @handle</div>
```

- **Required:** `# heading`
- **Optional:** subtitle paragraph, `.attribution`, `.logo-footer` (logos injected by brand overlay)
