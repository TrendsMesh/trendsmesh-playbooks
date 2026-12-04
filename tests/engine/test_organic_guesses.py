"""Organic AI video on Free (issue #106): the guessed trends, their check, and how proposals and pages use them."""

import json
from datetime import date

import pytest

from tm import evidence, organic_guesses, organic_proposals, organic_research, state, trends
from tm.cli import main
from tm.config import Problem
from tm.runfolder import RunFolder
from tm.stops import Stop

TODAY = date(2026, 11, 14)


def _guess(i=1, **kw):
    return {"id": f"g{i}", "kind": "hook_trend", "name": f"POV: you finally {i}", "what": "a first-person opener",
            "source": "creative_center", "url": "https://ads.tiktok.com/business/creativecenter/x", "seen_on":
            "2026-11-13", "quote": None, **kw}


def _file(n=3, **kw):
    return {"lang": "en", "guesses": [_guess(i, **kw) for i in range(1, n + 1)]}


def _fields(problems):
    return [p.field for p in problems]


@pytest.fixture
def run(tmp_path):
    ws = tmp_path / "ws"
    ws.mkdir()
    r = RunFolder.create(ws, "chan", TODAY, playbook="organic-video")
    s = state.load(r)
    s.evidence = evidence.GUESS          # the user chose Free (recorded through the guard in real runs)
    state.save(r, s)
    return r


def _checked(run, capsys, data=None):
    path = run.next_version("03_wip", organic_guesses.STEM, "json")
    path.write_text(json.dumps(data or _file()), encoding="utf-8")
    capsys.readouterr()
    code = main(["organic", "guesses", "check", "--run", str(run.path), "--file", "03_wip/" + path.name, "--json"])
    return code, json.loads(capsys.readouterr().out)


def test_a_good_file_passes():
    assert organic_guesses.check(_file(), today=TODAY) == []
    assert organic_guesses.check(_file(source="own_knowledge", url=None), today=TODAY) == []


@pytest.mark.parametrize("change,field", [
    ({"name": "POV hook, rising fast"}, "guesses[0].name"),              # a lifecycle stage is TrendsMesh's
    ({"what": "too late for most brands"}, "guesses[0].what"),
    ({"what": "on 1.2M videos this week"}, "guesses[0].what"),           # a count outside quote
    ({"what": "12 creators used it"}, "guesses[0].what"),
    ({"quote": "1.2M views", "url": None, "source": "own_knowledge"}, "guesses[0].source"),
    ({"url": None}, "guesses[0].url"),                                   # seen somewhere, no link to where
    ({"url": "http://example.com"}, "guesses[0].url"),
    ({"source": "trendsmesh"}, "guesses[0].source"),
    ({"kind": "meme_trend"}, "guesses[0].kind"),
    ({"seen_on": "2026-11-20"}, "guesses[0].seen_on"),
    ({"quote": "rising: 1.2M views"}, "guesses[0].quote"),
])
def test_what_would_pass_a_guess_off_as_data_is_refused(change, field):
    data = _file()
    data["guesses"][0].update(change)
    assert field in _fields(organic_guesses.check(data, today=TODAY))


def test_polish_stage_words_are_refused_too():
    data = _file()
    data["guesses"][0]["what"] = "temat, który rośnie"
    assert "guesses[0].what" in _fields(organic_guesses.check(data, today=TODAY))


def test_count_and_ids():
    assert "guesses" in _fields(organic_guesses.check(_file(n=2), today=TODAY))
    data = _file()
    data["guesses"][1]["id"] = "g1"
    assert "guesses[1].id" in _fields(organic_guesses.check(data, today=TODAY))


def test_a_quote_with_its_link_passes():
    assert organic_guesses.check(_file(quote="1.2M views on the hashtag page"), today=TODAY) == []


def test_the_check_marks_the_file_and_b2_b3_ask_for_it(run, capsys):
    assert organic_research.shortlist_gap(run) is not None and organic_research.evidence_gap(run) is not None
    code, out = _checked(run, capsys)
    assert code == 0 and out["guesses"] == 3
    assert organic_research.shortlist_gap(run) is None and organic_research.evidence_gap(run) is None


def test_a_paid_run_has_no_guesses(tmp_path, capsys):
    (tmp_path / "ws").mkdir()
    paid = RunFolder.create(tmp_path / "ws", "chan", TODAY, playbook="organic-video")
    path = paid.next_version("03_wip", organic_guesses.STEM, "json")
    path.write_text(json.dumps(_file()), encoding="utf-8")
    capsys.readouterr()
    assert main(["organic", "guesses", "check", "--run", str(paid.path), "--file", "03_wip/" + path.name]) == 1
    assert "not on Free" in "".join(capsys.readouterr())
    assert organic_guesses.latest(paid) == {}


def test_a_guess_resolves_to_its_key_and_has_no_videos(run, capsys):
    _checked(run, capsys)
    key, card = organic_research.resolve(run, "g1")
    assert key == organic_guesses.used_key(_guess(1)) and key.startswith("guess-hook-")
    assert card["guess"]["source"] == "creative_center" and card["kind"] == "hook_trend"
    assert organic_research.resolve(run, key) == (key, card)
    assert organic_research.card(run, key)[0] == card
    with pytest.raises(Stop):
        organic_research.videos(run, "g1")
    with pytest.raises(ValueError):
        organic_research.resolve(run, "g9")


def test_the_used_key_is_a_trend_id_and_stable():
    a = organic_guesses.used_key({"kind": "topic_trend", "name": "Zakazane gry  wideo"})
    assert a == organic_guesses.used_key({"kind": "topic_trend", "name": "zakazane gry wideo"})
    assert trends.TREND_ID.fullmatch(a)
    assert organic_research.used_rows([{"trend_id": a, "kind": "topic_trend", "run": "r", "video": "m1"}])


def _proposal(**kw):
    return {"id": "m1", "title": "t", "approach": "Inspire", "trends": [{"id": "g1", "role": "the hook"}],
            "plugin": {"transfer": False, "weak_link": "loose", "series": None, "seed": None}, **kw}


def test_proposals_on_free_name_guesses_without_picks(run, capsys):
    _checked(run, capsys)
    out: list[Problem] = []
    found = organic_proposals._trends(run, _proposal(), "m1", out)
    assert out == [] and list(found) == [organic_guesses.used_key(_guess(1))]
    out = []
    organic_proposals._trends(run, _proposal(trends=[{"id": "g1", "role": "x", "pick": [0, 1]}]), "m1", out)
    assert _fields(out) == ["m1.trends[0].pick"]


def test_no_recreate_on_free(run, capsys):
    _checked(run, capsys)
    out: list[Problem] = []
    found = organic_proposals._trends(run, _proposal(), "m1", out)
    organic_proposals._approach(_proposal(approach="Recreate"), "m1", found, out)
    assert _fields(out) == ["m1.approach"] and "only TrendsMesh" in out[0].what
    out = []
    organic_proposals._approach(_proposal(approach="Inspiracja"), "m1", found, out)
    assert out == []


def test_the_source_line_names_where_never_a_stage():
    words = {"creative_center": "Seen on TikTok Creative Center", "own_knowledge": "My own knowledge, no source"}
    assert organic_guesses.source_line(_guess(1, quote="1.2M views"), words) == \
        "Seen on TikTok Creative Center, 2026-11-13 · 1.2M views"
    assert organic_guesses.source_line(_guess(1, source="own_knowledge", url=None), words) == \
        "My own knowledge, no source"


def test_checked_ideas_on_free_carry_what_trendsmesh_would_add(run, tmp_path):
    """Ideas shown in chat with no page (the user said "skip the page") never reach the proposals check-in, the
    only `tm next` with the notice; the proposals check gives it to whatever shows the ideas next."""
    notice = evidence.NOTICES[organic_guesses.ORGANIC_VIDEO].text
    message, got = organic_proposals.checked_message(run, "03_wip/proposals_v01.json", 6)
    assert got == notice and notice in message
    assert "evidence picks" not in message and "guess" in message
    ws = tmp_path / "paid"
    ws.mkdir()
    paid = RunFolder.create(ws, "chan", TODAY, playbook="organic-video")
    message, got = organic_proposals.checked_message(paid, "03_wip/proposals_v01.json", 6)
    assert got is None and "evidence picks" in message


def test_checked_ideas_say_what_the_stack_leaves_out_and_why(tmp_path, monkeypatch):
    """The stack's hidden types are said at A0 only; a run carried on later (C1) never says them, and a user who wants
    ready AI videos is not told why AI footage and talking characters are missing. The proposals check names them, in
    plain words with their reason and what this setup makes instead, for whatever shows the ideas next."""
    from tm import atlas, organic
    monkeypatch.setattr(atlas, "missing", lambda: None)
    ws = tmp_path / "ws"
    ws.mkdir()
    run = RunFolder.create(ws, "chan", TODAY, playbook="organic-video")
    organic.record_stack(run, replicate="missing", elevenlabs="ok", artifacts="missing", browser="ok")
    message, _ = organic_proposals.checked_message(run, "03_wip/proposals_v01.json", 6)
    assert "AI footage and a talking character are left out of AI videos" in message
    assert "Replicate key" in message and "an animation" in message and "a script to film" in message
    assert "ai_footage" not in message and "talking_character" not in message
    assert "say so in one line" in message and "never pasted in chat" in message
    organic.record_stack(run, replicate="ok", elevenlabs="ok", artifacts="ok", browser="missing")
    message, _ = organic_proposals.checked_message(run, "03_wip/proposals_v01.json", 6)
    assert "An animation is left out of AI videos" in message and "Chrome or Edge" in message
    assert "Replicate" not in message
    organic.record_stack(run, replicate="ok", elevenlabs="ok", artifacts="ok", browser="ok")
    message, _ = organic_proposals.checked_message(run, "03_wip/proposals_v01.json", 6)
    assert "left out" not in message


def test_the_ideas_page_shows_the_guess_and_what_trendsmesh_would_add():
    from tm.run_page import organic_plan
    from tm.run_page.words import tx
    w = {k: tx("organic.proposals." + k, "en") for k in organic_plan.PROPOSAL_UI if k != "needs"} | \
        {k: tx("organic." + k, "en") for k in organic_plan.SHARED_UI}
    it = {"recipe": [], "beats": [], "risks": [], "risk_line": "", "cost": [0, 0], "cost_note": "", "facts": "",
          "why": "", "trends": [{"kind": "Hook", "name": "POV: you finally", "stats": "Seen on TikTok Creative Center, "
                                 "2026-11-13", "role": "the opener", "videos": [], "guess": True,
                                 "url": "https://ads.tiktok.com/x"}]}
    html = organic_plan._proposal_body(it, w)
    assert "What it&#x27;s based on (my guess)" in html or "What it's based on (my guess)" in html
    assert "With TrendsMesh" in html and "— creators · — videos · stage —" in html
    assert "Recreate needs TrendsMesh" in html and ">Guess<" in html
    assert html.count("With TrendsMesh") == 1      # one box per idea, never one per trend


@pytest.mark.parametrize("text,kind", [
    ("rising, 300 creators, 2M views", "stage"), ("Rośnie od tygodnia", "stage"), ("300 creators on it", "count"),
    ("2M views on the hashtag", "count"), ("40% more saves", "count"), ("A POV opener the kids copy", None),
    ("Top 5 fruit", None)])
def test_one_rule_finds_a_stage_or_a_count_in_any_words(text, kind):
    """Issue #170 item 1: the rule `tm organic guesses check` applies to a guess's words, shared by the proposals
    and week checks on Free."""
    assert organic_guesses.as_data(text) == kind


def test_an_ideas_words_on_free_hold_no_stage_and_no_count():
    p = {"title": "POV: you finally", "why": "rising, 300 creators, 2M views", "beats": ["Hook", "2M views on it"]}
    out: list[Problem] = []
    organic_guesses.wording(p, "m1", ("title", "why", "beats"), out)
    assert _fields(out) == ["m1.why", "m1.beats[1]"]
    assert "lifecycle stage" in out[0].what and "Free" in out[0].what
    assert "count" in out[1].what and "source" in out[1].todo


@pytest.mark.parametrize("text", [
    "this hook is still early, catch it now", "viral right now", "a viral dance", "It went viral last week",
    "jeszcze wcześnie", "Trend jest jeszcze wcześnie, łap go", "The trend is early", "an early trend", "We're early on this one",
    "get in early", "in its early stage", "early in its run", "early days for this format", "it is peaking", "The format has peaked",
    "catch it before it peaks", "the sound is near its peak", "a format that is on top right now, growing fastest",
    "the fastest-growing format", "it's still early", "it’s still early", "wciąż wcześnie na ten format",
    "we wczesnej fazie", "wczesny trend", "to wczesny etap", "viralowy hook", "hit viralem", "wiralowe nagranie",
    "wirusowy film z TikToka", "u szczytu popularności", "jest na szczycie popularności", "szczytuje teraz",
    "format osiągnął szczyt", "na topie", "najszybciej rosnący format", "Jeszcze wczes\u0301nie"])
def test_a_stage_word_without_a_number_is_a_stage(text):
    """Issue #170, the live check: early, viral, peaking and their Polish forms say how far along a trend is."""
    assert organic_guesses.as_data(text) == "stage"


@pytest.mark.parametrize("text", [
    "early morning routine", "Wake up early", "It's early morning, the kettle is on", "Still early in the morning: coffee",
    "5 things early risers do", "early bird breakfast", "Finish early on Friday", "early 2000s makeup", "an early-stage startup founder",
    "the early days of our shop", "how viral infections spread", "a viral load test", "an antiviral tea",
    "I don't want to go viral", "How to go viral without dancing", "peak season prices", "the mountain's peak",
    "Peaky hat", "Wstaję wcześnie rano", "jeszcze wcześnie rano, kawa", "wczesny poranek", "za wcześnie na obiad",
    "infekcja wirusowa", "wirusowe zapalenie gardła", "na szczycie góry", "u szczytu schodów", "zdobywam szczyt", "osiągnął szczyt po sześciu godzinach", "this is early on in my career",
    "It's early on a Monday and the gym is empty",
    "Nakładam puder na top", "a surprise on top of the cake", "plants grow faster in water"])
def test_an_everyday_word_is_no_stage(text):
    """The other direction: the same words about a morning, an illness, a mountain or the viewer are fine."""
    assert organic_guesses.as_data(text) is None
