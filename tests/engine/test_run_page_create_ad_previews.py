"""Issue #182: Create an ad's run page plays each video over 15 MB as its 720p preview, so the page builds at the edit
review, after the edit is approved and at every later check-in; the full-size file stays local, its path on the page
with a Copy button."""

import json
import re

import pytest

from tm import create_copy, i18n, run_page, state
from tm.organic_pages.gate import VIDEO_MAX_BYTES
from tm.run_page import create_ad, template, words
from tm.stops import Stop
from tm.tools import deliver

from test_create_plan import CLAIMS, _check, _new, _write
from test_create_copy import KEY, _choices, ad
from test_create_qa import _edit_qa, _qa as _take_qa, finish_and_check_layers
from test_run_page_create_ad import _ask, _html, _media, _now, _uploaded

BIG = VIDEO_MAX_BYTES + 1


@pytest.fixture
def run(tmp_path):
    return _new(tmp_path)


def _big(run, rel):
    path = run.path / rel
    path.parent.mkdir(parents=True, exist_ok=True)
    with open(path, "wb") as fh:
        fh.truncate(BIG)                                   # a 17 s edit is about 17 MB
    return rel


@pytest.fixture
def made(monkeypatch):
    """`make_preview` writes a small file; the previews made, in order."""
    out = []

    def preview(r, path):
        target = deliver.preview_of(r, path)
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(b"720p")
        out.append(target.name)
        return target
    monkeypatch.setattr(deliver, "make_preview", preview)
    return out


def _edit(run, n=1):
    rel = _big(run, f"03_wip/edit_v{n:02d}.mp4")
    finish_and_check_layers(run, rel)
    _take_qa(run, rel, lufs=-14.2, peak=-1.8)
    assert _edit_qa(run, edit=rel, qa=f"03_wip/qa/edit_v{n:02d}_qa_v01.json") == []
    return rel


def _srcs(html):
    return re.findall(r'<video src="([^"]+)"', html)


def test_the_edit_review_plays_the_preview_and_names_the_full_file_with_a_copy_button(run, made):
    rel = _edit(run)
    built = run_page.build(run, _ask(run, "review"))
    now = _now(_html(run, built))
    assert made == ["edit_v01_720p.mp4"]
    assert len(_srcs(now)) == 1 and _srcs(now)[0].endswith("edit_v01_720p.mp4")
    assert f'data-copy="{rel}"' in now and f"Full size: {rel}" in now and ">Copy</button>" in now
    assert (run.path / rel).stat().st_size == BIG                                        # the full file stays
    assert not any(p.stat().st_size > VIDEO_MAX_BYTES for p in (run.path / built["folder"]).rglob("*") if p.is_file())


def test_a_video_under_the_limit_plays_itself_with_no_full_size_line(run, made):
    rel = _media(run, "03_wip/edit_v01.mp4")
    finish_and_check_layers(run, rel)
    _take_qa(run, rel, lufs=-14.2, peak=-1.8)
    assert _edit_qa(run, edit=rel, qa="03_wip/qa/edit_v01_qa_v01.json") == []
    html = _html(run, run_page.build(run, _ask(run, "review")))
    assert made == [] and "Full size:" not in html and "data-copy" not in html


def test_the_approved_edit_and_every_later_build_keep_the_preview(run, made):
    rel = _edit(run)
    run_page.build(run, _ask(run, "review"))
    s = state.load(run)
    s.decisions.append({"checkin": "review", "choice": "accept", "by": "user", "at": "2999-01-01T00:00:00+00:00"})
    state.save(run, s)
    html = _html(run, run_page.build(run))                                     # the approved edit, settled
    assert any(x.endswith("edit_v01_720p.mp4") for x in _srcs(html)) and f'data-copy="{rel}"' in html
    assert _check(run, "claims", CLAIMS) == []
    _write(run, "03_wip/copy_v01.json", {"ads": [ad()]})
    assert create_copy.check(run, "03_wip/copy_v01.json")[1] == []
    html = _html(run, run_page.build(run, _ask(run, "copy")))                  # the copy, after it
    assert 'class="copy-text"' in html and any(x.endswith("edit_v01_720p.mp4") for x in _srcs(html))
    assert made == ["edit_v01_720p.mp4"]                                       # made once


def test_the_final_file_plays_its_preview_and_the_spent_total_is_on_the_page(run, made):
    """Issue #172's last line: what was spent could not be checked because the final page did not build (#182)."""
    _uploaded(run)
    final = _big(run, f"04_final/{KEY}_v01.mp4")
    s = state.load(run)
    s.budgets, s.planned, s.spend = {"ai_usd": 20.0}, {"ai_usd": 12.5}, {"ai_usd": 11.75}
    state.save(run, s)
    now = _now(_html(run, run_page.build(run, _ask(run, "upload_offer"))))
    assert made == [f"{KEY}_v01_720p.mp4"] and f'data-copy="{final}"' in now
    assert "Budgets in this run" in now and "11.75" in now
    s = state.load(run)                                                        # the upload skipped, the run done
    s.decisions.append({"checkin": "upload_offer", "choice": "skip", "by": "user", "at": "2999-01-01T00:00:00+00:00"})
    s.status = "done"
    state.save(run, s)
    built = run_page.build(run)
    html = _html(run, built)
    assert built["open"] == [] and 'id="stage-done"' in html
    assert "Budgets in this run" in html and "11.75" in html and f'data-copy="{final}"' in html


def test_the_finished_page_of_a_run_without_an_upload_page_shows_what_was_spent(run):
    """The done stage itself names the spend: a run can end before the upload pages (or with them folded away)."""
    s = state.load(run)
    s.budgets, s.planned, s.spend = {"ai_usd": 20.0}, {"ai_usd": 12.5}, {"ai_usd": 11.75}
    s.decisions.append({"checkin": "review", "choice": "accept", "by": "user", "at": "2999-01-01T00:00:00+00:00"})
    s.status = "done"
    state.save(run, s)
    html = _html(run, run_page.build(run))
    done = re.search(r'<details class="stage" id="stage-done">.*?</details></section>|<details class="stage" id="stage-done">.*',
                     html, re.S).group(0)
    assert "Budgets in this run" in done and "11.75" in done


def test_a_take_an_asset_and_the_agents_own_player_over_the_limit_play_previews(run, made):
    """One rule for every video the page puts (a gate's output, a model ad's clip, the ask's own media)."""
    rel = _big(run, "03_wip/other_v01.mp4")
    ctx = run_page.Context(run, None, "en")
    got = create_ad._media(ctx, [rel])
    assert got[0]["src"].endswith("other_v01_720p.mp4") and got[0]["full"] == rel
    ask = _ask(run, "review")
    body = json.loads(ask.read_text(encoding="utf-8"))
    body["media"] = [{"file": rel, "caption": "A look"}]
    ask.write_text(json.dumps(body), encoding="utf-8")
    html = _html(run, run_page.build(run, ask))
    assert "other_v01_720p.mp4" in html and f'data-copy="{rel}"' in html


def test_a_preview_still_over_the_limit_stops_with_why(run, monkeypatch):
    _edit(run)

    def preview(r, path):
        target = deliver.preview_of(r, path)
        target.parent.mkdir(parents=True, exist_ok=True)
        with open(target, "wb") as fh:
            fh.truncate(BIG)
        return target
    monkeypatch.setattr(deliver, "make_preview", preview)
    with pytest.raises(Stop, match="even its 720p preview"):
        run_page.build(run, _ask(run, "review"))


def test_the_words_are_in_the_table_and_in_polish():
    en = i18n.english()
    keys = {f"run_page.media.{k}" for k in ("full_file", "copy", "copied", "copy_blocked")}
    assert keys <= set(en)
    words.reset()
    for key in keys:
        assert words.t(key.removeprefix("run_page."), "pl", **({"path": "x"} if "full_file" in key else {}))
    assert "button.copy-path" in template.SCRIPT and "b.dataset.copy" in template.SCRIPT
