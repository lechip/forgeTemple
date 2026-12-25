# forgeTemple

A small software factory for **Claude Code**, **Google Antigravity 2.0**, and **OpenAI Codex**. You give it a feature. It writes a spec, builds the feature with tests first, reviews it, and opens a pull request with a guided review tour.

It is a cross-environment plugin for TypeScript projects. You install it in a project, and you keep the project rules in your own repository.

## How one job runs

```mermaid
flowchart TD
    start(["/forgetemple:factory &lt;feature&gt;"]) --> spec["spec-writer<br/>writes spec.md"]
    spec --> stop1{{"STOP 1<br/>You approve the spec"}}
    stop1 -- change --> spec
    stop1 -- approve --> impl["implementer<br/>tests first, then code<br/>(make it work)"]
    impl --> code["reviewer-code<br/>fixes code against<br/>docs/coding-standards.md<br/>(make it good)"]
    code -- CHANGES --> limit{"Rework rounds<br/>left? (max 2)"}
    code -- PASS --> sec["reviewer-security<br/>reads the diff"]
    sec -- CHANGES --> limit
    limit -- yes --> impl
    limit -- no --> human(["Factory stops for you"])
    sec -- PASS --> appr["approver<br/>risk summary"]
    appr --> pr["Push, then find or open<br/>a draft pull request"]
    pr --> guide["pr-review-guide<br/>adds a review tour<br/>to the description"]
    guide -- APPROVE --> ready["Mark ready<br/>for review"]
    guide -- "ESCALATE<br/>(stays a draft)" --> stop2
    ready --> stop2{{"STOP 2<br/>You review and merge<br/>the pull request"}}
```

| Part | Claude default | Antigravity (Google) default | Codex (OpenAI) default | Changes code |
| --- | --- | --- | --- | --- |
| Orchestrator (your session) | `opus` | `argon` / `carbon` / `neon` | `astra` / `sol` | No |
| `spec-writer` | `sonnet` | `neon` | `sol` | No |
| `implementer` | `sonnet` | `neon` | `sol` | Yes |
| `reviewer-code` | `sonnet` | `neon` | `sol` | Yes, behaviour stays the same |
| `reviewer-security` | `sonnet` | `neon` | `sol` | No |
| `approver` | `sonnet` | `neon` | `sol` | No |

## Install in a project

forgeTemple works as a plugin in Claude Code, Google Antigravity 2.0, and OpenAI Codex CLI.

### Claude Code

Run these from the root of your project:

```bash
# Add the marketplace (one time per machine)
claude plugin marketplace add lechip/forgeTemple

# Install the plugin. --scope project enables it in .claude/settings.json,
# which you commit. Each teammate still installs it on their own machine.
claude plugin install forgetemple@forgetemple --scope project \
  --config implementer_model=opus
```

Each `--config` is optional. Inside Claude Code, `/plugin install forgetemple@forgetemple` asks for the same settings in a dialog.

### Google Antigravity 2.0

Install globally on your machine so it is available in every project:

```bash
agy plugin install <path-to-forgeTemple>/plugins/forgetemple
```

Or copy/link `plugins/forgetemple` into `~/.gemini/config/plugins/forgetemple`.

### OpenAI Codex CLI

```bash
codex plugin marketplace add lechip/forgeTemple
codex plugin add forgetemple@forgetemple
```

### Initialize a project

Start your agent session in your project and run:

```
/forgetemple:init
```

`init` sets up the project files:

| File | What `init` does |
| --- | --- |
| `factory/dashboard.html` | Copies it. Refreshes it on each run. |
| `factory/jobs/.gitkeep` | Creates it. |
| `docs/coding-standards.md` | Copies the template only if the file does not exist. |
| `.gitignore` | Adds the `factory/jobs` lines if they are missing. |
| `CLAUDE.md` (or `AGENTS.md` / `GEMINI.md`) | If there is no "Commands" section, drafts one from `package.json` and asks you before it writes. |

Then edit `docs/coding-standards.md` for your project.

### Update

```bash
# Claude Code
claude plugin marketplace update forgetemple
claude plugin update forgetemple@forgetemple

# Codex CLI
codex plugin marketplace upgrade forgetemple
codex plugin add forgetemple@forgetemple
```

Then run `/forgetemple:init` again. It refreshes the dashboard and keeps your own files.

### The Commands section

The factory reads the project commands from `CLAUDE.md` (or `AGENTS.md` / `GEMINI.md` if `CLAUDE.md` does not exist). `init` drafts this section. You can also write it yourself:

```markdown
## Commands

- setup: `npm install`
- test: `npm test`
- test integration: `npm run test:integration`
- test e2e: `npm run test:e2e`
- lint: `npm run lint`
- typecheck: `npm run typecheck`
- build: `npm run build`
```

`setup`, `test`, `lint`, and `typecheck` are necessary. The others are optional.

## Models

Each agent runs on the model you choose:

- **Claude Code** (default `sonnet`): `default`, `sonnet`, `opus`, `haiku`, `fable`
- **Antigravity / Google** (default `neon`): `default`, `neon`, `argon`, `hydrogen`, `carbon`
- **Codex / OpenAI** (default `sol`): `default`, `sol`, `astra`, `terra`, `luna`

`default` resolves automatically to `sonnet` in Claude Code, `neon` (`gemini-4-neon-medium`) in Antigravity, and `sol` (`gpt-6.2-sol`) in Codex.

The factory picks the model of each agent in this order:

1. A "Factory models" section in the project `CLAUDE.md` (or `AGENTS.md` / `GEMINI.md`). It is committed, so it holds for everyone in the project:

   ```markdown
   ## Factory models

   - implementer: neon
   - reviewer-code: neon
   ```

2. The plugin settings (in Claude Code). They are yours, for all projects on your machine. Set them at install with `--config <setting>=<model>`, and change them later with `/config` or `/plugin configure forgetemple@forgetemple`.

| Agent | Setting |
| --- | --- |
| `spec-writer` | `spec_writer_model` |
| `implementer` | `implementer_model` |
| `reviewer-code` | `reviewer_code_model` |
| `reviewer-security` | `reviewer_security_model` |
| `approver` | `approver_model` |

Each job records its models in `job.json`, and the dashboard shows them. A change applies to the next job.

## Use

Start your agent session in your project.

| Command | What it does |
| --- | --- |
| `/forgetemple:init` | Sets up or refreshes the factory files in the project. |
| `/forgetemple:factory <feature>` | Starts a job in a git worktree (a second copy of the repository in a different folder). |
| `/forgetemple:factory <path to spec or issue file>` | Starts a job from an existing file. |
| `/forgetemple:factory #<number>` or `/forgetemple:factory <issue URL>` | Starts a job from a GitHub issue. The job keeps a copy of the issue in `issue.md`, and the pull request closes the issue when you merge it. Needs the `gh` tool. |
| `/forgetemple:factory --branch <feature>` | Starts a job on a branch in the same folder. |
| `/forgetemple:factory rework <job-id> <note>` | Changes a job after the pull request is open. It updates the PR description to the new decision and adds a short PR comment that says what changed. |
| `/forgetemple:factory clean <job-id>` | Removes the worktree and the local branch after the merge. |
| `/forgetemple:pr-review-guide` | Writes or updates the review guide in the description of the PR of this branch. See "Review guide". |

- Worktree mode puts the work in `../<repo-name>-factory/<job-id>`. Your main folder stays clean. You can run one job per session at the same time.
- Branch mode needs a clean checkout. Run one job at a time.
- The branch name is `factory/<job-id>`.
- The pull request opens as a draft. When the review guide is in it, the factory marks it ready for review if the decision is `APPROVE`. With `ESCALATE` it stays a draft.
- If the job branch already has an open pull request, the factory updates it. The decision then replaces the text above the review guide.
- With no GitHub remote or no `gh` tool, the factory keeps the branch on your disk and stops.

## Review guide

`pr-review-guide` writes a guided tour of a diff into the PR description: a summary, diagrams, the files in chapters with attention tags (🔴 🟡 🟢), links to each diff, and questions to check your understanding. The factory runs it for each job. You can also run it on any branch, with or without the factory:

| Command | What it does |
| --- | --- |
| `/forgetemple:pr-review-guide` | Updates the PR of this branch. With no PR, it gives you a Markdown file and a suggested title. |
| `/forgetemple:pr-review-guide 42` | Updates PR 42. |
| `/forgetemple:pr-review-guide develop` | Uses `develop` as the base when there is no PR. |
| `/forgetemple:pr-review-guide --html` | Makes a local HTML page with the important diffs in it. GitHub does not change. |
| `/forgetemple:pr-review-guide --dry-run` | Writes the Markdown file. GitHub does not change. |
| `/forgetemple:pr-review-guide --full` | Writes the full guide for a small change too. |

- It never pushes, creates a PR, or changes a title.
- It replaces only its own block. Your text and the ticks of unchanged files stay.
- It needs `git`, and `gh` to update a PR. Node is optional: it checks the diagrams and puts them in the HTML page.
- In a factory job it runs on the model of `approver`. If it fails, the PR stays open with the text of `decision.md`.

## Dashboard

```bash
python3 -m http.server 5175 --directory factory
```

Open <http://localhost:5175/dashboard.html>. It refreshes every 2 seconds.

## Job files

Each job has a folder `factory/jobs/<job-id>/`. Git ignores it.

| File | Writer | Content |
| --- | --- | --- |
| `job.json` | orchestrator | State of the job. The dashboard reads it. |
| `issue.md` | `spec-writer` | Copy of the GitHub issue, when the input is an issue. Agents read this copy, not the live issue. |
| `spec.md` | `spec-writer` | Acceptance criteria and tasks. |
| `build.md` | `implementer` | What was built and the check results. |
| `round-N/review-code.md` | `reviewer-code` | What it fixed. `VERDICT: PASS` or `CHANGES`. |
| `round-N/review-security.md` | `reviewer-security` | Findings. `VERDICT: PASS` or `CHANGES`. |
| `decision.md` | `approver` | Risk summary. `APPROVE` or `ESCALATE`. Becomes the first part of the pull request text. |
| `review-guide.md` | `pr-review-guide` | Result of the review guide: its status and its assumptions. |
| `rework-K.md` | orchestrator | Your rework note. |
| `pr-body-old.md`, `pr-body.md` | orchestrator commands | The description of an existing pull request, before and after the new decision. |
| `rework-K-comment.md` | `scripts/rework-comment.sh` | Short PR comment for rework K: your note, the new commits, the changed files, the review verdicts, and the decision. No model writes it. |

## Change the factory

In your project:

- Code rules and test rules: edit `docs/coding-standards.md`.
- Commands and models: edit the "Commands" and "Factory models" sections of `CLAUDE.md` (or `AGENTS.md` / `GEMINI.md`).

In the plugin (fork this repository, and add your fork as the marketplace):

- What one agent does: edit its file in `plugins/forgetemple/agents/`.
- The order of steps, the stops, the rework limit: edit `plugins/forgetemple/skills/factory/SKILL.md`.
- A new reviewer (for example UX or UI): copy `reviewer-security.md`, change the checks, and add a step in `SKILL.md`. Add its verdict to `job.json` and to `templates/dashboard.html`. Add a model setting for it to `.claude-plugin/plugin.json`.
- Automatic merge: change step 8 and step 9 in `SKILL.md`.

To try a change without installing in Claude Code, start with `claude --plugin-dir <path to>/plugins/forgetemple`.

Check the plugin with:
- `agy plugin validate plugins/forgetemple --strict` (Antigravity 2.0)
- `claude plugin validate .` (Claude Code)
- `codex plugin marketplace add .` (Codex CLI)

## Sources

The design takes ideas from three places:

- The ZazenCodes software factory: the `/factory` skill, the agent roles, the job files, the dashboard.
- The cadence plugin: the test quality rules and the typed verdict line.
- Matt Pocock, "Fixing the PR Bottleneck": the two-stage pattern, the repository-level standards file, the reviewer that commits fixes, the risk summary on the pull request.
