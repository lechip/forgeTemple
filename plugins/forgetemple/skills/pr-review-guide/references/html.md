# HTML output

`--html` gives the same guide as one local page. The page adds navigation, ticks that the browser remembers, and the diff of the important files next to their notes. A script puts the parts together, so you write only the content and the diagrams.

## Write

1. Save each diagram as `<work folder>/diagrams/<name>.mmd`, without a code fence.
2. Write `<work folder>/content.html`, a fragment with this shape:

```html
<h1>Show the discount in the order total</h1>
<p class="meta"><a href="PR_URL">#42</a> · <code>feat/discount</code> into <code>main</code> · ~25 min (rough)</p>

<h2>Summary</h2>
<p>...</p>
<table>...</table>

<h2>Architecture</h2>
<!-- diagram: architecture | The order form calls the order service through a new hook -->

<h2>Review tour</h2>
<h3>1. Discount rules · 🔴 read carefully · ~10 min</h3>
<p>...</p>
<ul class="files">
  <li data-file="src/orders/total.ts">
    <div>🔴 <a href="PR_URL/files#diff-ANCHOR"><code>src/orders/total.ts</code></a> +45 / -19: what to understand here</div>
    <!-- diff: src/orders/total.ts -->
  </li>
</ul>
<p class="check"><b>Before you go on:</b> ...</p>

<details>
<summary>How it works</summary>
<h3>Data flow</h3>
...
</details>
```

- Each file entry is an `<li data-file="path">` in a `<ul class="files">`. The page adds the checkbox.
- Put a `diff` line in the entry of each 🔴 file, and of a 🟡 file whose note needs the code. A `diagram` or `diff` line stands alone on its line.
- In text and code, write `&lt;`, `&gt;`, and `&amp;`.
- The page stands alone, so always include Summary, Focus areas, and Testing, even when the PR text has them.
- Leave out links when there is no PR.

## Check and build

```bash
bash SKILL_DIR/scripts/changed-files.sh <BASE> <HEAD_REF> --check content.html
bash SKILL_DIR/scripts/build-html.sh content.html diagrams <BASE> <HEAD_REF> <branch, with - for />-review-guide.html
```

The build stops at an invalid diagram and says which one. If it notes that the diagrams are not embedded, check them by hand against `mermaid-rules.md`, and add to the assumptions that the page needs internet to draw them.

Deliver the page's path with `STATUS: FILE`. Leave it in the work folder unless the caller names another place.
