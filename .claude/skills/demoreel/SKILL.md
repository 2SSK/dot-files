---
name: demoreel
description: Make a narrated demo video, a slide deck and a shareable player page from one spec file with demoreel. Use when the user asks for a demo video, product tour, feature walkthrough, explainer video, narrated screen recording, or slides plus video for a release, PR or customer. Covers writing demo.yaml, slide layouts, recording web apps (including signed-in ones), voices, previews and builds via the demoreel CLI or MCP server.
---

# demoreel

demoreel turns one spec (`demo.yaml`) into `out/demo.mp4` (chapters + subtitles), `demo.vtt`, `demo.pptx`,
`index.html` (player with chapter list) and `chapters.json`. You write **what to show and say**; demoreel does the
voice, timing, recording, editing and packaging.

## Loop

1. Write `demo.yaml` (start from `demoreel init <dir>` or the example below).
2. **Validate**: `demoreel validate demo.yaml` (or MCP `validate_spec`). Every error names the chapter, the field and a
   hint. Fix all of them, then validate again.
3. **Preview** slides you changed: `demoreel preview demo.yaml <chapter>` (or MCP `preview_slide`, which returns the
   image). Look at it: text too long, items overflowing, wrong layout. Fix and preview again.
4. **Build**: `demoreel build demo.yaml --draft` while iterating (fast piper voice), then `demoreel build demo.yaml` for
   the final voice. Over MCP, `build` returns a `jobId`: poll `build_status` every 10–20 s, not faster.
5. **Read the warnings** (also in `out/build-report.json`). `EDIT_FROZEN_LONG` / `EDIT_SPEEDUP_CAPPED` mean narration and
   screen don't match in length: change the narration or the steps, not the timing settings.
6. Share: `demoreel serve out/` (byte-range server, needed to seek), or upload the `out/` folder to any static host.

Only changed chapters rebuild. `--chapter <id>` builds one chapter to `out/preview/<id>.mp4` for a quick check.

## Spec

```yaml
title: Acme Reports — product tour
voice: kokoro:af_heart            # `demoreel voices` lists all; piper:en_US-lessac-medium is fast; elevenlabs:<id> needs a key
theme: { accent: "#7c3aed" }
pronounce: { "S Q L": SQL }       # spoken form -> written form for subtitles and notes
auth: { storageState: ./state.json }   # only for signed-in apps; see "Auth"
browser: { baseUrl: https://app.example.com/ }
chapters:
  - id: why                        # lowercase, digits, dashes; unique
    title: Why we built it         # shown in the chapter list
    narration: >
      Why did we build it? Three things kept going wrong. [pause 0.5]
      Reports took a day. Numbers didn't match. And nobody trusted the charts.
    slide:
      layout: cards
      kicker: Why we built it
      heading: Three problems with spreadsheets
      cards:
        - { title: Reports took a day, then: "Now: seconds", at: { sentence: 3 } }
        - { title: Numbers didn't match, then: "Now: one source", color: c2 }
  - id: ask
    title: Ask a question
    card: { subtitle: "Plain words in, a chart out" }   # optional title card before the chapter
    narration: "To make a report, click New report and type what you want to know…"
    browser:
      - goto: reports
      - waitFor: { text: Welcome back }
      - click: { testId: new-report }
      - type: { testId: report-prompt, text: "Revenue by region last quarter", submit: true }
      - waitFor: { text: Report ready, timeout: 90 }   # any wait is shown for ~2 s in the video
      - highlight: { role: img, name: Revenue chart, seconds: 1.5 }
      - screenshot: true                               # the frame used in the deck
      - pause: 3
```

Each chapter has `id`, `title`, `narration`, and **exactly one** of `slide:` or `browser:`. A chapter with no narration
needs `duration: <seconds>`. Quote YAML values that contain `: ` or `, ` inside `{ … }`.

### Slide layouts

| layout | fields |
|---|---|
| `title` | `heading` (req), `kicker`, `subtitle`, `tags: [..]`, `motif: bars\|none` |
| `bullets` | `bullets:` 1–6 strings or `{text, at}`; `aside: {text}` or `{image: path}` |
| `cards` | `cards:` 1–4 of `{tag, title, body, then, color: c1..c4, at}` |
| `steps` | `steps:` 2–5 of `{title, body, at}` |
| `stats` | `stats:` 1–4 of `{value: "92%", label, delta, at}` (numbers count up) |
| `code` | `code:` ≤ 18 lines, `highlight: [{lines: "3-5", at}]` |
| `diagram` | `nodes: [{id, label, group: c1..c4, rank}]`, `edges: [{from, to, label, flow: true}]`, `direction: LR\|TB` |
| `image` | `src:` path relative to the spec, `caption`, `fit: contain\|cover` |
| `html` | `html:` your markup (`data-at="0.4"` reveals), `css:` |

All layouts take `kicker`, `heading`, `foot`. Items reveal spread across the narration; pin one with `at: 0.4` (fraction
of the narration) or `at: { sentence: 3 }` (when the third sentence starts — best, because it follows the voice).
Limits: heading ≤ 60 characters, bullets ≤ 110, card body ≤ 160. MCP `list_layouts` returns fields and a valid
example for each.

### Browser steps

`goto` (URL or path joined to `browser.baseUrl`), `waitFor`, `click`, `hover`, `type` (`text` or `textFromEnv`,
`submit`, `clear`), `press` (`Enter`, `Control+K`), `scroll` (`{by: 600}` or `{to: target}`), `pause` (seconds),
`screenshot`, `highlight` (`seconds`), `mark`.

Targets, best first: `testId` (`data-testid`), `role` + `name` (`{role: button, name: Save}`), `label`, `text`
(`"/regex/i"` allowed), `selector` (raw CSS; warned, breaks easily). Add `frame: <iframe name|testId|selector>` for
elements inside an iframe, `nth: 1` for the second match, `exact: true` for exact text. Only **visible** elements match.

Waits (`waitFor`, page loads, an element that takes time to appear) are compressed to about 2 s; clicks and typing stay
real-time. A clip much longer than its narration is sped up (at most 1.8x) and warned about; a shorter one holds its
last frame.

## Auth (signed-in apps)

You can't sign in for the user, and passwords never go in the spec. Ask the user to run, in their terminal:

```
! demoreel auth export --url https://app.example.com/login --out state.json
```

They sign in in the browser window that opens (SSO and 2FA work) and press Enter. Then set
`auth: { storageState: ./state.json }`. Make sure `state.json` is in `.gitignore`. If a recording fails with a hint
that the page went to a sign-in screen, the session expired: ask them to run it again. Tokens kept in *session*
storage are not saved; pass those in the URL.

## Writing narration that sounds human

- Short sentences, contractions ("it's", "you'll"), second person ("you click…"). About 150 words a minute.
- Describe what is on screen, in the order it appears. A browser chapter's narration should last roughly as long as
  its steps (waits count as ~2 s).
- Spell out acronyms the voice reads badly (`"S Q L"`, `"A P I"`) and map them back in `pronounce`.
- `[pause 1.2]` adds silence; a blank line starts a new paragraph (a longer pause).
- Avoid parentheses, long lists, URLs and symbols in narration.
- Audition voices: `demoreel say "Here's how reports work." --voice kokoro:am_michael`. English Kokoro voices:
  `af_*`/`am_*` (US), `bf_*`/`bm_*` (UK); `af_heart` is the default.

## Troubleshooting

| Symptom | Fix |
|---|---|
| `TOOL_MISSING` Kokoro | `demoreel doctor --install voice`, or use `--draft` / `voice: piper:en_US-lessac-medium` |
| `STEP_TIMEOUT` | Check the target spelling and that it's visible; see the screenshot in `out/errors/`; raise `timeout:` on that `waitFor` |
| `SLIDE_OVERFLOW` | Shorten text or use fewer items; preview again |
| Video won't seek | Serve with `demoreel serve out/` (needs HTTP Range) |
| Live page changed since last build | `demoreel build demo.yaml --fresh` re-records browser chapters |
