# Mermaid rules

One syntax error replaces the whole diagram with an error box, and GitHub can run an older Mermaid than the documentation describes. Use classic, simple syntax.

## Labels

- Put double quotes around every label that has more than letters, digits, and spaces: `svc["handle(req, res)"]`, `a -->|"on success (200)"| b`.
- Inside a label, write special characters as Mermaid codes: `#lt;` `#gt;` `#amp;` `#quot;` `#35;`. Example: `a["List#lt;Order#gt;"]`. HTML entities such as `&lt;` are decoded too early and break.
- Keep labels to 2 to 5 words. For a second line use `<br>`, never `\n` or a real line break.

## IDs

- Use letters, digits, and underscores, with no space before the bracket: `order_svc["Order service"]`.
- `end`, `graph`, `subgraph`, `class`, `style`, `direction`, `default`, `opt`, `alt`, and `loop` are reserved. Use them in quoted labels only.
- `a---oB` and `a---xB` draw a circle or a cross. Put a space after the line: `a --- oB`.

## Structure

- The first line is the type: `flowchart LR`, `flowchart TD`, `sequenceDiagram`, `erDiagram`, or `stateDiagram-v2`.
- One statement on each line. Close every `subgraph`, `alt`, `opt`, `loop`, `par`, and `rect` with `end`.
- A comment starts with `%%` on its own line.
- Flowchart arrows: `-->`, `-.->`, `==>`. Sequence arrows: `->>` for a call, `-->>` for a reply, `-x` for a failed call.
- In a sequence diagram, declare each participant on its own line: `participant api as Orders API`.
- The `@{ shape: ... }` node syntax is too new for GitHub.

## Mark what the PR touches

Say it in the label as well as in the colour, so that it does not depend on colour alone:

```mermaid
flowchart LR
  subgraph web["Web app"]
    form["OrderForm (changed)"]
    hook["useDiscount (new)"]
  end
  subgraph api["API"]
    svc["Order service (changed)"]
    db[("Orders DB")]
  end
  form --> hook
  hook -->|"POST /orders"| svc
  svc --> db
  classDef added fill:#1a7f37,stroke:#1a7f37,color:#ffffff
  classDef changed fill:#0969da,stroke:#0969da,color:#ffffff
  classDef removed fill:#cf222e,stroke:#cf222e,color:#ffffff
  class hook added
  class form,svc changed
```
