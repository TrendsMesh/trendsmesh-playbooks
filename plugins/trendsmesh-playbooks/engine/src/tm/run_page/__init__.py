"""The run page (issue #19): one published page per run that grows at every check-in, built from the run state.

    tm page build --run R [--ask FILE] [--local] [--json]   04_final/run_page_vNN/ from run.json, the run's files and
                                                            the asks (FILE: this check-in's words, saved first)
    tm page decision --run R CHECKIN [--record] [--json]    the choice saved on the published page for CHECKIN;
                                                            --record records it (tm decide, "(from the page)")

An **ask** is the one thing the agent writes for a check-in, in the run's language: `{"checkin", "title",
"lede", "question", "context", "options": [{"choice", "label", "means", "recommended"}], "points", "media":
[{"file", "caption"}], "data": [{"file", "title"}]}` (only checkin, title, question and options are needed). It is
saved as `03_wip/page/ask_<checkin>_vNN.json` with its id (`<checkin>_vNN`) and the time it was saved. Everything
else on the page comes from the run: the stage materials (`refresh_ad.materials`, from the run's saved files), the
recorded decisions (run.json), and the files the ask names.

A check-in is **open** while its latest ask is newer than its latest recorded decision: it is in the "Now" block,
with the only active decision blocks on the page. Every decided check-in (asked on the page or not, by the user or by
rule) is a folded stage in "Already settled", its decision a read-only summary from run.json. So the page never
holds two versions of one question, and an earlier decision cannot be saved again by a click.

The page saves a choice in the artifact's db (`CAPABILITIES`: the owner reads and writes `decisions`; the publish
declares the run's one set, `page.run_capabilities`, issue #153) as the
document `decisions/<checkin>`, with the ask id it was made on and, for a stage that takes more than a choice (a
pick, a choice per item, notes per scene or pinned at a time, edited copy: tm.run_page.detail), its `detail`, taken
back only as far as the build offered it (`.build.json` `offer`). `decision` reads it only through tm.page's reader
(the newest whole ArtifactData list of `decisions`, saved after the page's latest publish), and refuses a choice made
on an earlier ask, a choice the ask does not offer, and a page published before the question was on it. A note is
data: it is returned whole, to quote to the user, and never acted on.
"""

from __future__ import annotations

import json
import re
import shutil
from datetime import datetime, timezone
from pathlib import Path

from tm import checkins, flow, i18n, manifest, page, plain_words, playbooks, state
from tm.run_page import (create_ad, creative_brief, detail as details, organic_video, refresh_ad, static, template,
                         trend_research, words)
from tm.run_page.context import MEDIA_EXT, Context
from tm.run_page.words import t
from tm.runfolder import RunFolder
from tm.stops import AGAIN, Stop

PAGE = "run_page"
PAGE_OF = {playbooks.TREND_RESEARCH: "report"}     # tm.research_report.PAGE: the report is the run page from E1 on
COLLECTION = "decisions"
ASKS = "03_wip/page"
SOURCE = "tm page build"
ASK_SOURCE = "tm page build --ask"
BUILD_FILE = ".build.json"          # in the page folder; hidden, so never published (page.files)
# The owner reads and writes the decisions; viewers the page is shared with read the page, not the choices, and
# are told to answer in chat. `user` tells the page whether this viewer is the owner; `downloads` saves the CSVs.
CAPABILITIES = {"db": {"rules": [{"path": COLLECTION, "read": "owner", "write": "owner"}]}, "user": {},
                "downloads": {}}
COMPONENTS = {playbooks.REFRESH_AD: refresh_ad.materials, playbooks.CREATE_AD: create_ad.materials,
              playbooks.TREND_RESEARCH: trend_research.materials, playbooks.ORGANIC_VIDEO: organic_video.materials,
              playbooks.CREATIVE_BRIEF: creative_brief.materials}
OUTCOMES = {playbooks.REFRESH_AD: refresh_ad.outcome,     # a decided choice in words, when no ask labels it
            playbooks.CREATE_AD: create_ad.outcome, playbooks.TREND_RESEARCH: trend_research.outcome,
            playbooks.ORGANIC_VIDEO: organic_video.outcome, playbooks.CREATIVE_BRIEF: creative_brief.outcome}
# a done run's last stage ("Done": how it ended, issue #143), and every stage of a done run settled
FINALS = {playbooks.REFRESH_AD: refresh_ad.final}
# what a stage's detail adds when its choice is recorded: the lines of its note (a Stop there refuses the answer
# before anything is recorded), and the files it writes (with `then`, a line for the agent)
RECORDED = {playbooks.CREATE_AD: (create_ad.note_lines, create_ad.write_files),
            playbooks.ORGANIC_VIDEO: (organic_video.note_lines, organic_video.write_files)}
# the files a stage's answer writes before its choice is recorded, when the choice checks them (Organic AI video's
# week: its yes requires the week's decisions file, `week_in_budget`, and covers it)
PREPARED = {playbooks.ORGANIC_VIDEO: organic_video.prepare}
ANSWER_SOURCE = "tm page decision --record"

_ASK_KEYS = {"checkin", "title", "lede", "question", "context", "options", "points", "media", "data"}
_OPTION_KEYS = {"choice", "label", "means", "recommended"}
_CHOICE = re.compile(r"^[A-Za-z0-9_.:@+-]{1,120}$")
_ASK_FILE = re.compile(r"^ask_(.+)_v(\d+)$")
MAX_TEXT = 4000


START_PAGE = "intake"          # the start card, the first page of a run (tm.start_card, tm.organic_pages.intake)
# the check-in whose stage shows the start card's answers; any other playbook's run page leads with its own stage
START_AT = {playbooks.CREATIVE_BRIEF: "G0", playbooks.TREND_RESEARCH: "G0", playbooks.CREATE_AD: "intake"}
START_AT_ORGANIC_BRIEF = "G0o"


def linked(playbook: str | None) -> tuple[str, ...]:
    """The pages of a run in `playbook` that share one link (issue #131): the start card first, then the run page,
    then (creative brief) the brief's page, which is the run page from C1 on."""
    own = PAGE_OF.get(playbook, PAGE)
    return (START_PAGE, own, "brief_pack") if playbook == playbooks.CREATIVE_BRIEF else (START_PAGE, own)


def page_name(run: RunFolder) -> str:
    """The run page's page name in this run's playbook (`tm page link`, `published`, `await`): trend research's check-ins
    live on its report's link (issue #131, the owner's decision 8), so its run page is the page `report`."""
    return PAGE_OF.get(state.load(run).playbook, PAGE)


def _now() -> str:
    return datetime.now(timezone.utc).isoformat(timespec="seconds")


def _when(value: object) -> datetime | None:
    try:
        at = datetime.fromisoformat(value) if isinstance(value, str) else None
    except ValueError:
        return None
    return at.replace(tzinfo=timezone.utc) if at is not None and at.tzinfo is None else at


# --- asks -----------------------------------------------------------------------------------------

def _catalogue(run: RunFolder):
    return checkins.load(playbook=state.load(run).playbook)


def _members(run: RunFolder, checkin: str) -> list[str]:
    cat = _catalogue(run)
    if checkin in cat.checkins:
        return [checkin]
    return [cid for cid, c in cat.checkins.items() if c.card == checkin]


def check_ask(run: RunFolder, ask: object) -> list[str]:
    """What is wrong with an ask, in words; [] when it can be saved."""
    if not isinstance(ask, dict):
        return ["The ask must be a JSON object."]
    problems = [f"{k!r} is not a field of an ask (fields: {', '.join(sorted(_ASK_KEYS))})." for k in ask if k not in _ASK_KEYS]
    cat = _catalogue(run)
    cid = ask.get("checkin")
    if not (isinstance(cid, str) and (cid in cat.checkins or cid in cat.cards)):
        problems.append(f"checkin {cid!r} is not a check-in (or card) of this playbook.")
    for key in ("title", "question"):
        if not (isinstance(ask.get(key), str) and ask[key].strip()):
            problems.append(f"{key} is needed: one line in the run's language.")
    for key in ("title", "lede", "question", "context"):
        if isinstance(ask.get(key), str) and len(ask[key]) > MAX_TEXT:
            problems.append(f"{key} is longer than {MAX_TEXT} characters.")
        elif key in ask and ask[key] is not None and not isinstance(ask[key], str):
            problems.append(f"{key} must be text.")
    options = ask.get("options")
    if not (isinstance(options, list) and 1 <= len(options) <= 8):
        problems.append("options must list 1 to 8 options.")
        options = []
    allowed = cat.checkins[cid].choices if isinstance(cid, str) and cid in cat.checkins else None
    seen, recommended = set(), 0
    for n, o in enumerate(options, 1):
        if not isinstance(o, dict):
            problems.append(f"option {n} must be an object with choice and label.")
            continue
        problems += [f"option {n}: {k!r} is not a field of an option." for k in o if k not in _OPTION_KEYS]
        choice = o.get("choice")
        if not (isinstance(choice, str) and _CHOICE.match(choice)):
            problems.append(f"option {n}: choice must be the recorded choice id (letters, digits, _ - . : @ +).")
        elif allowed is not None and choice not in allowed:
            problems.append(f"option {n}: {choice!r} is not a choice of {cid} ({', '.join(allowed)}).")
        elif choice in seen:
            problems.append(f"option {n}: {choice!r} is listed twice.")
        seen.add(choice)
        if not (isinstance(o.get("label"), str) and o["label"].strip()):
            problems.append(f"option {n}: label is needed, in the run's language.")
        if "means" in o and not isinstance(o["means"], str):
            problems.append(f"option {n}: means must be text.")
        if "recommended" in o and not isinstance(o["recommended"], bool):
            problems.append(f"option {n}: recommended must be true or false.")
        recommended += o.get("recommended") is True
    if recommended > 1:
        problems.append("only one option can be recommended.")
    points = ask.get("points", [])
    if not (isinstance(points, list) and all(isinstance(p, str) and p.strip() for p in points)):
        problems.append("points must be a list of lines.")
    ctx = Context(run, None, "en")
    for key, ext in (("media", MEDIA_EXT), ("data", (".csv", ".json"))):
        items = ask.get(key, [])
        if not isinstance(items, list):
            problems.append(f"{key} must be a list of {{file, ...}}.")
            continue
        for n, item in enumerate(items, 1):
            rel = item.get("file") if isinstance(item, dict) else None
            path = ctx.inside(rel) if isinstance(rel, str) else None
            if path is None:
                problems.append(f"{key} {n}: {rel!r} is not a file inside the run folder (a run-relative path).")
            elif path.suffix.lower() not in ext:
                problems.append(f"{key} {n}: {rel} is not one of {', '.join(ext)}.")
    return problems + _codes_shown(run, ask)


def _codes_shown(run: RunFolder, ask: dict) -> list[str]:
    """Issue #132: what the page shows of the ask holds no trend id, run file or theme id (`plain_words`), and no
    option is labelled with its choice id. The files the ask names are listed in the stage's Technical details."""
    have, out = plain_words.codes(run), []
    shown = [(key, ask.get(key)) for key in ("title", "lede", "question", "context")]
    points = ask.get("points") if isinstance(ask.get("points"), list) else []
    shown += [(f"points[{n}]", p) for n, p in enumerate(points, 1)]
    for key, field in (("media", "caption"), ("data", "title")):
        items = ask.get(key) if isinstance(ask.get(key), list) else []
        shown += [(f"{key} {n} {field}", m.get(field)) for n, m in enumerate(items, 1) if isinstance(m, dict)]
    options = ask.get("options") if isinstance(ask.get("options"), list) else []
    for n, o in enumerate(o for o in options if isinstance(o, dict)):
        shown += [(f"option {n + 1} {field}", o.get(field)) for field in ("label", "means")]
        if isinstance(o.get("label"), str) and isinstance(o.get("choice"), str) and o["label"].strip() == o["choice"]:
            out.append(f"option {n + 1}: its label is its choice id ({o['choice']!r}); say what it means, in the "
                       "run's language.")
    for field, text in shown:
        if (hit := plain_words.found(text, have)) is not None:
            out.append(f"{field} shows {hit[0]} ({hit[1]}): say it in words (a trend by its name, a theme by its "
                       "title); the page lists the files it shows under Technical details.")
    return out


def save_ask(run: RunFolder, source: Path) -> dict:
    """Check the ask in `source` and save it as `03_wip/page/ask_<checkin>_vNN.json` (with `_id` and `_at`);
    a Stop with every problem when it cannot be saved."""
    try:
        ask = json.loads(Path(source).read_text(encoding="utf-8-sig"))
    except (OSError, ValueError) as exc:
        raise Stop(f"The ask {source} cannot be read ({exc}). Write it as JSON with the Write tool; {AGAIN}.") from None
    problems = check_ask(run, ask)
    if problems:
        raise Stop("The ask needs fixing:\n" + "\n".join(f"- {p}" for p in problems)
                   + f"\nFix the file and build the page again; {AGAIN}.")
    target = run.next_version(ASKS, f"ask_{ask['checkin']}", "json")
    run.assert_writable(target)
    target.parent.mkdir(parents=True, exist_ok=True)
    saved = {"_id": target.stem.removeprefix("ask_"), "_at": _now(), **ask}
    target.write_text(json.dumps(saved, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    manifest.record(run, f"{ASKS}/{target.name}", "03_wip", ASK_SOURCE)
    return saved


def asks(run: RunFolder) -> dict[str, dict]:
    """The latest saved ask of each check-in (or card), with `_file`."""
    folder = run.path / ASKS
    found: dict[str, tuple[int, Path]] = {}
    for f in folder.glob("ask_*_v*.json") if folder.is_dir() else ():
        m = _ASK_FILE.match(f.stem)
        if m and (m.group(1) not in found or int(m.group(2)) > found[m.group(1)][0]):
            found[m.group(1)] = (int(m.group(2)), f)
    out = {}
    for cid, (_, f) in found.items():
        try:
            data = json.loads(f.read_text(encoding="utf-8-sig"))
        except (OSError, ValueError):
            raise Stop(f"{ASKS}/{f.name} cannot be read. Restore it or move it out of {ASKS}; {AGAIN}.") from None
        if isinstance(data, dict) and isinstance(data.get("_id"), str):
            out[cid] = {**data, "_file": f"{ASKS}/{f.name}"}
    return out


# --- the page model -------------------------------------------------------------------------------

def _latest_decisions(run: RunFolder) -> dict[str, dict]:
    out: dict[str, dict] = {}
    for d in state.load(run).decisions:
        if isinstance(d, dict) and isinstance(d.get("checkin"), str):
            out[d["checkin"]] = d
    return out


def is_open(run: RunFolder, ask: dict, decided: dict[str, dict] | None = None) -> bool:
    """An ask is open while some check-in it covers has no decision recorded after the ask was saved."""
    decided = _latest_decisions(run) if decided is None else decided
    asked = _when(ask.get("_at"))
    for cid in _members(run, ask["checkin"]):
        d = decided.get(cid)
        at = _when(d.get("at")) if d else None
        if d is None or at is None or (asked is not None and at < asked):
            return True
    return False


def _ask_blocks(ctx: Context, ask: dict) -> list[dict]:
    """What the ask itself adds: its points, its players, its tables (from the run files it names)."""
    out = []
    if ask.get("points"):
        out.append({"kind": "list", "items": ask["points"]})
    items = [{"src": served, "caption": m.get("caption") or "", "file": m["file"]} for m in ask.get("media") or []
             if (served := ctx.put(m["file"]))]
    if items:
        out.append({"kind": "media", "items": items})
    for d in ask.get("data") or []:
        path = ctx.inside(d["file"])
        rows = _rows(path) if path else None
        if rows:
            cols = list(dict.fromkeys(k for r in rows for k in r))
            kinds = {k: "num" if all(isinstance(r.get(k), (int, float)) and not isinstance(r.get(k), bool)
                                     for r in rows if r.get(k) is not None) else "text" for k in cols}
            did = ctx.ds.add(d.get("title") or path.name, ctx.rel(path), [(k, k, kinds[k]) for k in cols], rows)
            out.append({"kind": "table", "title": d.get("title") or "", "data": did})
    return out


def _rows(path: Path) -> list[dict] | None:
    """A table from a run file: a CSV's rows (numbers as numbers), or a JSON list of objects (or {"rows": [...]})."""
    import csv
    try:
        if path.suffix.lower() == ".csv":
            with open(path, encoding="utf-8-sig", newline="") as fh:
                rows = list(csv.DictReader(fh))
            return [{k: _number(v) for k, v in r.items() if k is not None} for r in rows]
        data = json.loads(path.read_text(encoding="utf-8-sig"))
    except (OSError, ValueError, csv.Error):
        return None
    data = data.get("rows") if isinstance(data, dict) else data
    if isinstance(data, list) and all(isinstance(r, dict) for r in data):
        return [{k: v if isinstance(v, (str, int, float, bool)) or v is None else json.dumps(v, ensure_ascii=False)
                 for k, v in r.items()} for r in data]
    return None


def _number(v: str):
    try:
        return int(v) if re.fullmatch(r"-?\d+", v.strip()) else float(v) if re.fullmatch(r"-?\d+\.\d+", v.strip()) else v
    except (AttributeError, ValueError):
        return v


def model(run: RunFolder, folder: Path | None, *, local: bool) -> tuple[dict, dict]:
    """The page's model (template.render) and the build record (`open`: check-in -> ask id)."""
    s = state.load(run)
    found = asks(run)
    words.reset()
    pl = words.page_lang(run)          # the run's working language, or English while its table is not translated
    lang = pl.lang
    ctx = Context(run, folder, lang, local=local)
    cat = _catalogue(run)
    decided = _latest_decisions(run)
    component = COMPONENTS.get(s.playbook, lambda c, cid: [])

    start_key = START_AT.get(s.playbook, START_PAGE)
    if s.playbook == playbooks.CREATIVE_BRIEF and flow.kind_of(s) == "organic":
        start_key = START_AT_ORGANIC_BRIEF       # the organic brief's start card is confirmed at G0o (issue #156)

    def stage_blocks(key: str, ask: dict | None) -> list[dict]:
        out = start_blocks(ctx) if key == start_key else []      # the start card's answers (issue #131)
        for cid in _members(run, key) if key in cat.cards else [key]:
            out += component(ctx, cid)
        return out + (_ask_blocks(ctx, ask) if ask else [])

    own = playbooks.get(s.playbook).skill.replace("-", "_")     # a playbook's own stage names come first: G1 is
                                                                 # not the same check-in in every playbook
    def name(key: str) -> str:
        known = cat.cards[key].name if key in cat.cards else cat.checkins[key].name if key in cat.checkins else key
        mine = f"{own}.stage.{key}"
        return ctx.t(mine) if words.has(mine, lang) else ctx.t_or("stage." + key, known)

    def worded(cid: str, d: dict) -> str | None:
        return OUTCOMES.get(s.playbook, lambda c, i, x: None)(ctx, cid, d.get("choice"))

    def record(ask: dict | None, cid: str, d: dict) -> dict:
        known = cat.checkins.get(cid)
        return _record(ask, d, worded(cid, d), lang=lang, fixed=known.choices if known else None)

    stages = []                      # (when, key, ask or None, record or None)
    asked_members = set()
    ended = s.status == "done"          # a done run asks nothing more (issue #143, #131 item 5)
    for key, ask in found.items():
        members = _members(run, key)
        if is_open(run, ask, decided) and not ended:
            stages.append((ask.get("_at") or "", key, ask, None))
        else:
            got = [m for m in members if m in decided]
            if got:
                last = max(got, key=lambda m: decided[m].get("at") or "")
                d = decided[last]
                stages.append((d.get("at") or "", key, ask, record(ask, last, d)))
            else:                       # asked, and the run ended before it was answered
                stages.append((ask.get("_at") or "", key, ask, {"choice": None, "label": t("record.not_answered", lang),
                                                                "note": None, "at": None, "by": None, "rule": None}))
        asked_members.update(members)
    for cid, d in decided.items():
        if cid not in asked_members and cid in cat.checkins:
            stages.append((d.get("at") or "", cid, None, record(None, cid, d)))
    started = start_answers(run) if start_key == START_PAGE else None
    if started and not any(x[1] == START_PAGE for x in stages):     # its own first stage (issue #131)
        stages.append((started.get("at") or "", START_PAGE, None,
                       {"choice": None, "label": ctx.t("record.start"), "note": None, "at": started.get("at"),
                        "by": None, "rule": None}))
    final = (FINALS.get(s.playbook, lambda c: None)(ctx) or _finished(ctx, decided)) if ended else None
    if final:                           # the run's end, after its last decision
        stages.append((max((x[0] for x in stages), default="") + "~", final["key"], None, final["record"]))
    stages.sort(key=lambda x: (x[3] is None, x[0]))     # settled first by time, then the open ones
    now, settled = [], []
    chat: list[str] = []
    for n, (_, key, ask, record) in enumerate(stages, 1):
        before = len(ctx.chat)
        stage = {"key": key, "n": n, "name": name(key), "title": (ask or {}).get("title") or "",
                 "lede": (ask or {}).get("lede") or "", "blocks": stage_blocks(key, ask)}
        if record is None:
            chat += ctx.chat[before:] or [chat_line(stage["name"], key, ask)]
            stage["decision"] = {"checkin": key, "ask": ask["_id"], "question": ask["question"],
                                 "context": ask.get("context") or "", "options": ask["options"]}
            stage["offer"] = details.merge([b.get("offer") for b in stage["blocks"]])
            now.append(stage)
        else:
            stage["record"] = record
            settled.append(stage)
    settled.reverse()                                   # newest first
    pb = playbooks.get(s.playbook)
    updated = datetime.now().astimezone().strftime("%Y-%m-%d %H:%M")
    named = "playbook." + pb.skill.replace("-", "_")     # the playbook's name in the page's language
    pb_name = t(named, lang) if words.has(named, lang) else pb.name
    m = {"lang": i18n.html_lang(lang), "warning": pl.warning, "title": t("top.title", lang, playbook=pb_name, run=run.path.name), "playbook": pb_name,
         "run": run.path.name, "updated": updated, "local": local, "build": folder.name if folder else "",
         "now": now, "settled": settled, "datasets": ctx.ds}
    built = {"page": page_name(run), "local": local, "lang": lang, "built_at": _now(),
             "open": {st["key"]: st["decision"]["ask"] for st in now}, "chat_answers": chat,
             "offer": {st["key"]: st["offer"] for st in now if st["offer"] and not local}}
    return m, built


def start_answers(run: RunFolder) -> dict | None:
    """The start card's answers as read last (`tm page intake --read`, `tm organic decisions --page intake`): the
    record `choices.record` wrote, with `read` (each question's answer) and `data` (the page's data file), else
    None (no start card, or one read before issue #131)."""
    from tm.organic_pages import choices   # the organic pages load the run page's look
    for row in reversed(manifest.rows(run)):
        if row["source"] != choices.DECISIONS_SOURCE:
            continue
        try:
            params = json.loads(row["params"]) if row["params"] else {}
        except ValueError:
            continue
        if not (isinstance(params, dict) and params.get("page") == START_PAGE):
            continue
        got = _read_json(run.path / row["file"])
        if got is not None and isinstance(got.get("read"), dict) and isinstance(got.get("data"), str):
            return got
    return None


def start_blocks(ctx: Context) -> list[dict]:
    """The start card's answers as facts (issue #131): each question with what was chosen or written."""
    got = start_answers(ctx.run)
    data = _read_json(ctx.run.path / got["data"]) if got else None
    if not data:
        return []
    rows = []
    for sec in data.get("sections") or []:
        a = got["read"].get(sec.get("id")) or {}
        labels = {o.get("id"): o.get("label") for o in sec.get("options") or []}
        chosen = a.get("choice")
        chosen = chosen if isinstance(chosen, list) else [chosen] if chosen else []
        value = ", ".join(str(labels.get(c) or c) for c in chosen) or str(a.get("text") or "").strip()
        if value:
            rows.append((str(sec.get("title") or sec.get("id")), value))
    return [{"kind": "facts", "rows": rows, "source": got["data"]}] if rows else []


def _finished(ctx: Context, decided: dict[str, dict]) -> dict:
    """The "Done" stage of a done run in any playbook (issue #131 item 5; Refresh an ad's own at the diagnosis is
    `FINALS`'): after its last decision, with nothing open above it."""
    last = max(decided.values(), key=lambda d: d.get("at") or "", default={})
    return {"key": "done", "record": {"choice": "done", "label": ctx.t("record.finished"), "note": None,
                                      "at": last.get("at"), "by": None, "rule": None}}


def chat_line(name: str, checkin: str, ask: dict) -> str:
    """The answer an open check-in takes in chat (issue #134): `<its name> = <id>: <choice> (<label>) / …`, recorded
    with `tm decide <id> <choice> --said "<their words>"`."""
    options = " / ".join(f"{o['choice']} ({o['label']})" for o in ask.get("options") or [])
    return f"{name} = {checkin}: {options} (tm decide {checkin} <choice> --said \"<their words>\")"


class NoWords(ValueError):
    """A catalogued choice the table has no words for: the plugin's to fix, so the page is not built (exit 1)."""


def choice_words(checkin: str, choice: object, lang: str, fixed: tuple[str, ...] | None) -> str:
    """A decided choice in the table's words (issue #132: never its id): `run_page.choice.<checkin>.<choice>`. A
    check-in with no fixed choices (`fixed` None: an ad, a direction) without such words is "Decided"; a fixed
    choice without them is NoWords."""
    key = f"choice.{checkin}.{choice}"
    if words.has(key, lang):
        return t(key, lang)
    if fixed is not None and choice in fixed:
        raise NoWords(f"The run page has no words for {checkin}'s choice {choice!r} (run_page.{key} is not in "
                      "data/i18n/en.yaml), so the page was not built: it never shows a choice id. This is the "
                      "plugin's to fix: tell the user, and offer to report it (the report-issue skill).")
    return t("choice.decided", lang)


def _record(ask: dict | None, d: dict, worded: str | None = None, *, lang: str = "en",
            fixed: tuple[str, ...] | None = None) -> dict:
    """A settled stage's decision; its `label` is the ask's option, else the playbook's words for it (`worded`), else
    `choice_words` (`fixed`: the check-in's choices in the catalogue)."""
    labels = {o["choice"]: o["label"] for o in (ask or {}).get("options") or []}
    label = labels.get(d.get("choice")) or worded or choice_words(str(d.get("checkin")), d.get("choice"), lang, fixed)
    return {"choice": d.get("choice"), "label": label, "note": d.get("note"),
            "at": d.get("at"), "by": d.get("by"), "rule": d.get("rule"), "forced": d.get("forced")}


# --- build ------------------------------------------------------------------------------------------

def build(run: RunFolder, ask_file: Path | None = None, *, local: bool = False) -> dict:
    """Save the ask (when given), then build `04_final/run_page_vNN/` from the run state. A build that would not
    publish (too big for the Artifact tool, or a mangled `/_blob/` reference) is removed and refused."""
    saved = save_ask(run, ask_file) if ask_file is not None else None
    folder = page.new_folder(run, page_name(run))
    try:
        m, built = model(run, folder, local=local)
        if state.load(run).playbook == playbooks.TREND_RESEARCH:     # the report is the page's content from E1 on
            from tm import research_report
            parts = research_report.carry_report(run, folder)
            if parts is not None:
                m = research_report.with_report(run, m, parts)
        text = template.render(m)
        bad = page.mangled_blob_refs(text)
        if bad:
            raise Stop(page.MANGLED.format(refs=", ".join(bad[:3])))
        (folder / "index.html").write_text(text, encoding="utf-8")
        static.put(folder)             # the fixed parts it loads (issue #129)
        (folder / BUILD_FILE).write_text(json.dumps(built, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
        listed = page.files(folder)
    except BaseException:
        shutil.rmtree(folder, ignore_errors=True)
        raise
    rel = folder.relative_to(run.path).as_posix()
    manifest.record(run, rel, "04_final", SOURCE, params={"open": ",".join(built["open"]) or None,
                                                          "local": local or None})
    return {"folder": rel, "page": built["page"], "index": str((folder / "index.html").resolve()), "open": list(built["open"]),
            "chat_answers": built["chat_answers"],
            "settled": len(m["settled"]), "ask": saved["_id"] if saved else None, "local": local,
            "lang": m["lang"], "title": m["title"], **({"language_warning": m["warning"]} if m["warning"] else {}), "artifact": page.artifact_args(listed),
            **({} if local else {"capabilities": page.run_capabilities(run)}),
            "published": page.published(run, page_name(run)) if not local else None}


# --- after a decision in chat ------------------------------------------------------------------------

def _shown(run: RunFolder) -> tuple[str | None, dict | None]:
    """The run page build people see (the published folder, else the latest build) and its build record."""
    name = page_name(run)
    folder = (state.load(run).pages.get(name) or {}).get("folder")
    if not folder:
        latest = page.latest_folder(run, name)
        folder = latest.relative_to(run.path).as_posix() if latest else None
    return folder, (_read_json(run.path / folder / BUILD_FILE) if folder else None)


def after_decision(run: RunFolder, checkin: str, by: str) -> dict | None:
    """The run page again after `tm decide` (issue #131 items 5 and 6, #134): a decision the user gave in chat on a
    check-in the page shows open ends the page's wait and builds it again with that check-in settled; the run's last
    decision (the run done) builds it with nothing open. `{folder, local, page, ...}` of the new build, `{"brief":
    True}` when the creative brief's page is the run's page now (`tm brief page` builds it), `{"error": words}` when
    the build stopped, or None when nothing is to build. The decision is recorded either way."""
    s = state.load(run)
    done = s.status == "done"
    if by != "user" and not done:
        return None
    if s.playbook == playbooks.CREATIVE_BRIEF and page.latest_folder(run, "brief_pack") is not None:
        return {"brief": True}
    folder, built = _shown(run)
    if built is None:
        return None
    shown = built.get("open") or {}
    asked = any(key == checkin or checkin in _members(run, key) for key in shown)
    name = page_name(run)
    if not (asked or done) or (page.awaiting(run, name) is not None and not asked and not done):
        return None
    page.clear_await(run, name)
    try:
        got = build(run, local=bool(built.get("local")))
    except (ValueError, OSError) as exc:
        return {"error": str(exc)}
    return {**got, "page": name}


# --- the choice saved on the page --------------------------------------------------------------------

def _read_json(path: Path) -> dict | None:
    try:
        data = json.loads(path.read_text(encoding="utf-8-sig"))
    except (OSError, ValueError):
        return None
    return data if isinstance(data, dict) else None


def _chat(checkin: str) -> str:
    return (f"Or ask in chat and record the answer with `tm decide {checkin} <choice> --said \"<their words>\"`. The run "
            "continues from the same place.")


def decision(run: RunFolder, checkin: str) -> dict:
    """The choice saved on the published page for `checkin`: `{checkin, choice, label, note, saved_at, ask}`; a Stop
    when it cannot be taken as the user's answer to the question open now."""
    found = asks(run)
    ask = found.get(checkin)
    if ask is None:
        raise Stop(f"The page has never asked {checkin}: build it with an ask for {checkin} (tm page build --ask) and "
                   f"publish it first. {_chat(checkin)}")
    if not is_open(run, ask):
        raise Stop(f"{checkin} is already recorded, after its question was put on the page. Nothing to read. "
                   f"{_chat(checkin)}")
    record = (state.load(run).pages.get(page_name(run)) or {})
    if not record.get("slug"):
        raise Stop(f"The run page's publish is not recorded in this run, so its saved choices cannot be read: publish it "
                   f"and record it with `tm page published --run <run> --page {page_name(run)}`. {_chat(checkin)}")
    built = _read_json(run.path / str(record.get("folder") or "") / BUILD_FILE)
    if (built or {}).get("open", {}).get(checkin) != ask["_id"]:
        raise Stop(f"The published page does not show {checkin}'s latest question ({ask['_id']}): it was published "
                   f"before it. Publish the latest build (tm page files --page {page_name(run)}), record it, and let the user "
                   f"choose there. {_chat(checkin)}")
    source = page.saved_answer(run, page_name(run), COLLECTION)
    if source is None:
        raise Stop(page.READ_AGAIN.format(collection=COLLECTION))
    saved = page.whole_answer(run, page_name(run), source, COLLECTION)
    docs = dict(page.db_docs(saved, collection=COLLECTION, chat=_chat(checkin)))
    data = docs.get(checkin)
    if not isinstance(data, dict) or not data.get("choice"):
        raise Stop(f"No choice for {checkin} is saved on the page (in the read saved at {saved.get('_at')}). If the user "
                   f"says they chose, read the page again (one unfiltered ArtifactData list of {COLLECTION}). "
                   f"{_chat(checkin)}")
    if data.get("ask") != ask["_id"] or data.get("checkin") != checkin:
        raise Stop(f"The choice saved for {checkin} was made on an earlier version of its question ({data.get('ask')!r}, "
                   f"not {ask['_id']}), so it is not an answer to the one open now. Ask the user to choose again on the "
                   f"page. {_chat(checkin)}")
    labels = {o["choice"]: o["label"] for o in ask["options"]}
    if data["choice"] not in labels:
        raise Stop(f"The choice saved for {checkin} ({data['choice']!r}) is not one the question offers "
                   f"({', '.join(labels)}). {_chat(checkin)}")
    offer = ((built or {}).get("offer") or {}).get(checkin) or {}
    detail, problems = details.check(offer, data.get("detail"))
    if problems:
        raise Stop(f"The page saved for {checkin} what its question did not offer ({'; '.join(problems[:3])}), so it "
                   f"is not taken as the user's answer. Ask the user to choose again on the latest page. {_chat(checkin)}")
    detail = details.fill(offer, detail)       # what the page selected in advance and the user left as it was
    note = data.get("note")
    return {"checkin": checkin, "ask": ask["_id"], "choice": data["choice"], "label": labels[data["choice"]],
            "note": note if isinstance(note, str) else "", "detail": detail, "saved_at": data.get("saved_at"),
            "read": source.relative_to(run.path).as_posix()}


def from_page_note(note: str, lang: str = "en") -> str:
    tag = t("from_page", lang)
    return f"{note.strip()} {tag}" if note and note.strip() else tag


def record(run: RunFolder, checkin: str) -> dict:
    """Record the choice saved on the page with `flow.decide`, as an answer from chat, the note marked "(from the
    page)". A check-in decided before this question was put on the page is changed (`--change`). The wait for
    decisions on the run page ends, whatever the stage (issue #164)."""
    got = decision(run, checkin)
    words.reset()
    lang = words.page_lang(run).lang
    lines_of, files_of = RECORDED.get(state.load(run).playbook, (None, None))
    lines = lines_of(run, checkin, got, lang) if lines_of else []
    note = from_page_note("\n".join(x for x in [got["note"].strip(), *lines] if x), lang)
    decided = _latest_decisions(run)
    change = any(cid in decided for cid in _members(run, checkin))
    prepare = PREPARED.get(state.load(run).playbook)
    prepared = prepare(run, checkin, got) if prepare else {}
    flow.decide(run, checkin, got["choice"], by="user", note=note, change=change)
    page.clear_await(run, page_name(run))      # the choice people made on the page is read: nobody waits (#164)
    files ={"answer": _save_answer(run, checkin, got)} if got["detail"] else {}
    files.update(prepared)
    if files_of:
        files.update(files_of(run, checkin, got))
    return {**got, "recorded_note": note, "change": change, "files": files}


def _save_answer(run: RunFolder, checkin: str, got: dict) -> str:
    """The whole answer read from the page (choice, note, detail), kept as `03_wip/page/answer_<checkin>_vNN.json`."""
    target = run.next_version(ASKS, f"answer_{checkin}", "json")
    run.assert_writable(target)
    target.parent.mkdir(parents=True, exist_ok=True)
    keep = {k: got[k] for k in ("checkin", "ask", "choice", "label", "note", "detail", "saved_at", "read")}
    target.write_text(json.dumps(keep, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    rel = f"{ASKS}/{target.name}"
    manifest.record(run, rel, "03_wip", ANSWER_SOURCE)
    return rel
