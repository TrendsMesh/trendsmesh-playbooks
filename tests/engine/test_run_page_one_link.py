"""Issue #131: every check-in of a run on one run page, under one link. Trend research's check-ins live on the
report's link (the report is the run page from E1 on), the start card and the brief's page share the run page's
link, and a done run's page has nothing open and ends with "Done"."""

import json
import re
import shutil
from datetime import date, datetime, timedelta, timezone

import pytest
import requests

from test_research_report import _cfg, _uroda
from tm import flow, page, research_config, research_report, run_page, state
from tm.cli import main
from tm.flow import set_level
from tm.playbooks import CREATIVE_BRIEF, TREND_RESEARCH
from tm.runfolder import RunFolder

URL = "https://claude.ai/artifact/Ab3dEfGh1jKlMnOpQrStUv"


@pytest.fixture(autouse=True)
def offline(monkeypatch):
    def no_network(*args, **kwargs):
        raise requests.ConnectionError("offline in tests")
    monkeypatch.setattr(page.requests, "get", no_network)


def _decide(run, checkin, choice, minutes=0):
    s = state.load(run)
    at = (datetime.now(timezone.utc) + timedelta(minutes=minutes)).isoformat(timespec="seconds")
    s.decisions.append({"checkin": checkin, "choice": choice, "by": "user", "at": at, "note": None})
    state.save(run, s)


def _ask(run, checkin, choice="accept"):
    path = run.path / "03_wip" / f"my_ask_{checkin}.json"
    path.write_text(json.dumps({"checkin": checkin, "title": f"About {checkin}", "question": "Accept it?",
                                "options": [{"choice": choice, "label": "Yes", "recommended": True}]}),
                    encoding="utf-8")
    return path


# --- trend research: the report's link ------------------------------------------------------------------

def test_trend_research_check_ins_are_versions_of_the_report_page(tmp_path):
    run, _ = _uroda(tmp_path)
    assert run_page.page_name(run) == research_report.PAGE == "report"
    first = run_page.build(run, _ask(run, "G0"))                 # before E1: the check-in alone
    assert first["folder"].startswith("04_final/report_v") and first["page"] == "report"
    assert first["capabilities"] == page.run_capabilities(run)
    _decide(run, "G0", "accept", minutes=1)
    research_report.build(run, run.path / "03_wip" / "picks_v01.json", cfg=_cfg(run))
    later = run_page.build(run, _ask(run, "G2"))                  # after E1: the report above the check-in
    html = (run.path / later["folder"] / "index.html").read_text(encoding="utf-8")
    assert 'id="view-report"' in html and "<title>Trend report: " in html   # the title names category and market (#147)
    assert later["open"] == ["G2"] and (run.path / later["folder"] / "report.json").is_file()
    listed = {f["as"] for f in page.files(run.path / later["folder"])}
    assert ".report_parts.json" not in listed and ".build.json" not in listed


def test_the_report_page_keeps_one_link_across_weeks(tmp_path):
    run, _ = _uroda(tmp_path)
    run_page.build(run, _ask(run, "G0"))
    page.record_published(run, "report", None, "v1", URL)
    assert page.published(run, "report")["url"] == URL


def test_a_weekly_runs_check_ins_show_last_weeks_report_until_its_own_is_built(tmp_path):
    """Issue #168: a weekly run's check-ins before E1 go to the same link as last week's report. They are built over
    last week's report, under a "Last week's report" label, so whoever has the link always sees a report; from E1
    on, this week's report replaces it, without the label."""
    first, _ = _uroda(tmp_path)
    research_report.build(first, first.path / "03_wip" / "picks_v01.json", cfg=_cfg(first))
    ws = first.path.parents[2]
    run = RunFolder.create(ws, "uroda", date(2026, 11, 11), playbook=TREND_RESEARCH)
    s = state.load(run)
    s.previous_run = first.path.relative_to(ws).as_posix()
    state.save(run, s)
    research_config.write_from_previous(run)

    built = run_page.build(run, _ask(run, "G0"))
    folder = run.path / built["folder"]
    html = (folder / "index.html").read_text(encoding="utf-8")
    label = "This week&#x27;s update is being made"
    assert label in html
    assert 'id="view-report"' in html and "Krem z filtrem na co dzień" in html       # last week's report body
    assert html.index(label) < html.index('id="view-report"') and 'data-checkin="G0"' in html
    assert (folder / "report.json").is_file() and (folder / "assets").is_dir()        # its files, for its links
    assert built["open"] == ["G0"]

    # this week's report is built (E1): it replaces last week's, with no label
    for f in ("02_research", "03_wip"):
        shutil.copytree(first.path / f, run.path / f, dirs_exist_ok=True)
    research_report.build(run, run.path / "03_wip" / "picks_v01.json", cfg=_cfg(run))
    later = run_page.build(run, _ask(run, "G2"))
    html = (run.path / later["folder"] / "index.html").read_text(encoding="utf-8")
    assert 'id="view-report"' in html and label not in html


def _weekly_run(first):
    """The run after `first`, at its first check-in."""
    ws = first.path.parents[2]
    run = RunFolder.create(ws, "uroda", date(2026, 11, 11), playbook=TREND_RESEARCH)
    s = state.load(run)
    s.previous_run = first.path.relative_to(ws).as_posix()
    state.save(run, s)
    research_config.write_from_previous(run)
    return run


def _built_before_0_14(first):
    """Last week's report as an older plugin left it: no parts beside it."""
    folder = research_report.build(first, first.path / "03_wip" / "picks_v01.json", cfg=_cfg(first))
    (folder / research_report.REPORT_PARTS).unlink()
    return folder


def _html(run, built):
    return (run.path / built["folder"] / "index.html").read_text(encoding="utf-8")


LINK = f'<a href="{URL}" target="_blank" rel="noopener">'
PLACE = "Last week&#x27;s report"


def test_an_older_report_is_shown_as_a_link_to_last_weeks_published_page(tmp_path):
    """Issue #168: a report built before 0.14.0 keeps no parts, so the weekly check-ins cannot be built over it. Its
    place on both of them, G0 and G1, is a link to the page last week's run published."""
    first, _ = _uroda(tmp_path)
    _built_before_0_14(first)
    published = research_report.day(page.record_published(first, "report", None, "v1", URL)["published_at"])
    run = _weekly_run(first)
    for checkin in ("G0", "G1"):
        built = run_page.build(run, _ask(run, checkin))
        html = _html(run, built)
        assert PLACE in html and LINK in html and checkin in built["open"], checkin
        assert 'id="view-report"' not in html and f"published on {published}" in html
        assert not (run.path / built["folder"] / research_report.REPORT_PARTS).exists()
        assert "<title>Trend report: " not in html


def test_an_older_report_with_no_link_recorded_is_said_in_one_line(tmp_path):
    """Issue #168: never published, or published with no address kept (the older publish_files), or with an address that is not a
    web link: one plain line, no link."""
    first, _ = _uroda(tmp_path)
    _built_before_0_14(first)
    run = _weekly_run(first)
    for record in (None, {"slug": "s1", "version": "v1", "url": None},
                   {"slug": "s1", "version": "v1", "url": "javascript:alert(1)"}):
        s = state.load(first)
        s.pages = {"report": {**record, "folder": "04_final/report_v01", "published_at": "2026-11-04T10:00:00+00:00"}} \
            if record else {}
        state.save(first, s)
        html = _html(run, run_page.build(run, _ask(run, "G0")))
        assert PLACE in html and "can&#x27;t be shown here" in html and "<a " not in html.split("<main>", 1)[1]
        assert "javascript:" not in html


def test_last_weeks_report_keeps_its_label_on_every_check_in_before_e1(tmp_path):
    """Issue #168: G1's page is built after G0's; it is still last week's report, and says so once."""
    first, _ = _uroda(tmp_path)
    research_report.build(first, first.path / "03_wip" / "picks_v01.json", cfg=_cfg(first))
    run = _weekly_run(first)
    for checkin in ("G0", "G1"):
        html = _html(run, run_page.build(run, _ask(run, checkin)))
        assert html.count("This week&#x27;s update is being made") == 1 and 'id="view-report"' in html, checkin


def test_a_previous_run_that_made_no_report_has_no_last_weeks_place(tmp_path):
    first, _ = _uroda(tmp_path)
    run_page.build(first, _ask(first, "G0"))                       # its check-in page alone, no report
    page.record_published(first, "report", None, "v1", URL)
    run = _weekly_run(first)
    html = _html(run, run_page.build(run, _ask(run, "G0")))
    assert PLACE not in html and URL not in html


def test_the_last_weeks_words_are_in_polish_too():
    from tm import i18n
    words = {k for k in i18n.english() if k.startswith("report.last_weeks_")}
    assert len(words) >= 3 and words <= set(i18n.table("pl"))


def test_a_first_runs_check_ins_before_e1_have_no_report(tmp_path):
    run, _ = _uroda(tmp_path)
    built = run_page.build(run, _ask(run, "G0"))
    html = (run.path / built["folder"] / "index.html").read_text(encoding="utf-8")
    assert 'id="view-report"' not in html and "update is being made" not in html


# --- the start card, the run page and the brief's page share one link ------------------------------------

def test_the_run_page_goes_to_the_start_cards_link(tmp_path):
    run = RunFolder.create(tmp_path, "Ad 3", date(2026, 11, 5))
    (run.path / "04_final" / "intake_v01").mkdir(parents=True)
    (run.path / "04_final" / "intake_v01" / "index.html").write_text("<p>start</p>", encoding="utf-8")
    page.record_published(run, "intake", None, "v1", URL)
    got = page.published(run, run_page.PAGE)
    assert got["url"] == URL and got["page"] == "intake"
    assert page.published(run, "report") is None                  # a page of its own keeps its own link


def test_a_creative_briefs_g0_and_g1_are_run_page_stages(tmp_path):
    run = RunFolder.create(tmp_path, "ld", date(2026, 11, 7), playbook=CREATIVE_BRIEF)
    set_level(run, "every_step")
    (run.path / "01_base").mkdir(exist_ok=True)
    (run.path / "01_base" / "account_context.md").write_text("Winners: ad 1. The data diverges.", encoding="utf-8")
    _decide(run, "G0", "accept")
    built = run_page.build(run, _ask(run, "G1"), local=True)
    html = (run.path / built["folder"] / "index.html").read_text(encoding="utf-8")
    assert "Winners: ad 1. The data diverges." in html and "Accept the persona" in html
    assert page.linked(CREATIVE_BRIEF, "brief_pack") == ("intake", "run_page", "brief_pack")


def test_the_brief_pages_settled_group_is_for_the_decision_and_strategy_views():
    from tm import brief_page
    html = brief_page._shell("<p>b</p>", {"stage": None, "settled": "<section>s</section>", "updated": "now",
                                          "run": "r"}, "en")
    assert re.search(r'<div class="settled-group" data-v="decision strategy">', html), html


# --- a done run: nothing open, "Done" last --------------------------------------------------------------

def test_a_done_run_has_nothing_open_and_ends_with_done(tmp_path):
    run = RunFolder.create(tmp_path, "Ad 3", date(2026, 11, 5))
    set_level(run, "every_step")
    run_page.build(run, _ask(run, "G1b"))                         # asked, then the run ended
    _decide(run, "G1", "ad1")
    s = state.load(run)
    s.status = "done"
    state.save(run, s)
    built = run_page.build(run)
    html = (run.path / built["folder"] / "index.html").read_text(encoding="utf-8")
    assert built["open"] == [] and "Every check-in is settled and the run is done." in html
    assert "Every step of this run is done." in flow.next(run).message and "tm page build" in flow.next(run).message
