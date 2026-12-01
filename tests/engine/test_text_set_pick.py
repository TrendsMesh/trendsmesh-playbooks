"""The channel's text set picked on the images check-in of its first video (issue #165, item 1): the three sets drawn
on the user's words are one item of the page, one click picks one, and recording it approves that style and saves it
for the channel, so the second video uses it without asking."""

from __future__ import annotations

import json

import pytest

from test_organic_edit import remotion  # noqa: F401  (tm render without Node)
from test_organic_gates import _cli, _decide, _m5, _ready, no_downloads  # noqa: F401
from tm import brand, organic_edit, organic_gates, page, state, text_sets, trend_spool
from tm.stops import Stop

LOOKS = ("outline", "native", "pop")


def _draw(run, capsys, *looks):
    """Each set drawn on the host image, as the agent draws the three the first time: {look: (style, still)}."""
    out = {}
    for look in looks:
        code, got = _cli(capsys, "organic", "text", "look", "--run", str(run.path), "--picture",
                         "03_wip/host_v01_0.png", "--caption", "Sprawdzam, co rośnie", "--overlay", "Jak szukam",
                         "--look", look)
        assert code == 0, got
        out[look] = (got["style"], got["still"])
    return out


@pytest.fixture
def first(tmp_path, remotion, capsys):  # noqa: F811
    run = _m5(tmp_path, picked=False, final=False)
    assert text_sets.for_run(run) is None
    return run, _draw(run, capsys, *LOOKS)


def _data(run, capsys):
    code, out = _cli(capsys, "organic", "page", "gate", "--gate", "images", "--run", str(run.path))
    assert code == 0, out
    return json.loads((run.path / out["data"]).read_text(encoding="utf-8"))


# --- text_sets.take_pick -----------------------------------------------------------------------------

@pytest.mark.private_data
def test_a_pick_that_is_not_the_latest_style_is_made_the_latest_approved_and_saved(first):
    run, drawn = first
    style = drawn["outline"][0]
    got = text_sets.take_pick(run, style, note="ten pierwszy")
    assert got["style"] == "03_wip/text_style_v04.json" and got["picked_from"] == style and got["look"] == "outline"
    assert (run.path / got["style"]).read_bytes() == (run.path / style).read_bytes()
    assert organic_edit.approved_style(run)[0] == got["style"]
    assert state.load(run).checked["text_style"]["look"] == drawn["outline"][1]   # the still the user saw
    saved = text_sets.for_run(run)
    assert saved["look"] == "outline" and saved["note"] == "ten pierwszy" and got["saved"] == saved["file"]
    assert got["owner"] == ["channel", "exampleedu"]


def _brand_inventory(run):
    """What `tm tool site brand` left in the run: the brand's font and its logo, listed in 02_research/brand_v01.json."""
    folder = run.path / "02_research" / "brand"
    folder.mkdir(parents=True, exist_ok=True)
    (folder / "Brand-Bold.ttf").write_bytes(b"\x00\x01\x00\x00 a font")
    (folder / "logo.png").write_bytes(b"\x89PNG logo")
    (run.path / "02_research" / "brand_v01.json").write_text(json.dumps(
        {"fonts": [{"family": "Brand Sans", "files": [{"file": "02_research/brand/Brand-Bold.ttf"}]}],
         "logos": [{"png": "02_research/brand/logo.png", "names_brand": True}]}), encoding="utf-8")


@pytest.mark.private_data
def test_a_pick_is_saved_with_the_brands_font_and_logo_when_the_run_has_them(first):
    """#176 line 74: the save adds them itself; nothing depends on Claude saving the set again."""
    run, drawn = first
    _brand_inventory(run)
    got = text_sets.take_pick(run, drawn["pop"][0], note="pop")
    saved = text_sets.for_run(run)
    assert saved["font"]["family"] == "Brand Sans" and saved["font"]["file"].endswith("/text/brand-bold_v01.ttf")
    assert saved["logo"].endswith("/text/logo_v01.png")
    assert got["brand_files"] == {"font": "02_research/brand_v01.json", "logo": "02_research/brand_v01.json"}
    said = organic_gates.text_set_said({"text_set": got})
    assert "with the brand's font Brand Sans and logo" in said


@pytest.mark.private_data
def test_a_pick_without_the_brands_files_saves_the_set_as_drawn(first):
    run, drawn = first
    got = text_sets.take_pick(run, drawn["pop"][0], note="pop")
    saved = text_sets.for_run(run)
    assert saved["font"] is None and saved["logo"] is None and got["brand_files"] == {}
    assert "brand's font" not in organic_gates.text_set_said({"text_set": got})


@pytest.mark.private_data
def test_a_pick_of_the_latest_style_copies_nothing(first):
    run, drawn = first
    got = text_sets.take_pick(run, drawn["pop"][0], note="pop")
    assert got["style"] == drawn["pop"][0] == "03_wip/text_style_v03.json"
    assert run.latest("03_wip", "text_style", "json").name == "text_style_v03.json"
    assert text_sets.for_run(run)["look"] == "pop"


@pytest.mark.private_data
def test_a_run_naming_no_channel_is_approved_and_not_saved(first, monkeypatch):
    run, drawn = first
    monkeypatch.setattr(text_sets, "owners", lambda run: [])
    got = text_sets.take_pick(run, drawn["native"][0], note="native")
    assert got["saved"] is None and got["owner"] is None and organic_edit.approved_style(run) is not None


@pytest.mark.private_data
def test_a_style_changed_since_it_was_drawn_is_refused(first):
    run, drawn = first
    style = drawn["native"][0]
    sha = organic_edit._sha(run.path / style)
    (run.path / style).write_text("{}", encoding="utf-8")
    with pytest.raises(Stop, match="changed since"):
        text_sets.check_pick(run, style, sha)


# --- the images check-in ------------------------------------------------------------------------------

@pytest.mark.private_data
def test_the_first_videos_images_page_has_the_text_set_item(first, capsys):
    run, drawn = first
    data = _data(run, capsys)
    item = data["items"][-1]
    assert item["id"] == "text-set" and [o["id"] for o in item["options"]] == list(LOOKS)
    assert [o["src"] for o in item["options"]] == [drawn[x][1] for x in LOOKS]
    assert [o.get("pick", False) for o in item["options"]] == [True, False, False]   # the suggested: drawn first
    assert item["label"] == "Zestaw napisów"                                       # the run's page language
    entry = data["plugin"]["items"]["text-set"]
    assert entry["kind"] == "text_set" and entry["files"]["pop"] == drawn["pop"][1]
    assert entry["styles"]["native"]["file"] == drawn["native"][0]
    host = next(it for it in data["items"] if it["id"] == "images-host")
    assert not any(r["src"].startswith("03_wip/text_look") for r in host["refs"])   # shown once, as the item
    assert any(line.startswith("Zestaw napisów = text-set: accept") and "native" in line
               for line in organic_gates.chat_answers(data))


@pytest.mark.private_data
def test_with_a_saved_set_or_fewer_than_three_drawn_there_is_no_text_set_item(tmp_path, remotion, capsys):  # noqa: F811
    run = _m5(tmp_path, picked=False, final=False)
    _draw(run, capsys, "outline", "native")
    data = _data(run, capsys)
    assert [it["id"] for it in data["items"]] == ["images-host"]
    assert sum(r["src"].startswith("03_wip/text_look") for r in data["items"][0]["refs"]) == 2
    _draw(run, capsys, "pop")
    text_sets.save(trend_spool.workspace_of(run), "channel", "exampleedu", look="pop", run=run, note="pop")
    assert [it["id"] for it in _data(run, capsys)["items"]] == ["images-host"]


@pytest.mark.private_data
def test_a_choice_alone_is_the_pick_and_accept_alone_takes_the_suggested_set(first, capsys):
    run, _ = first
    data = _data(run, capsys)
    rows = organic_gates._rows(data, {"text-set": {"choice": "native"}})
    assert (rows["text-set"]["action"], rows["text-set"]["choice"]) == ("accept", "native")
    rows = organic_gates._rows(data, {"text-set": {"action": "accept"}})
    assert rows["text-set"]["choice"] == "outline"
    rows = organic_gates._rows(data, {"images-host": {"choice": "host_v01_1"}})
    assert rows["images-host"]["action"] is None                     # an image's choice alone stays undecided


@pytest.mark.private_data
def test_the_pick_in_chat_approves_and_saves_the_set(first, capsys):
    run, drawn = first
    _ready(run, capsys, "gate_images", "images")
    chat = run.path / "03_wip" / "chat_gate.txt"
    chat.write_text("text-set: akceptuj; wybór: pop; uwaga: ten jest najżywszy\n", encoding="utf-8")
    code, out = _decide(run, capsys, "gate_images", "--text", "03_wip/chat_gate.txt")
    assert code == 0, out
    assert out["text_set"]["look"] == "pop" and out["text_set"]["saved"].endswith("text_style_v01.json")
    saved = text_sets.for_run(run)
    assert saved["look"] == "pop" and saved["note"] == "ten jest najżywszy"
    assert organic_edit.approved_style(run)[0] == drawn["pop"][0]


@pytest.mark.private_data
def test_a_pick_whose_style_changed_stops_before_anything_is_written(first, capsys):
    run, drawn = first
    _ready(run, capsys, "gate_images", "images")
    (run.path / drawn["native"][0]).write_text("{}", encoding="utf-8")
    chat = run.path / "03_wip" / "chat_gate.txt"
    chat.write_text("text-set: accept; choice: native\n", encoding="utf-8")
    code, out = _decide(run, capsys, "gate_images", "--text", "03_wip/chat_gate.txt")
    assert (code, out["status"]) == (2, "stop") and "changed since" in out["message"]
    assert run.latest("03_wip", "decisions_gate_images", "json") is None
    assert text_sets.for_run(run) is None


@pytest.mark.private_data
def test_a_dropped_or_undecided_text_set_saves_nothing(first, capsys):
    run, _ = first
    _ready(run, capsys, "gate_images", "images")
    chat = run.path / "03_wip" / "chat_gate.txt"
    chat.write_text("images-host: accept; choice: host_v01_0\n", encoding="utf-8")
    code, out = _decide(run, capsys, "gate_images", "--text", "03_wip/chat_gate.txt")
    assert code == 0, out
    assert out["text_set"] is None and text_sets.for_run(run) is None


# --- the brand's set, when the channel has none of its own (the live check of 25 November) --------------

STORE = {"schema": "brand/1", "kind": "brand", "brand": "Pet Store", "stands_for": "Calm pets at home.",
         "tone": ["warm", "plain", "dry"], "off_limits": [], "off_limits_asked": True, "claims": [],
         "competitors": [], "guide": {"source": "none", "where": ""}, "drafted_from": ["landing"],
         "confirmed": None, "catalog": {"products": [{"name": "Fountain", "packshot": None, "problems": []}]}}


def _brand_set(run, look="pill", accent="#1A237E"):
    """The channel sells Pet Store, whose set an earlier Create an ad run saved; the channel has none."""
    from exampleedu import PROFILE

    ws = trend_spool.workspace_of(run)
    brand.save(ws, STORE, run=None)
    brand.save(ws, {**PROFILE, "store": "Pet Store", "product_role": "incidental"}, run=None)
    text_sets.save(ws, "brand", "Pet Store", look=look, accent=accent, run=run, note="the ad's set")


def _look(run, capsys, *more):
    code, got = _cli(capsys, "organic", "text", "look", "--run", str(run.path), "--picture", "03_wip/host_v01_0.png",
                     "--caption", "Sprawdzam, co rośnie", "--overlay", "Jak szukam", *more)
    assert code == 0, got
    return got


def _organic(tmp_path, lang=None):
    """An organic run at its images check-in, its host image made (no private data)."""
    from test_run_page_organic import _new, _pack, _record, _to
    from tm import config, organic_config

    run = _new(tmp_path)
    cfg = {**organic_config.defaults(), "channels": ["exampleedu"]}
    if lang:
        cfg["languages"] = {**cfg.get("languages", {}), "working": lang, "market": lang}
    config.save(run, cfg)
    _pack(run)
    _record(run, "host", 1, ["host_v01_0.png", "host_v01_1.png"])
    _to(run, "images")
    return run


def _item(run):
    data = organic_gates.gate_json(run, "images")
    return data, next((it for it in data["items"] if it["id"] == "text-set"), None)


def test_a_look_with_only_the_brands_set_draws_it_and_two_others(tmp_path, remotion, capsys):  # noqa: F811
    run = _organic(tmp_path)
    _brand_set(run)
    got = _look(run, capsys)
    assert got["text_set_kind"] == "brand" and got["look"] == "pill"
    assert [b["look"] for b in got["beside"]] == [x for x in text_sets.suggest_looks(text_sets.channel_type(run))
                                                 if x != "pill"][:2]
    assert run.latest("03_wip", "text_style", "json").name == got["style"].split("/")[1]   # the brand's: the latest
    for b in got["beside"]:                               # the other sets in the brand's own colour
        assert json.loads((run.path / b["style"]).read_text(encoding="utf-8"))["accent"] == "#1A237E"
    assert "brand's set" in got["message"] and '"Text set"' in got["message"]


def test_the_images_stage_offers_the_brands_set_first_and_picked(tmp_path, remotion, capsys):  # noqa: F811
    run = _organic(tmp_path)
    _brand_set(run)
    got = _look(run, capsys)
    data, item = _item(run)
    assert [o["id"] for o in item["options"]] == ["pill", *[b["look"] for b in got["beside"]]]
    assert [o.get("pick", False) for o in item["options"]] == [True, False, False]
    assert item["options"][0]["src"] == got["still"]
    pl = data["lang"] == "pl"
    assert item["options"][0]["badge"] == ("zestaw Twojej marki" if pl else "your brand's set")
    assert not any(o.get("badge") for o in item["options"][1:])
    line = next(x for x in organic_gates.chat_answers(data) if "text-set: accept" in x)
    assert f"pill ({item['options'][0]['badge']})" in line
    host = next(it for it in data["items"] if it["id"] == "images-host")
    assert not any(r["src"].startswith("03_wip/text_look") for r in host["refs"])   # shown once, as the item


def test_the_family_set_of_an_animation_is_one_of_the_two_beside_the_brands(tmp_path, remotion, capsys):  # noqa: F811
    run = _organic(tmp_path)
    _brand_set(run)
    from tm import manifest
    item = run.path / "03_wip" / "m5"
    item.mkdir(parents=True, exist_ok=True)
    (item / "prompt_v01.txt").write_text("the build prompt", encoding="utf-8")
    manifest.record(run, "03_wip/m5/prompt_v01.txt", "03_wip", "tm organic atlas-prompt",
                    params={"style": "04 whiteboard", "storyboard": True, "animation": False, "layout": False})
    got = _look(run, capsys, "--item", "m5")
    assert [b["look"] for b in got["beside"]][0] == "marker" == got["family_look"] and len(got["beside"]) == 2
    assert got["suggestion"]["style"] == got["beside"][0]["style"]
    _, page_item = _item(run)
    assert [o["id"] for o in page_item["options"]][:2] == ["pill", "marker"] and len(page_item["options"]) == 3


def test_another_set_drawn_by_the_agent_never_pushes_the_brands_out(tmp_path, remotion, capsys):  # noqa: F811
    """The agent adds `native` for a UGC channel after the three: the brand's set is still first, the newest two beside."""
    run = _organic(tmp_path)
    _brand_set(run)
    got = _look(run, capsys)
    more = [x for x in ("native", "karaoke", "quiet") if x not in {b["look"] for b in got["beside"]}]
    for look in more:
        assert _look(run, capsys, "--look", look)["beside"] == []          # a set asked for is drawn alone
    _, item = _item(run)
    assert item["options"][0]["id"] == "pill" and item["options"][0]["pick"] and len(item["options"]) == 3
    assert [o["id"] for o in item["options"]][1:] == more[-2:]


def test_the_brands_set_not_drawn_yet_is_no_item(tmp_path, remotion, capsys):  # noqa: F811
    run = _organic(tmp_path)
    _brand_set(run)
    _look(run, capsys, "--look", "native")
    assert _item(run)[1] is None


def test_a_channels_own_set_still_has_no_item_and_draws_alone(tmp_path, remotion, capsys):  # noqa: F811
    run = _organic(tmp_path)
    _brand_set(run)
    text_sets.save(trend_spool.workspace_of(run), "channel", "exampleedu", look="pop", run=run, note="pop")
    got = _look(run, capsys)
    assert got["text_set_kind"] == "channel" and got["look"] == "pop" and got["beside"] == []
    assert _item(run)[1] is None


def test_no_set_at_all_still_takes_the_three_the_agent_draws(tmp_path, remotion, capsys):  # noqa: F811
    """The path with neither a channel's nor a brand's set is as it was: the default alone, three sets one call each,
    the first drawn picked, no mark."""
    run = _organic(tmp_path)
    got = _look(run, capsys)
    assert got["beside"] == [] and got["text_set"] is None and got["look"] == "outline"
    assert _item(run)[1] is None                                       # one set drawn: the still beside each item
    run = _organic(tmp_path / "two")
    _draw(run, capsys, *LOOKS)
    _, item = _item(run)
    assert [o["id"] for o in item["options"]] == list(LOOKS) and item["options"][0]["pick"]
    assert not any(o.get("badge") for o in item["options"])


def test_the_question_says_the_brands_set_is_picked(tmp_path, remotion, capsys):  # noqa: F811
    from tm import i18n

    run = _organic(tmp_path)
    _brand_set(run)
    _look(run, capsys)
    data, item = _item(run)
    for lang in ("en", "pl"):
        assert i18n.table(lang)["organic.gate.q_text_set_brand"] != i18n.table(lang)["organic.gate.q_text_set"]
    assert item["question"] == i18n.table(data["lang"])["organic.gate.q_text_set_brand"]


def test_one_click_accepts_the_brands_set_for_the_channel(tmp_path, remotion, capsys):  # noqa: F811
    """Accept alone, no choice clicked: the brand's set is approved and saved for the channel, whose next video then
    uses it without asking; the brand's own set is unchanged."""
    from test_run_page_organic import _answered, _ask, _html
    from tm import run_page
    from tm.cli import main

    run = _organic(tmp_path)
    _brand_set(run)
    got = _look(run, capsys)
    now = _html(run, run_page.build(run, _ask(run, "images"))).split('<section class="decision"')[0]
    assert now.count('name="ovc-text-set"') == 3
    one = now.split('name="ovc-text-set"')[1]
    assert 'value="pill"' in one and " checked" in one.split(">")[0]
    assert ("your brand&#x27;s set" in one or "your brand's set" in one or "zestaw Twojej marki" in one)
    _answered(run, "images", "images_v01", "accept", actions={"images-host": "accept", "text-set": "accept"},
              choices={"images-host": "host_v01_0"})
    assert main(["page", "decision", "images", "--run", str(run.path), "--record", "--json"]) == 0
    out = json.loads(capsys.readouterr().out)
    assert "text set is now pill" in out["message"]
    ws = trend_spool.workspace_of(run)
    saved = text_sets.latest(ws, "channel", "exampleedu")
    assert saved["look"] == "pill" and saved["accent"] == "#1A237E"
    assert organic_edit.approved_style(run)[0] == got["style"]
    assert len(list((ws / "library/brands/pet-store").glob("text_style_v*.json"))) == 1
    assert _look(run, capsys)["beside"] == []                          # the next one: the channel's own, not asked


def test_tm_brand_text_style_show_says_the_set_is_the_brands(tmp_path, remotion, capsys):  # noqa: F811
    run = _organic(tmp_path)
    _brand_set(run)
    code, out = _cli(capsys, "brand", "text-style", "show", "--run", str(run.path))
    assert code == 0 and out["text_style"]["kind"] == "brand" and out["asks"] is True
    assert "brand's" in out["message"] and "Text set" in out["message"]


# --- the run page ---------------------------------------------------------------------------------------

def test_one_click_on_the_run_pages_text_set_saves_it_for_the_channel(tmp_path, remotion, capsys):  # noqa: F811
    from test_run_page_organic import _answered, _ask, _html, _new, _pack, _record, _to
    from tm import config, organic_config, run_page
    from tm.cli import main

    run = _new(tmp_path)
    config.save(run, {**organic_config.defaults(), "channels": ["exampleedu"]})
    _pack(run)
    _record(run, "host", 1, ["host_v01_0.png", "host_v01_1.png"])
    _to(run, "images")
    _draw(run, capsys, *LOOKS)
    built = run_page.build(run, _ask(run, "images"))
    now = _html(run, built).split('<section class="decision"')[0]
    assert now.count('name="ovc-text-set"') == 3
    _answered(run, "images", "images_v01", "accept", actions={"images-host": "accept"},
              choices={"images-host": "host_v01_0", "text-set": "native"})
    assert main(["page", "decision", "images", "--run", str(run.path), "--record", "--json"]) == 0
    out = json.loads(capsys.readouterr().out)
    assert "text set is now native" in out["message"]
    assert text_sets.for_run(run)["look"] == "native"
    assert organic_edit.approved_style(run)[0] == "03_wip/text_style_v04.json"     # the pick, made the latest
    assert page.awaiting(run, run_page.PAGE) is None
