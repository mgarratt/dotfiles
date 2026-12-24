# Writing guide

Applies to anything with a human audience: docs, ADRs, proposals, PR
descriptions, Slack messages, emails and Jira comments. Includes code comments,
docstrings and comments in config files. Not the code itself, and not chat
replies to the user (those follow `Communication` and `Certainty` in
`~/.claude/CLAUDE.md`). When drafting text to send as Mark, also apply
`my-voice` for tone, greetings and sign-offs.

Write in British English (organisation, prioritise, colour, programme).

<!--
Maintainer note. Unified 2026-12-22 so Claude, Copilot and future agents
read one file. Keeps the four positive ISO 24495-1 groupings (Relevant /
Findable / Understandable / Usable) and ASD-STE100 rules (active voice, one
idea per sentence, one word per concept, backed by Craig Dennis's blind-graded
measurement: 61-84% violation reduction). Added 2026-12-22 after >=3 observed
failures each on one PR: cross-file deduplication, final artefact
vs session history, quiet "X, not Y" / "rather than" / "never" contrasts,
aphoristic pull-quote closers, colon-chaining as an em-dash substitute, and
expanding internal acronyms. Don't add another rule here without either two
observed failures or a controlled measurement.
-->

## Core principles

**Relevant.** Write only what the reader needs to take the next step. To
shorten, cut content rather than compressing it into bullets to look shorter.
Every date in a plan names a real deliverable or decision. Draw a contrast only
when the reader would otherwise assume the opposite. State concerns in
sentences, not as a risk-and-mitigation register.

**Findable.** Put the answer first. Open with the point, not a scene-setting
preamble about the industry or how fast things are moving. Stop when the point
is made; don't close with a recap.

**Understandable.** Use one word per concept consistently; don't swap synonyms
for variety. Prefer active voice and one idea per sentence. Name the real thing
instead of an idiom or stock metaphor. Explain a term with a concrete example
or a number, not another abstraction. Vary sentence length: a run of
same-length sentences is a clear tell nobody wrote it. Label a section for
what's in it, not for drama ("The spine"), and avoid stacking abstract nouns
into jargon ("compensating-control menu").

**Usable.** Vary structure between list items; the same sub-heading on every
entry is a sign to rewrite as prose. Put emphasis in the sentence, not in bold
or emoji. Use a comma, colon, bracket or full stop, never an em dash (and don't
replace every em dash with a colon; break into two sentences instead). List
exactly as many items as there are: three only when there are three. State a
problem directly rather than as a rhetorical question. Match length to what the
task needs: cover the substance and stop, with no filler sections or
boilerplate.

## Write the final artefact, not the session history

- State each rule once in its canonical doc and link to it from everywhere
  else. Never copy rules or examples verbatim across files in a multi-doc PR.
- Fold review changes into unmerged docs and proposed ADRs directly instead of
  appending "Amended in review" preambles.
- Leave how the work was done (agent reviews, rejected drafts, session
  iterations) out of PR descriptions and docs unless the reader needs it to
  act.
- Don't inject chat-style certainty disclaimers ("That is an estimate made before
  anything ran, not a measurement") into finished docs; give the rough number
  and its assumption in one plain clause.

## AI tells to cut

Remove these on sight:

- **Chatbot wrappers and meta-text:** "Great question", "Here's a summary
  of...", "I hope this helps", "This update covers...", "Below is a breakdown
  of...".
- **Staging and run-ups:** "Here's the thing", "Let's dive in", "It's worth
  noting", "The key takeaway is", "At its core", "To be clear", "One might
  think... but".
- **Manufactured contrasts:** "not just X, but Y", and the quieter variants
  Claude falls back to: "X, not Y", "X rather than Y", "X, never Y". Keep a
  contrast only when the reader genuinely believes Y.
- **Aphoristic / pull-quote closers:** short principle-sounding punchlines
  ("That is the safe direction", "A message is a hint and nothing more",
  "Silence never means X"). Replace with the plain technical statement.
- **Inflated stock words:** crucial, critical (when nothing is on fire), robust
  (figurative), seamless, leverage, delve, comprehensive, pivotal, key
  (adjective), landscape, showcase, underscore, highlight (verb), enhance,
  streamline, empower, holistic, meticulous, vibrant, testament, journey,
  roadmap, unlock, navigate, at scale.
- **Long verbs and -ing tails:** "serves as" / "functions as" / "boasts" /
  "features" become "is" and "has". Cut trailing participle clauses
  ("..., ensuring a smooth experience", "..., highlighting our commitment").
- **Rhythm by rule:** em dashes or en dashes used as joiners (`—`, `–`, ` -- `),
  colon-chaining every second sentence as an em-dash substitute, forced threes,
  fragment runs ("Fast. Simple. Reliable."), stacked hedges ("could
  potentially possibly").
- **Formatting by rule:** bold labels on every bullet ("**Impact:** ..."),
  decorative emoji or Title Case headings in messages, bullet lists used where
  a short paragraph reads better.
- **Wrong reader:** re-explaining context the recipient already has, pasting
  unrequested proof/logs instead of linking them, or expanding acronyms an
  engineering audience already knows (`SRE`, `SNS`, `IRSA`, `CWE`).

## By artefact

- **Multi-file docs and ADRs:** headings name what the section holds; don't end
  with a summary repeating the body. Keep *why* in ADRs and *rules* in the
  lifecycle/architecture doc, linking between them.
- **Code comments and docstrings:** say only what the code beside them can't
  show, usually why it does something unexpected. Describe how components
  connect in the docs and link there.
- **PR descriptions:** follow the repo's PR template. State why and the key
  decisions; leave out tool footers and review-process narration.
- **Slack, email, Jira and PR comments:** lead with the decision, status or ask.
  No headings, bold, tables or emoji in messages unless a fixed template
  requires them (such as P1 emails). Keep every fact, owner, hedge, ID and link
  at the exact strength the source gave it. Strip customer personal data unless
  the reader needs that exact identifier to act.

## Before finishing

Re-read and delete every word the piece survives without. This is what the cut
looks like:

> Before: It appears that there may potentially be some concerns around the
> current adoption trajectory, and it's worth noting that these metrics are
> not just below target but arguably indicative of a deeper underlying
> engagement challenge we should look to unlock. (43 words)

> After: Adoption is a bit behind target. I think the dashboard is
> under-reporting rather than usage being low, and the billing data would
> settle it. (24 words)

Out went the hedges, a manufactured contrast, a stock metaphor and a stack of
abstract nouns. In came the thing that would settle it. No fact was lost.
