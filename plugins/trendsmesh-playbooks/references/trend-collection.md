# Trend collection: every TrendsMesh answer saved to the run (shared: PB04, PB02, PB03, PB01, PB05)

A category run makes about 150 `get_trend_videos` calls and dozens of searches; one search answer
can pass 250 KB. Copying them by hand would cost millions of tokens. So the plugin has a
**collector**: a PostToolUse hook that saves each TrendsMesh answer (and each Ad Library answer)
into the run folder, with a manifest row, and shows you a short summary instead of the whole
answer. Every number the engine computes comes from these saved files (R3). It collects for
**trend research, creative brief, organic video, refresh-ad and create-ad runs**; in a creative
brief or refresh-ad run it also saves the Meta reads and the page tools' answers, and in an organic
video or create-ad run the page tools' answers (never a Meta read), unchanged (below).

## What was proven (Task 5's spike, Claude Code 2.1.319, under `claude plugin eval`)

- The hook fires for MCP tools. The tool names are
  `mcp__plugin_trendsmesh-playbooks_trendsmesh__<tool>` (the plugin's own TrendsMesh server); the
  hook also matches a server the user added under the name `trendsmesh`
  (`mcp__trendsmesh__<tool>`), and any server's `ads_library_search`.
- The answer reaches the hook as MCP content blocks (one text block holding the JSON). The hook's
  replacement (`updatedToolOutput`) in the same shape is what Claude sees.
- **Not proven:** the real TrendsMesh server's video fields (the mock has no `creator`, `url` or
  `thumbnail_url`): `tm trends check-fields` checks them on the first real pull. The claude.ai
  connector's tool names (`mcp__claude_ai_…`) are not matched: with that connector, nothing is
  saved by the hook (the fallback below).

## Turning it on and off

- `tm trends collect on --run R` **right before the first TrendsMesh call** of the run (trend
  research: B1, right before the first `search_trends`), and **again at every resume** (a new
  session, or after a stop), right before the first call after it, a TrendsMesh call or an
  `ads_library_search` (a trend research run that resumes at its Ad Library step). **A creative
  brief run** turns it on before its first TrendsMesh, Meta or page call: at A1, right before
  `ads_get_ad_accounts`; and at every resume, in any step, right before the next MCP call of any
  of the three. **An organic video run** turns it on at B1, right before the first
  `search_trends`; at every resume, right before the next TrendsMesh or page call; and **in each
  production run, right before its first page publish** (`Artifact`, or the older
  `publish_files`): the marker names one run, so the idea run's marker never collects for a
  production run. **A refresh-ad run** turns it on at A1, right before the first Meta call
  (`ads_get_ad_entities`), and at every resume right before the next Meta, TrendsMesh, Ad Library
  or page call. **A create-ad run** turns it on at S1, right before the first TrendsMesh or Ad
  Library call, and at every resume right before the next of those or a page call.
- **One marker per session.** `collect on` writes `<workspace>/.trendsmesh/collect/<session>.json`
  for the Claude Code session it runs in: Claude Code gives every command it runs that session's id
  (`CLAUDE_CODE_SESSION_ID`, the same id its hooks receive), and `--session <id>` names one by
  hand. An answer is saved only into the run its own session turned collection on for (a
  subagent's calls count as its session's); a session that did not turn it on (a session of
  another run) has nothing saved, anywhere. So several sessions can run playbooks in one
  workspace at the same time, each collecting into its own run. `collect on` never takes or
  changes another session's marker; it says which other sessions collect in the workspace, and
  when one collects for the same run. A Meta read is kept by a creative brief or refresh-ad run
  only, and a page tool's answer by any run but trend research.
- Without a session id (tm not run by Claude Code, or by a version that does not set it, and no
  `--session`), `collect on` refuses: nothing would tie the answers to this session. Save each
  answer with `tm trends ingest` (the fallback below), or update Claude Code and turn it on again.
- The marker has no time limit: it collects for its session however long the run takes. Turning
  it on again (a resume) only rewrites this session's own marker.
- `tm trends collect off --run R` **at the end of the run** (trend research: after E3; creative
  brief: after E2; organic video: an idea run after C3, a production run after H1; refresh-ad and
  create-ad: when the run ends) removes this session's marker. A finished run's marker collects
  nothing and goes by itself. `tm run new` for a new run of any of these playbooks also turns this
  session's collection off; another session's collection always stays on.
- **Stale markers** (a session that ended without `collect off`): a marker whose run is finished
  or gone, or that cannot be read, collects nothing, and every `collect on` removes it, as well as
  the old one-per-workspace `.trendsmesh/collect.json` of 0.10.0 and earlier, which belongs to no
  session and is never used.
- `collect on` refuses a run of another playbook and a finished run.
- **The session's folder must be in the run's workspace.** The hook looks for the run from the folder the
  session is in (a `cd` inside one command may not move it), so a session one folder above, or in
  another folder, has nothing saved. `collect on` answers with a `warning` (and `session_folder`) when
  it can tell that the session is elsewhere: run `cd "<workspace>"` in a command of its own, check with
  `pwd` that the session stayed there, then make the call. When it did not stay, tell the user to open
  Claude Code in the workspace, or use the fallback below.

## What you see instead of the answer

| Tool | Saved to (`02_research/`) | You see |
|---|---|---|
| `search_trends` | `search/search_<about>[_<type>][_pNN].json` | `{saved_to, results, has_more, page, cards: [{id, kind, name, match, creators, status}]}`, and `total` when the answer gives one (then `has_more` says whether the pages so far hold fewer cards than it) |
| `list_trends` | `lists/list_<sort>_<type>_pNN.json` | the same summary as a search; with `sort` `updated` also `oldest_updated_at`, the oldest card date on the page (`updated_at`, else `proof.last_seen_at`; null when no card has one, with `no_dates: true`), and `read_next_page`: whether to list the next page, back to the previous run's date and at most 5 pages without update dates, and no further when the list was asked with another input (a `note` says why it stops there; `tm research fetch-plan` gives the same advice) |
| `get_trend_videos` | `videos/<trend_id>_pNN.json` | `{saved_to, trend_id, page, videos, has_more, newest, oldest, creators_on_page}` |
| `get_trend` | `trend_<trend_id>.json` | the whole card (it is small) |
| `get_usage` | `usage/usage_<time>.json` | the whole answer |
| `ads_library_search` | `ad_library/ads_<search terms>.json` | the whole answer (you read the ads) |

**In a creative brief or refresh-ad run** these are saved as well, each as a new `<tool>_vNN.json`
with the tool's input and the time it was saved, and you see the answer unchanged (an answer too
large to show is saved from Claude Code's file, below):

| Tool | Saved to (run folder) |
|---|---|
| `ads_get_ad_accounts`, `ads_get_ad_entities`, `ads_get_creatives`, `ads_get_ad_videos` | `01_base/meta/` |
| `ArtifactData` `list` and `query` (saved as `db_list`, `db_query`); the older `db_list`, `db_query` | `03_wip/decisions/` |
| `Artifact` publish (saved as `artifact_publish`); the older `publish_files`, `read_declaration`, `declare_capabilities` | `03_wip/publish/` |

Only these actions of the built-in `Artifact` and `ArtifactData` tools are saved: an `Artifact`
read or file listing, an asset upload, a database write is not, nor a read with `as_level` (it shows
what a viewer sees, not the decisions), and Claude sees every answer whole. The keys the desktop app
adds to their input (`__artifact…`) are not saved. **In an organic video or create-ad run** only the
page tools' answers are saved this way (the same two folders); a Meta read is never saved to it, and
none is needed.

The engine finds them by their input, not their file name (the audience order at B1, the
near-duplicate check at C1, the page's decisions at G2 to G4; in organic video, the proposals
page's decisions at C2, `tm organic decisions`; in refresh-ad, A1's weekly reads, which `tm r1`
picks from `01_base/meta/` by their `level` and `time_increment`). The TrendsMesh answers are saved
and summarised exactly as in trend research, so read the saved video pages for the evidence
(`02_research/videos/`).

A second answer for the same file name is saved as `_v02`, never over the first. An error answer
(`not_in_plan`, a rate limit, `isError`) is saved and shown to you unchanged: read it and act on
it (the sign-in reference, or wait for the reset). Read a saved file only when a step needs its
content (the evidence videos at D1: `tm research evidence` gives the top five per trend).

## When an answer is not saved

- **The hook says so.** "This answer was not saved to the run (<reason>). Save it with tm trends
  ingest …" arrives with the answer (the same line goes to
  `02_research/collect_failures.log`). Save it: write the tool's input to `03_wip/ingest_input.json`
  and the answer, verbatim, to `03_wip/ingest_answer.json` (the Write tool), then
  `tm trends ingest --run R --tool <tool> --input 03_wip/ingest_input.json --file
  03_wip/ingest_answer.json --json`. The engine names the file as the hook would have (a Meta or
  page answer goes where the collector keeps it in a run whose playbook keeps it; a page's database
  read goes to `03_wip/decisions/` in any run).
- **An answer too large to show** is saved by the collector itself, for every tool it keeps (a
  TrendsMesh, Ad Library, Meta or page answer): Claude Code saves it to a file and shows a notice
  naming that file, and the hook reads that file from this session's own tool-results folder, saves
  the answer and gives you the usual summary for a search, a list or a video page (or "This answer
  was saved to the run (<file>) …" for anything else). Nothing to do. The notice is read in every
  form Claude Code writes it (2.1.326 on Windows groups the count with a no-break space and adds a
  suffix to the file name).
- **The hook says Claude Code saved it to a file the collector did not read**, and why (the file is
  outside this session's tool-results folder, a link, too large, or not named for this tool): save
  that file whole with `tm trends ingest … --file <the file the notice names>`, with the input as
  above. The notice itself is never saved in place of the answer.
- **The hook says TrendsMesh answers are not being saved** because the session's folder is outside the
  run's workspace (said once, at the first such answer): move the session into the workspace as above,
  and save every answer since `collect on` that is not in the run with `tm trends ingest`.
- **The answer was not JSON** (the hook says "it is not JSON"): a tool's own plain-text message (a
  limit, an outage) is not saved and needs nothing; if it is a notice of a large answer, save the
  file it names as above.
- **Nothing is said, and the whole answer came back** (the claude.ai connector, collection off,
  or a new session that did not turn it on again for itself): run `collect on` right before the
  next call; if answers still come back whole, use the fallback.

## The fallback: no collector in this session

When answers reach you whole and are not saved (check after the first call: `tm research
search-status` lists no search, the answer had no `saved_to`, or, in a creative brief or
refresh-ad run, no new file appeared in `01_base/meta/`), save each answer with
`tm trends ingest` as above. For the video pull (C1), which is too large to pass through this
conversation, dispatch subagents in **batches of ten trends**: each fetches every page of its ten
trends, writes each page verbatim with the Write tool and saves it with `tm trends ingest`, and
returns only one line per trend (pages, videos, the newest date). Say once that this run costs more
tokens without the collector.

## Pacing with `get_usage`

**The plugin paces every TrendsMesh call** (issue #129): a hook holds each call until it fits the
plan's limits, 10 calls a second for every tool, 10 `search_trends` and 20 `get_trend_videos` pages
a minute (or the limits of the latest saved `get_usage` answer), so no call is refused with
`rate_limited` and nothing needs a retry. Fire calls in parallel as usual, **at most 10 at once**;
a call may take up to about a minute to start, and that is the pacing, not a fault. Never add your
own waits or sleeps between calls, and never retry a call because it was slow.

`get_usage` is for the daily budget. Before a long pull (trend research: the hooks' videos at B4,
the evidence videos at C1, the weekly fetch; creative brief: the evidence videos at B3), call
`get_usage` and compare the calls left in each meter with the pull's size (`tm research
fetch-plan`'s `calls_estimate`, plus the `get_trend` checks; in a brief, the pages of every trend
whose videos you read). If it is short, say so plainly ("TrendsMesh allows N more calls until
<reset time>; the pull needs about M"), stop and wait for the reset, then continue from the same
place and fetch only what is not saved yet. In the same session collection stays on; in a new
session it is a resume: `collect on` right before the next call.

When the pacer denies a call, its reason says why, in one of two ways:

- "TrendsMesh allows N more calls until <reset time>": the daily budget is spent. Handle it as
  above: say so with what the pull still needs, stop and wait for the reset.
- "would have to wait more than 65 s": more calls were fired at once than fit in a minute. Make it
  again in about a minute, with at most 10 calls at once; the run continues from the same place.

`tm trends pace --status --json` shows the limits in use and the calls booked in the last minute.
