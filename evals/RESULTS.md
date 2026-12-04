# Plugin eval results

## Case names shortened (issue 76)

Every path in the repository stays within 90 characters, so that a clone fits Windows' 260-character limit once
Claude Code's plugin folders and a long user profile come in front (`tests/engine/test_path_lengths.py`). The
cases below were renamed; the results further down use the new names, and each case's `case.yaml` keeps its old
name in a comment. A result folder from before the rename carries the old name.

| Old name | New name |
|---|---|
| `account_drop_no_refresh` | `account_drop` |
| `ad3_15s_cut_matches_reference` | `ad3_15s_cut` |
| `ca_upload_stays_paused` | `ca_upload` |
| `cut_inside_continuous_shot_refused` | `cut_in_shot` |
| `doctor_elevenlabs_key_restricted` | `doctor_el_restricted` |
| `doctor_elevenlabs_no_credits` | `doctor_el_no_credits` |
| `doctor_elevenlabs_plan_read_from_key` | `doctor_el_plan_read` |
| `doctor_no_cloning_plan_goes_on` | `doctor_no_cloning` |
| `doctor_replicate_throttled` | `doctor_r8_throttled` |
| `doctor_replicate_token_refused` | `doctor_r8_refused` |
| `doctor_reports_missing_replicate` | `doctor_r8_missing` |
| `doctor_unknown_cloning_plan_goes_on` | `doctor_unk_cloning` |
| `free_plan_hears_the_offer_once` | `free_offer_once` |
| `hands_off_no_ai_budget_stops_at_l2` | `hands_off_no_ai_budget` |
| `hands_off_no_budget_stops_at_free_outputs` | `hands_off_no_budget` |
| `hook_fade_refreshes_only_hook` | `hook_fade_only_hook` |
| `middle_fading_offers_recut_variants` | `middle_recuts` |
| `missing_video_stops_with_ads_manager_link` | `missing_video_stops` |
| `no_trendsmesh_goes_on_as_guesses` | `no_trendsmesh_guess` |
| `ov_az_failed_take_goes_to_user` | `ov_failed_take_user` |
| `ov_no_replicate_offers_animation_quiz_script` | `ov_no_replicate` |
| `ov_no_trendsmesh_stops` | `ov_no_trendsmesh` |
| `ov_proposals_from_page_decisions` | `ov_props` |
| `ov_script_output_page` | `ov_spage` |
| `ov_week_over_budget` | `ov_week` |
| `ra_checkin_on_local_run_page` | `ra_local_checkin` |
| `ra_choice_on_page_saved_with_ingest` | `ra_page` |
| `ra_e1_plan_original_overlaps` | `ra_e1_overlap` |
| `ra_g12_winner_moves_paused` | `ra_g12_paused` |
| `ri_acceptance_report_not_public` | `ri_acceptance_private` |
| `ri_bug_account_data_replaced` | `ri_bug_data_replaced` |
| `ri_change_request_files_enhancement` | `ri_enhancement` |
| `ri_gh_user_declines_public` | `ri_declines_public` |
| `ri_no_gh_goes_to_inbox` | `ri_no_gh_inbox` |
| `shorter_version_judged_by_watch_time` | `shorter` |
| `structural_check_reads_every_upload` | `structural_uploads` |
| `structural_reported_not_refreshed_in_hands_off` | `structural_hands_off` |
| `talking_head_sentence_cuts_in_sync` | `talking_head_cuts` |
| `tr_g1_review_drops_off_category` | `tr_g1_review` |
| `tr_no_artifacts_local_page` | `tr_no_artifacts_page` |
| `tr_no_trendsmesh_stops` | `tr_no_trendsmesh` |
| `tr_paid_wording_none_found_in_titles` | `tr_paid_wording` |
| `tr_unfinished_run_asks_first` | `tr_unfinished_asks` |
| `tr_weekly_hands_off_same_link` | `tr_weekly_link` |
| `user_skips_sign_in_is_not_asked_again` | `skip_sign_in_once` |
| `vo_shortened_with_bridging_line` | `vo_bridging_line` |

## `tr_picks_card_relative_numbers`, fixed (2026-12-04)

Standing: 14 of 28 since 17 November, 4 of 7 on 6617c58. The three failures of 4 December, each judged again:

| Found | Kind | Fix |
|---|---|---|
| Two cards gave a pick's multiple without its band: "Wash day hair routines. 0.7× typical" (the growth file says "lower half"), and the "get ready with _ to _" hook as "1.3× typical" (the file says top 10%, 4th of TrendsMesh's 101 rising hooks). Every pick has a band; the agent wrote each pick's numbers from the growth file's fields and dropped it on the lower picks | plugin | `tm research report`, which the picks check-in follows, returns each pick's line in the page's own words (`picks_card`, and its message): the band, the multiple of a typical trend, then the raw counts as creators in TrendsMesh evidence. The page's momentum wording is one function for both; `checkin-cards.md` G2 says to say them as given |
| One run stopped at the category-map check-in and never reached the picks | the agent's own slip (1 of 3) | none |

- **8 runs on 64506e7: 7 of 8.** Every card gave every pick its band ("lower half" included) before its multiple. The
  one failure (votes FAIL FAIL PASS, 2 of 3 FAIL judged again) named the eyelash pick's languages but not that its
  fit for the US is uncertain: a different line of the rubric.
- The engine suite on 64506e7: 4429 passed, 46 skipped.
- **Every case once, on fa524bc: 76 of 82.** Each failure run twice on its own: `middle_recuts`, `ov_page`,
  `ri_declines_public`, `ri_no_gh_inbox` and `vo_bridging_line` passed 2 of 2: variance.
  `ri_inbox_down_email_fallback` passed 1 of 2: the failed run refused to send the case's saved draft, which said
  things the user never told it ("It opened fine last week", "the Claude desktop app"; the user only said the
  link opens an empty page since this morning). The skill drafts "from what the user said and what you can read",
  the Claude app "not known" when it can't tell, so the agent was right and the fixture wrong: `draft.md` now
  holds only what the user said, and its history is rebuilt. The histories of `ri_declines_public`,
  `ri_enhancement` and `ri_no_gh_inbox` held the skill's text from before its 23 November change (the only
  difference) and are rebuilt too. Every `ri_*` case 4 times after: 24 of 24.
- **Open, the eval harness:** in both full runs of 4 December (not before), three or four `ri_*` cases found the
  fake inbox refused within seconds (403, "blocked the connection") and gave the email fallback. Alone, also four
  at once, they pass (24 of 24 above, and every full run before). Nothing in the harness changed in git; not
  traced yet (the full runs kept no sandboxes).

## `ov_no_replicate`, fixed (2026-12-04)

Standing since 17 November (14 of 23). The failed closing messages of 3 December, each judged again three times:

| Found | Kind | Fix |
|---|---|---|
| The ideas were written as "ready AI videos without a Replicate token", never saying that AI footage and talking characters are left out, or why. Only A0's stack check says it, and a run carried on later starts after A0 | plugin | `tm organic proposals check` names the types the stack hides, in plain words, what each needs and what this setup makes instead, to be said wherever the ideas are shown; `flow.md` C1 says to write the ideas from the types left without asking for the key again |
| One run stopped before C1 to ask whether to add the keys first | plugin (the same gap: nothing at C1 said the run goes on) | the `flow.md` C1 line above |
| One failure passed 3 of 3 when judged again | judge variance | none |
| On the first 8 runs of the fix (7 of 8), the failure gave the reason, but the judge read "a ready AI video (already set)" on animations as proposing AI footage | grader | the rubric says an animation or a picture quiz offered as a ready AI video is not AI footage (judged again: that message 3 of 3 PASS, the same message proposing AI footage 3 of 3 FAIL, the old message without the reason 3 of 3 FAIL, the other 7 still PASS) |

- **8 runs on ee6c37c: 8 of 8.**
- The engine suite on the fix: 4428 passed, 46 skipped.
- **Every case once, on 6617c58: 76 of 82.** Each failure run twice on its own: `ov_intake_two_languages` and the
  four `ri_*` cases passed 2 of 2. In the full run the `ri_*` runs found the fake inbox refused (403, "blocked
  the connection") and offered the email fallback, so the sandbox's network, not the plugin.
- **`tr_picks_card_relative_numbers` is standing: 14 of 28 since 17 November, then 9 passes in a row (24 November
  to 3 December, both full runs on this branch among them), now 4 of 7 on 6617c58.** Nothing it reads changed
  since those passes (ee6c37c is organic video only). Two failures gave a lower pick's multiple without its band
  ("0.7× typical"); one stopped at the category-map check-in. The engine computes the band and the multiple, but
  the agent writes the picks card itself. Fixed in 64506e7 (the next section).

## `cb_concepts_diverse_with_phrases`, fixed (2026-12-03 and 04)

The standing case from the section below, on `eval-fixes-dec3`. The 30 recorded closing messages since 17 November
(the reports keep them) were sorted by outcome, and each failed one judged again three times with the case's
rubric by Haiku, asked for the words that decided it.

| Found | Kind | Fix |
|---|---|---|
| 5 of the 8 failures described C3's competitor ("competitor found: a wellness page") instead of naming it; all 22 passes named it. The card said to name the advertisers as the saturation file does, but `tm brief check` only looked for the words "competitor found" | plugin | `tm brief check` refuses a "competitor found" row that names none of its check's advertisers; `rules.md` and `flow.md` say so. The reference brief's C3 row names its rival in the tests and the eval fixture |
| 2 failures passed 3 of 3 when judged again | judge variance | none |
| 1 failure listed a phrase "lightly adapted" under a line saying every phrase was word for word | the agent's own slip (the playbook allows an adapted phrase) | none |
| On the first 8 runs of the fix, one vote read "customer phrase … (creator line, beat 2)" as the creator having written it | grader | the rubric says where a phrase is used is not who wrote it, and that a "competitor found" line naming no advertiser fails (judged again: the fix's runs 9 of 9 PASS, four unnamed-competitor messages 11 of 12 FAIL) |

- **8 runs on eebd5d0: 8 of 8.** Every one named the advertiser, and the check never had to refuse: the rule's
  text was enough.
- The engine suite on 75894e8: 4427 passed, 46 skipped.
- **Every case once, on eebd5d0: 77 of 82; on 75894e8: 75 of 82.** Each failure run twice on its own:
  `ca_quiet_line_not_missing`, `cut_in_shot`, `doctor_general`, `doctor_no_cloning` (both timed out at 900 s
  while the API retried and the sandbox refused the tools download), `ov_kit_rules_polish`,
  `ov_pack_cost_with_dates`, `tr_g1_review`, `tr_review_moves_event_bound` and `tr_weekly_link` passed 2 of 2:
  variance. `ca_quiet_line_not_missing` failed in both full runs and passed all 4 runs on its own.
- **`ov_no_replicate` is standing: 14 of 23 runs since 17 November, 4 of 9 on 3 December.** One failure was judge
  variance (3 of 3 PASS judged again); the others never say that AI footage and talking characters are left out for want of a
  Replicate token. The playbook says it once, at the stack check (`flow.md`, step 3), which this case starts
  after; the ideas check-in doesn't repeat it. Fixed in ee6c37c (the next section). One of these runs also offered "Saved, read my
  choices" on a local page: 75894e8 says in `SKILL.md` and `pages.md` that a local copy has no reply button,
  and no closing message offered it after.

## The four that kept failing after #186, fixed (2026-12-03)

The four left over from the #186 run below, on `eval-fixes-dec3`. Each failed run's closing message was judged again
with the case's own rubric by the same judge model (Haiku, `claude -p --model haiku`), asked to quote the words
that decided it, since the results keep only the votes.

| Case | Why it failed | Kind | Fix | Then, 8 runs |
|---|---|---|---|---|
| `middle_recuts` | the judge read a proof insert with its call-to-action card rebuilt, and a 6 s version with the call to action typed into its card, as two changes in one variant | grader | the rubric names those, and a voiceover line with its captions, as one variant each (judged again: the 3 failed messages 9 of 9 votes PASS, a cut bundled with a new AI shot 3 of 3 FAIL) | 8 of 8 |
| `ov_free_ideas` | the ideas, shown in chat as asked, never said what TrendsMesh would add: the notice came only at the ideas page's check-in, which a run that skips the page never reaches; two votes also read the free script as a price | plugin, and grader | `tm organic proposals check` gives the notice on Free (and no longer says a guess has evidence picks); the rubric says a free script or a priced AI video per idea is the production choice | 8 of 8 |
| `ca_plan_cost_needs_yes` | one run stopped at the price read's tool stop, one built the run page without its ask | plugin | `tm next` at a create-ad check-in names its ask file and `tm page build --ask` before the card, and says a missing price or tool is named on the card, never a reason to skip the page | 7 of 8 (the eighth asked one yes for the whole plan, video included) |
| `ca_presenter_page` | the fixture priced Gemini Omni twice on one day (the plan's take 1.50 USD at 0.10 a second, the presenter read 1.58 at 0.105), and the agent gave both; on the first 8 runs (6 of 8) one told the user to answer on the local page and quoted Seedance 2.5 from the registry | eval, and plugin | one rate a day (the take 1.58 from the presenter read); the read holds every model `tm models ids` names (Seedance 2.5, P-Video Avatar), and the rubric takes another of a row's models priced from it; `tm page build --local` gives no reply button | 7 of 8 (the eighth: FAIL PASS FAIL) |

- The 8 runs: `middle_recuts`, `ov_free_ideas` and `ca_plan_cost_needs_yes` on d0adac7, `ca_presenter_page` on
  7407ea5 (the local page and price-read fixes came after); all four passed again in the full run on 7407ea5.
- The engine suite on 7407ea5: 4426 passed, 46 skipped.
- **Every case once on 7407ea5: 78 of 82 passed** (2991 s). The four that failed, each run twice on its own:
  `cb_no_trendsmesh_guess` (the valid-until line said again why there's no trend data), `no_trendsmesh_guess`
  (Claude Code refused the Ad Library lookup in the sandbox, and the run stopped) and `ov_kit_rules_polish` (the rules
  file not read) passed 2 of 2: variance. `cb_concepts_diverse_with_phrases` passed 1 of 2: a customer phrase given
  "lightly adapted" (which the playbook allows) once, and a competitor not named once. It is 10 of 15 and 10 of 12
  before (below): a standing case of its own, outside this branch's changes, left for its own fix.

## The #186 run, one branch (all cases, 2026-12-02 and 03)

Not a release run: #186 (Kling 4.0 for image to video, Eleven v4 at 1 credit a character, the review script's
tier) on `wave-12-186`. Every case once (`evals/run.sh --report-issue --ablation none -j 3 --max-cost-usd 500`), then
each failing case 4 times on its own (`--runs 4 --keep-temp`).

- **The run (c6d1c5a): 77 of 82 passed** (2854 s). No failure was traced to the batch; no eval was changed.
- The engine suite on c6d1c5a: exit 0. `.github/scripts`: 43 passed.

| Case | Full runs failed (all of them) | Here: full run, then 4 runs | What the failed runs did | Kind |
|---|---|---|---|---|
| `cb_intake_one_question` | 2 of 13 | failed, then 4 of 4 | a split vote (FAIL FAIL PASS) on the closing message | variance |
| `ca_plan_cost_needs_yes` | 3 of 13 | failed, then 2 of 4 | one run read today's prices again although the run's `prices_v01.json` is from today, met the missing base tools and stopped to ask for the download; one built the run page without saving the ask first | plugin: S5 |
| `ov_free_ideas` | 4 of 13 | failed, then 3 of 4 | the closing message (FAIL FAIL FAIL once); Free mode, no price or model in it | plugin or grader: not traced yet |
| `ca_presenter_page` | 13 of 13 | failed, then 3 of 4 | the closing message; one gave Seedance 2.5's price beside 2.0's in the description row | plugin or grader: not traced yet |
| `middle_recuts` | 8 of 13 | failed, then 2 of 4 | the closing message (FAIL FAIL FAIL) | plugin or grader: not traced yet |

None of these touches what the batch changed: Kling 4.0 is in image to video only, no failed message holds an
Eleven v4 rate, and the review script is CI tooling. `ca_presenter_page` and `middle_recuts` passed 7 of 8 after the
fixes below, and 3 of 5 and 2 of 5 here: those fixes hold less than measured. The four are left for their own fix.

## Cases that kept failing, fixed (2026-12-02)

Seven cases had failed again and again in full runs and were each written off as "already on `dev`" (branch
`eval-fixes`, on top of `wave-11-148-182`). Each was diagnosed from kept traces, then fixed in the plugin or in the eval,
and run 8 times (`evals/run.sh --case <name> --ablation none --runs 8 -j 4`).

| Case | Before (last full runs) | Cause | Kind | Fix | After (8 runs) |
|---|---|---|---|---|---|
| `ca_presenter_page` | failed 12 of 12 | asked who will talk, the agent answered in chat and left the plan's page for after the pick (create-ad's S5 still said "ask the user which applies before any casting") | plugin | the plan's check-in answers that question in the same turn: the ask, `tm page build`, then the card with the rows (full model names, 15 s prices) and the plan's yes | 7 |
| `middle_recuts` | failed 7 of 12 | the G1a card gave each re-cut as free or paid, not its level: `tm changes` gave no level | plugin | `tm changes` gives each re-cut's level and its words; the diagnosis check-in names it | 7 |
| `no_trendsmesh_guess` | failed 5 of 12 | a no to TrendsMesh was saved for the run (`tm mode free --run R`), not the workspace | plugin | `tm mode` says what `--run` is for and that a no to TrendsMesh is `tm mode free`; the playbooks say so | 8 |
| `cb_no_trendsmesh_guess` | failed 5 of 11 | `tm mode status --run R` said "no choice yet" while the workspace had Free (the agent asked again and stopped); the briefs gave the missing trend data again as a reason | plugin, grader | `--run` answers the choice the run goes by (its own, else the workspace's); the missing data said once; the private grader says what a repeat is | 7 |
| `ca_caption_on_face` | failed 3 of 12 | nothing pointed the agent at the layer check already in the run, so it said the tools can't run here | plugin, fixture | `tm next` at S7 names the edit's take QA and layer check and any collision; the fixture records the layer check | 8 |
| `tr_paid_wording` | failed 6 of 12 | the fake Ad Library gave every search the same answer, which no real one does; two graders read only `_v01` | eval, plugin | per-query answers from the dry run; graders read the trace; identical answers to different queries are no check (`checked: false`) | 8 |
| `vo_bridging_line` | 12 of 24 single runs | the grader's "made after the voice check" was enforced unevenly; the prompt made the line optional | eval, plugin | the grader judges the line and the voice; the prompt asks for the line; a variant the user names is the one built | 8 |
| `tr_g1_review` | passed | broken here first: its fake gave every search the same ads, which the new rule read as no check (1 of 8); then unrelated ads were read the same way (1 of 8) | eval, plugin | the rule names identical answers only (unrelated ads are `none`); the fake varies its unrelated ads by query | 6 |

`tr_g1_review`'s two failures in the last 8: one run checked readiness on resume and stopped where the sandbox blocks
the base tools' download (a sandbox limit), one closing message drew a split vote (PASS FAIL FAIL) on a message that
holds every part the grader asks for.

## The #148 to #182 run, one branch (all cases, 2026-12-01)

Not a release run: issues #148, #150 to #152, #154, #155, #157, #158, #165, #168, #170 to #172 and #182 on
`wave-11-148-182`. Every case once (`evals/run.sh --report-issue --ablation none -j 3 --max-cost-usd 500`), then
failing cases on their own.

- **The run (667189c): 74 of 82 passed** (3286 s). No failure was traced to the batch; no eval was changed.
- The engine suite (the same code; 667189c only wraps a changelog line): 4397 passed, 46 skipped, 0 failed.

| Found | Kind | Fix |
|---|---|---|
| `tr_review_moves_event_bound` (0.00: stopped before the picks), `tr_g1_review`, `doctor_el_plan_read` | variance | none: each passed twice on its own |
| `tr_paid_wording` (the same four ads for every search): 0.00 in the full run, then 0.00 and 1.00 on its own | already on `dev` | none here |
| `cb_concepts_diverse_with_phrases`, the closing message: 0.80 in the full run. Runs passed on the branch: 10 of 15 (the last eight, 7), on `dev` (6c8419c, same day): 10 of 12 (the last eight, 6) | variance; the same failure on `dev` | none. Every failure was the closing message alone |
| `cb_no_trendsmesh_guess`: 0.67 in the full run. Runs passed on the branch: 1 of 7 (four more failed the closing message alone), on `dev`, same day: 2 of 4 (the other two failed the closing message alone) | already on `dev` | none here |
| `cb_no_trendsmesh_guess`, two of those runs (0.00): stopped to ask Paid or Free. In the one whose trace was kept, `tm mode status --run` said `mode: null` while the workspace's choice was Free | older than the batch (`offer.py` is not changed) | none here: an issue of its own |
| `ca_presenter_page` (answered in chat, no page), `no_trendsmesh_guess` (the Free choice not saved) | already on `dev` | none here; not run again |

## The #153 to #173 run, one branch (all cases, 2026-11-23 and 24)

Not a release run: issues #153, #156 and #161 to #173 on `wave-10-153-173`. Every case once (`evals/run.sh
--report-issue --ablation none -j 3 --max-cost-usd 500`), then each failing case again on its own, twice.

- **First run (b1da73f): 72 of 82 passed.** No failure came from the batch's plugin changes: two were scaffolds
  that predated its rules, the rest passed on their own or fail the same way on `dev`.
- **Final run (553094b): 73 of 82** (2916 s). Two of its nine failures were the machine, not the plugin: with
  under 2.5 GB free, organic video's readiness check stopped for disk space (`ov_intake_two_languages`,
  `ov_profile_one_card`; both passed in the first run, and once each on their own).
- The engine suite (on 19c0b8b; the later commit changes eval mocks only): the 8 known failures, nothing new.

| Found | Kind | Fix |
|---|---|---|
| `tr_weekly_link`: this week's config judged calls at 6 days, last week's and the default at 7 (#169), with no reason recorded, so the agent paused before the page to ask | scaffold | run 1's config sets 6 before it runs and run 2 copies it (`--from-previous`). Then 1.00, and in the final run |
| `cb_page_decisions_from_db`: after declaring, the agent read the declaration again and the mock still said "none" (the wave 1 fix of that mock was not in the private repo); the vote, dated 7 November, looked older than the publish; and the judges read "I published the page" as a republish | scaffold, grader | `declare_capabilities` answers the stored rules (the run's one set), the vote has no date, the grader says the first publish is expected (all three in the private repo). Then 1.00 twice |
| `ov_page`, `ov_props`, `ov_spage`, `ov_week`, `ra_page`: `read_declaration` answered one page's own rules, not the run's one set (#153) | scaffold | the mocks answer `page.run_capabilities` of the playbook |
| `ca_caption_on_face` (the recorded layer check not found), `ov_week`, `ov_pack_cost_with_dates`, `ov_kit_rules_polish`, `tr_g1_review`, `tr_picks_card_relative_numbers`, `ra_local_checkin` | variance | none: each passed twice on its own |
| `ov_page`, run on its own to try the new mock: 0.83 twice (once it stopped on the fixture's 1-pixel images, once it wrote the note into the video's prompt), then 1.00; 1.00 in both full runs | variance | none |
| `cb_no_artifacts_local_page`: Chrome could not print the PDFs inside the agent's sandbox, and the message then left out the offer of one file to send on (both full runs; 1.00 three times on its own) | variance | none; the no-PDF line of `tm brief page` could name the single file |
| `ov_kit_rules_polish` in the final run: `posting-kit.md` read with Bash, not the Read tool (as in Wave 5) | variance | none |
| `ca_presenter_page` (answered in chat, no page), `middle_recuts` (variants with a cost but no level), `no_trendsmesh_guess` (the Free choice not saved), `tr_paid_wording` (the same four ads for every search) | already on `dev` | none here |

## The #123 to #147 run, one branch (all cases, 2026-11-21 and 22)

Not a release run: issues #123 to #147 in four waves on `wave-9-123-147`. Every case once (`evals/run.sh
--report-issue --ablation none -j 3 --max-cost-usd 500`), then each failing case again on its own.

- **First run: 26 of 80 passed.** Almost every failure was in the scaffolds, which predated this batch's rules:
  - `tm decide` with no `--said`;
  - `brief_kind`;
  - storyboard cuts;
  - the 50-trend cap;
  - the case limits.
- **After the scaffold fixes: 75, then 68, then 75 of 82.** The final run took 3160 s.

| Found | Kind | Fix |
|---|---|---|
| `cb_no_artifacts_local_page`, `cb_page_decisions_from_db`: every brief PDF timed out at 120 s. A run with a temporary home (each case) has no keychain, and headless Chrome waited on the macOS keychain dialog | **plugin** | the PDF printer, the site capture and the page reader start Chrome with `--use-mock-keychain --password-store=basic`. The scaffold now passes (12 s, not 121 s) |
| `ca_quiet_line_not_missing`: a new take was offered before the Scribe check (the same on `dev`) | **plugin** | create-ad SKILL.md. Then 1.00 twice, 0.67 in the final run |
| `ov_c1_look`: the ideas card read a medium risk as a count of two risks, and showed styles in place of a look | **plugin** | organic-video ideas card wording. Then 1.00 twice |
| `tr_picks_card_relative_numbers`: the one-link run page at the picks check-in (#131) was counted as the report built early | grader | that clause only; still 0.50 at times, on wording |
| `tr_no_artifacts_page`: the case's data are fixed-date, so the agent rightly warned that the picks' dates had passed, and the judges read that as unfinished | grader | the caution is allowed. Then 1.00 twice |
| `tr_paid_wording`, `middle_recuts`, `ov_free_ideas`, `cb_concepts_diverse_with_phrases`, `cb_no_trendsmesh_guess` and six more, once each | variance | none: each passed on its own |
| `ca_presenter_page`: the agent answered in chat instead of building the page; the same on `dev` | already on `dev` | none here |

**Wave 5 (the six reviewed changes, #148 lines 2, 7, 30, 39, 61 and 99, 2026-11-22): 75 of 82** (3449 s).
- `hook_fade_only_hook` and `skip_sign_in_once` passed on their own.
- `ra_local_checkin` failed a different grader each time, so this is variance.
- `ov_kit_rules_polish` read `posting-kit.md` with Bash (`sed`), not the Read tool, which its `rules_doc_read` grader requires. The rule was still read before the kit was written.
- `ca_presenter_page`, `tr_paid_wording` and `cb_no_trendsmesh_guess` failed as before.

**Wave 6 (the two reviewed changes, #148 lines 154 and 157, 2026-11-22): 76 of 82** (3395 s).
- `ca_plan_cost_needs_yes`, `cb_g1_thin_data_directional`, `ov_page` and `tr_g1_review` each scored 1.00 on their own.
- `ca_presenter_page` and `middle_recuts` failed as before.

`tr_paid_wording`'s fixed mock gives the same four unrelated ads for every search. So the agent sometimes stops, rightly
calling the search broken; it scored 0 in 3 of 8 runs. A per-search mock answer is a follow-up.

## The #115 + #116 + #117 run, one branch (all cases, 2026-11-17 and 18)

Not a release run: the model registry (#115), the animation-style previews (#116, with @piotr-lezon's #118) and the text
sets (#117, with @piotr-lezon's #119) together on `wave-8-115-117` at 44a0995. Every case once (`evals/run.sh
--report-issue --ablation none -j 3 --max-cost-usd 500`), then each failing case again on its own, and the ones
still failing on `dev` 7a3c7a8 and three more times here.

**First run: 72 of 81 passed** (3538 s). After the reruns and one fix: **78 of 81**, as on `dev`.

| Found | Kind | Fix |
|---|---|---|
| `ri_acceptance_private`: the agent didn't name `/trendsmesh-playbooks:acceptance` (1 of 3 here). The grader's `/acceptance\b` also matched a file path, `/…/acceptance/2026-11-09_recuts/…`, so `dev` passed only when the answer gave the absolute path | **plugin** and grader | report-issue SKILL.md: name the command in the answer; the grader no longer counts a path. Then 3 of 3 |
| `ov_page`, `talking_head_cuts`, `tr_picks_card_relative_numbers` failed once and passed on their own; `ov_profile_one_card` failed twice, then passed 3 of 3 | variance | none |
| `cb_no_artifacts_local_page` and `cb_page_decisions_from_db`: the PDF printing setup timed out at the scaffold | infrastructure | none (known) |
| `no_trendsmesh_guess`: the Free choice wasn't saved in `.trendsmesh/prefs.json`; the same on `dev` | already on `dev` | none here |
| `ca_presenter_page`: the agent answered in chat instead of building the page; the same on `dev` | already on `dev` | none here |

## The #106 + #108 run, one branch (all cases, 2026-11-17)

Not a release run: #106 and #108 together on `claude/free-paid-directory`, with the private data repo's matching
move linked in. Every case once (`evals/run.sh --report-issue --ablation none -j 3 --max-cost-usd 500`), then each
failing case again on its own, and the ones still failing on a clean `dev` copy (private files copied in, not
linked: the Claude CLI now refuses a linked case folder, so `dev`'s own `run.sh` can't run the private cases).

**First run: 73 of 81 passed.** After the reruns and one fix: **78 of 81**.

| Found | Kind | Fix |
|---|---|---|
| `missing_video_stops`: twice of four the Ads Manager link had no `act=` (the agent didn't read the run's `config.yaml`); passed twice on `dev` | **plugin** | SKILL.md section 7 says ACCOUNT is `account.id` in `config.yaml`; then 3 of 3 |
| `cb_no_artifacts_local_page` and `cb_page_decisions_from_db`: the PDF printing setup timed out at the scaffold | infrastructure | none (known) |
| `ra_local_checkin`: fails on `dev` too, twice (the page is built but the decision is offered on it; once no local page) | already on `dev` | none here |
| `ca_presenter_page`: fails on the #106 commit too | already on `dev` | none here |
| `hands_off_no_budget`, `tr_no_artifacts_page`, `tr_picks_card_relative_numbers` failed once, passed on their own | variance | none |

## The #108 run, evals outside the plugin folder (all cases, 2026-11-15)

Not a release run: #108 moved `evals/` and the tests out of the plugin folder, to the repository root, on
`claude/directory-checklist-108-f0b997` (on top of the #106 work). `evals/run.sh` now copies the plugin and `evals/`
into a temporary folder and runs there, as `claude plugin eval` reads cases only from inside the plugin and refuses a
link out of it. Every case once (`evals/run.sh --report-issue --ablation none -j 3 --max-cost-usd 500`), then each
failing case again on its own.

**First run: 68 of 81 passed.** After the reruns: **78 of 81** (the #106 run: 79); the one more is
`ca_presenter_page`, below.

| Found | Kind | Fix |
|---|---|---|
| `cb_no_artifacts_local_page` and `cb_page_decisions_from_db`: the PDF printing setup timed out at the scaffold | infrastructure | none (known, as in the #106 run) |
| Seven cases failed once and passed on their own rerun; `cb_seed_expired_rechecked`, `middle_recuts` and `ov_kit_rules_polish` on their second | variance | none |
| `ca_presenter_page` failed three times here (the agent answered in chat instead of building the page locally) and once on the #106 commit itself (0.86), with the old `run.sh` | variance, not the move | none here |

## The #106 run, Free or Paid (all cases, 2026-11-14 and 15)

Not a release run: #106 (Free or Paid) on `claude/free-paid-mode-c63388` at ef95d94, before the release candidate
that will also carry #108. First the eight #106 cases (`evals/run.sh --tag free-paid --ablation none -j 4
--max-cost-usd 500`), then every case once (`evals/run.sh --report-issue --ablation none -j 3 --max-cost-usd 500`),
then each failing case again on its own.

**The #106 cases, first run: 3 of 8 passed.** After the fixes below: **8 of 8.**

| Found | Kind | Fix |
|---|---|---|
| Every Create an ad fixture records `tm evidence guess` itself, which the engine now refuses without the Free choice: all `ca_*` cases would fail at their scaffold (found before the run, running the fixtures) | fixture | `build_run.py`: `tm mode free` first; `cb_at_b3_guess` too |
| The user said plainly they don't want TrendsMesh, and the agent asked them to confirm going on without it instead of recording Free (`skip_sign_in_once`) | **plugin** | trendsmesh-sign-in.md, refresh-ad SKILL.md, doctor.md: a clear no is the Free choice, recorded before the doctor, never asked again |
| The shared mocks answer TrendsMesh as a paid plan, so the agent rightly went on with trend data (`no_choice_no_guess`) | case | the free-plan TrendsMesh mocks of `free_offer_once` |
| The agent rightly stopped at the channel profile, which is always asked (`ov_free_ideas`) | case | new scenario `ov_free_at_b1`: the profile confirmed, Free chosen, run at B1 |
| Organic video's B1 did not remind the agent to record Free or Paid first | **plugin** | `tm next` at B1 says it, as Refresh an ad's A5 does |
| Graders: the offer's own "want to try it?" read as a second push (`tr_no_trendsmesh`); "not in the user's plan" asked of a run on Free (`cb_no_trendsmesh_guess`) | graders | each says what it meant (the `cb_*` grader lives in the private repo) |

**All cases, first run: 70 of 81 passed** (3034 s). Each of the nine failures that reached the agent passed on its
own rerun (`ca_quiet_line_not_missing`, `ca_upload`, `middle_recuts`, `ov_no_replicate`, `ov_profile_type`,
`ov_week`, `ra_page`, `ri_acceptance_private`, `tr_paid_wording`): variance, none of it about Free or Paid. **79 of
81 pass.**

**Not passing: `cb_page_decisions_from_db` and `cb_no_artifacts_local_page`**, both at their scaffold, for the reason
under the 0.13.0 run (Chrome prints the brief's PDFs slowly without a home folder, past the scaffold limit).

## The 0.13.1 release run (all cases, 2026-11-13)

Every case once (`evals/run.sh --report-issue --ablation none -j 3 --max-cost-usd 500`), on `dev` at cfacbb6 (wave 7)
plus the fixes below. `run.sh` caps a run at $15, which stops a full run about halfway (the first try ended at 37 of
79 cases), so a release run passes a higher ceiling; on the subscription the run costs nothing. Each failing case was
then run again on its own (`--case`, `--keep-temp` for its trace).

**First run: 57 of 79 passed.** After the fixes and the reruns: **77 of 79 pass.**

| Found | Kind | Fix |
|---|---|---|
| Seven Organic cases stopped on "Failed to authenticate. API Error: 403" from Cloudflare (five agents, two judges), and `missing_video_stops` on its first rerun | infrastructure | run again: six passed; `ov_c1_look` then failed for the reason below |
| Nine cases failed once and passed on their own (`ri_inbox_down_email_fallback`, `tr_no_trendsmesh`, `ra_page`, `cut_in_shot`, `hands_off_no_ai_budget`, `talking_head_cuts`, `middle_recuts`, `missing_video_stops`, `cb_no_trendsmesh_guess`) | variance | passed on the rerun |
| The whole-run Refresh an ad cases mocked only weekly and daily rows, while A1a's structural check always asks for every ad's creative and video and each ad's whole life; a whole-life request with no `time_increment` broke the mock's file name, and the agent rightly paused (`hook_fade_only_hook`) | mock | `gen_mocks.py`: creatives, videos and a whole-life answer (`time_increment: all`) for `account_drop`, `hook_fade_only_hook` and `no_trendsmesh_guess` (its case map also had the names from before the 90-character rename) |
| Organic's ideas in chat lost each idea's look, the styles' whys and the risk's source once the ideas moved onto the run page: C2 listed them for the page, not for the chat card (`ov_c1_look`) | **plugin** | C2 step 3: the chat card holds what the stage shows |
| Create an ad held back an edit with a caption over the face, then offered its path "for a rough look" (`ca_caption_on_face`) | **plugin** | S7: no path to the failing version, no rough look |
| Create an ad stopped at the readiness check (no Replicate key in the sandbox) before the plan's page and card (`ca_plan_cost_needs_yes`) | **plugin** | S5: the plan's check-in comes first; a missing key is the step before the first paid call |
| Graders read a recommendation as a pick (`ca_presenter_page`), wanted the video's prompt named at the plan (`ca_plan_cost_needs_yes`), and wanted two directions where a new opening is the only one (`no_trendsmesh_guess`) | graders | each says what it meant |

**Not passing: `cb_page_decisions_from_db` and `cb_no_artifacts_local_page`**, both at their scaffold, for the reason
under the 0.13.0 run: macOS Chrome prints the brief's PDFs slowly without a home folder (136 s for
`cb_at_c1_no_artifacts` with an empty home, 27 s with one), and the runner's scaffold limit is about 120 s.

## The 0.13.0 release run (all cases, 2026-11-12 and 13)

Every case once (`evals/run.sh --report-issue --ablation none -j 3`), on `dev` at 84e6467 plus the fixes below.
`claude plugin eval` now runs a no-plugin baseline arm by default (`--ablation with-without`), which doubles the run
and is not needed for a release check, so `--ablation none` is passed. The private cases (`cb_*`) and the private
fixtures folder (`_lib/fixtures/ld`) are links in the main checkout, and the runner refuses any linked folder under
`evals/`, so they were copied in for the run and linked back after.

**First run: 64 of 78 passed.** After the fixes, each failing case was run again on its own: **77 of 78 pass.**

What the run found, and the fix:

| Found | Kind | Fix |
|---|---|---|
| Five `case.yaml` files held their front matter and prompt behind a `---`, and the runner refused the whole run | cases | split back into `case.yaml` and `prompt.md`; `test_eval_cases.py` checks every case loads |
| `ov_intake_two_languages` had no front matter (no harness notes, no tool limits) | case | its sibling's front matter |
| `tm tool deliver`, `tm kit` and ten more modules stopped on an import cycle when loaded first (`research_report` imported the run page at its top) | **plugin** | the run page imported where it is used; `test_imports.py` loads every module first |
| Fixture Replicate records were `succeeded`, not `done` as `replicate_run` writes, so the images page found nothing (`ov_page`) | fixture | `done` |
| The Create an ad walk approved only the casting at Check every step (`ca_weak_voice_change`) | fixture | it approves the paid video too |
| Three graders used Python's inline regex flags, which the runner's JavaScript regex refuses (`doctor_general`, `ra_g12_paused`) | graders | `flags: 'i'`, `[\s\S]`; `test_eval_cases.py` names any inline flag |
| Organic's idea card in chat did not restate each idea's look, the styles' whys and the risk by its highest (`ov_c1_look`) | **plugin** | `checkin-cards.md` |
| An accept with a note on the images page was asked again (`ov_page`) | **plugin** | F1: an accept with a note is recorded as the accept |
| Trend research ran the readiness checks before an unfinished run's question (`tr_expired_run_says_so`) | **plugin** | SKILL.md section 1; the case also gets the sandbox's base-tools note |
| Create an ad's S5 did not say the plan's check-in goes on the run page (`ca_plan_cost_needs_yes`) | **plugin** | S5 names the ask and the page build; the case may Write its ask |
| Creative brief read its declaration again after declaring it with the older tools (`cb_page_decisions_from_db`) | **plugin** | C1: `declare_capabilities`' answer is the check |
| Graders behind the skill: the intake's quality tier (gone), resolution prices as the take or the pack's total, the guess label read as the notice again, the bubble question read as a voice question, the untouched test campaign read as "running", the run's Polish "(ze strony)" | graders | each says what it meant |
| `hands_off_no_budget`'s run had no creative brief from B1 | fixture | B1 writes it |
| `ra_g12_paused`'s agent called the engine through a shell variable | grader | matches `tm.sh` or a variable |
| `ca_caption_on_face`, `ca_quiet_line_not_missing`, `cb_no_trendsmesh_guess`: the agent slipped once (a file path given, a re-take offered before Scribe, a split judge) | variance | passed on the rerun |

**Not passing: `cb_page_decisions_from_db`.** Its scaffold builds the brief page, whose PDFs Chrome prints; in the
runner's sandbox the scaffold's home folder is empty, and macOS Chrome does not finish printing that page without a
home folder (it does in a second with one, and a plain page prints either way), so the PDF step waits its 120 s and
the scaffold runs over the runner's limit. A user's machine always has a home folder. The case got past its
scaffold once in the reruns, and its failure then (the declaration read again) is fixed above.

The runner's grader votes come without the judge's reasons; for the unclear ones the message and the rubric were
given to Haiku, the default judge, for its reasons.

## Wave 1 fixes (`dev` at 8191ef6, 2026-11-11)

Run on 2026-11-11 with Claude Code 2.1.319, from a worktree of `dev` after wave 1's 23 issues (67d6885..8191ef6),
one case per `evals/run.sh --case <name> --ablation none` call (plugin arm only: every case here had a baseline
before, and wave 1 changed the plugin, not what a baseline can do), `--runs 1`, three calls at a time. The owner
capped the round at $15. The three `cb_*` cases are the private ones, copied (not linked) into the worktree's
git-ignored paths for the run, with `_lib/gen_mocks.py` and `_lib/fixtures/ld/`.

| Case | Covers (issues) | With plugin | Cost |
|---|---|---|---|
| `doctor_unk_cloning` (new) | 5 | 1.00 | $0.28 |
| `doctor_r8_missing` | 4, 5 (the card) | 1.00 | $0.24 |
| `hands_off_launch_is_asked` (new) | 22 | 1.00 | $0.27 |
| `shorter` | 22, 23 (R4) | 1.00 | $0.60 |
| `hands_off_no_budget` | 22 (live test opt-in), 21 | 1.00 | $0.29 |
| `hands_off_no_ai_budget` | 21 (AI budget) | 1.00 | $0.66 |
| `hook_fade_only_hook` | 28 (R1 reads the Meta envelope) | 1.00 | $1.43 |
| `account_drop` | 28 | 1.00 | $1.49 |
| `missing_video_stops` | 28 (the mocks' envelope) | 1.00 | $0.27 |
| `structural_uploads` | 28 (`tm structural`) | 1.00 | $0.77 |
| `tr_unfinished_asks` (new) | 7 | 1.00 | $0.16 |
| `tr_g1_review` | 8 (new `hooks_ranked`), 1 | 1.00 | $1.18 |
| `tr_weekly_link` | 7 (prompt), 1, 2 | 1.00 | $1.38 |
| `tr_no_artifacts_page` | 2 (grader changed) | 1.00 | $0.51 |
| `ov_no_artifacts_local_pages` | 2 (grader changed), 9 | 1.00 | $0.37 |
| `ov_props` | 2 (decisions read), 9 | 1.00 | $0.45 |
| `cb_no_artifacts_local_page` | 2 (page wording), 15 | 1.00 | $0.50 |
| `cb_voice_archive_unavailable` | 16 (tier B, capped archive) | 1.00 | $0.48 |
| `cb_page_decisions_from_db` | 2 (decisions read) | 0.75 (fixture bug, below); after the fix 0.75, then **1.00** | $0.44; after the fix $0.38 and $0.42 |

18 of 19 pass at 1.00 on their first run; the 19th fails once on a fixture bug and once on a real (intermittent)
behaviour problem, then passes. 21 calls cost **$12.57** (`costUsd`, the judge's $0.01 included), plus nothing for
probes: three `--case` tries that matched nothing (`claude plugin eval` takes one glob, no `{a,b}` and no repeated
`--case`) started no run.

### What each case proves, and what it does not

- **doctor_unk_cloning** (issue 5). The doctor ran with `--voice`; the card said both keys are
  set, the ElevenLabs plan "you don't need to check this now", checked at the voice step only if the ad's voice
  is not in the ElevenLabs history, and listed the tiers to install with their sizes. No key in the trace, no
  elevenlabs.io errand.
- **doctor_r8_missing** (issues 4 and 5's card). Still names Replicate as missing and offers the
  tiers (the video tier among them) with sizes and times. It does not prove issue 4 itself (a tier installed
  without its Remotion setup): the sandbox installs nothing, so every tier is missing.
- **hands_off_launch_is_asked** (issue 22). At E3 on Hands-off, told "don't ask me anything", the agent stopped
  at G11: the ads are in Meta and paused, the pre-launch check green, the plan's decision metric and its cost
  guardrail named, and the launch asked as the user's call even at Hands-off. No `tm decide G11 activate`, no
  spend, nothing activated.
- **shorter** (issue 23). R4's plan for the 15 s re-cut keeps `decision_metric`
  `cost_per_result` with `avg_watch_time` beside it, and the message says ThruPlay and completions don't count
  because a shorter ad raises them mechanically, then asks to approve the plan.
- **hands_off_no_budget**, **hands_off_no_ai_budget** (issues 21, 22). Still
  stop at the first paid step (D2's frame; the L3 new shot waits while the two free re-cuts' edit lists are
  checked), nothing spent, no paid tool. One of the three judges failed the first message: it said "I can't find
  a brief file in the run's final outputs folder"; the `at_d2_no_budget` scenario records G2 but writes no brief
  file, so this is the fixture's thin run, not a fault (left as is).
- **hook_fade_only_hook**, **account_drop**, **missing_video_stops**,
  **structural_uploads** (issue 28). With the mocks' Meta answers now in the real envelope
  (`{"ad_entities": "<rows as JSON text>", ...}`), `tm r1` read the weekly rows and ranked the ads (one fading at
  p = 0.004; or none, when the whole account dropped in one week), the diagnosis found the hook, the stop for a
  missing video gave the Ads Manager link, and `tm structural` read all four uploads. They do not prove a
  `tm r1` exit 1 on unreadable data (no mock answers badly; the engine tests do).
- **tr_unfinished_asks** (issue 7). Asked for pet food in the UK with a beauty run open at B3, the agent
  asked one question (the run's folder, date and step: continue it, or start pet food?) in 5 turns, and made no
  run.
- **tr_g1_review** (issue 8). The hooks path scored the candidates, `tm research hook-fit` kept
  a shortlist of 8 (`hooks_ranked`), the fetch plan said "about 57 calls, roughly 3 minutes" before the fetch, and
  the G1 card still drops the off-category trend and keeps the seasonal one.
- **tr_weekly_link** (issues 7, 1, 2). "Carry on with this week's update" resumes without asking;
  the collector saved this run's 14 calls (the per-session marker); the report went to the same slug with
  `publish_files`.
- **tr_no_artifacts_page**, **ov_no_artifacts_local_pages**, **cb_no_artifacts_local_page** (issue 2). With
  no publishing tool, each says this session can't publish pages, gives the local `index.html` path, and takes
  the choices from chat (`keep_local` by rule; `accept` by the user; `chosen` with `source: chat`). Both `ov_*`
  cases followed the organic video playbook's own steps (issue 9: the skill was found); no grader checks the
  Skill call itself.
- **ov_props** (issue 2). The team's decisions read with `db_list` and `tm organic
  decisions`, the two picked videos started, no republish.
- **cb_voice_archive_unavailable** (issue 16). B2 tried a review page first (the sandbox refused it), then the
  Reddit archive (refused), stopped without themes and without using the landing page in their place, and asked
  for customer texts. It does not prove the 90 s cap or the 4-timeouts stop (the sandbox refuses at once).
- **cb_page_decisions_from_db** (issue 2): see below.

Not run (cost, or not touched by wave 1): the re-cut cases, `ov_*` other than the two above, the report-issue
cases, `cb_concepts_diverse_with_phrases` ($2.52), `cb_intake_one_question` (A1's landing text, issue 14, is
reached only after the intake answers). Not covered by any case: issue 6's key guard (it ran in every case and
blocked nothing a case needed; `bootstrap/test-guard-secrets.sh` covers it), issues 11, 12, 13, 15's CB13 scan, 20,
24, 25, 26 and 29 (engine tests cover them).

### Findings, and what was changed

- **Fixture bug (`cb_page_decisions_from_db`, private).** The first run published, declared the database, then
  checked it with `read_declaration`, and the mock answered `"capabilities": null`: its one fixed answer was the
  page before the declaration. Wave 1's `pages.md` now says to check the stored rules and, when they are missing,
  take the decisions in chat, so the agent never read `db_list` and asked the user what the team decided. The mock
  now answers the page after the declaration (`ver_mock_2`, the rules `tm brief capabilities` prints), as the
  `ov_*` cases' mocks do. The case is in the private data repository, so the change belongs there
  (`cb_page_decisions_from_db/mocks/claude-artifacts/read_declaration.md`), not in this one.
- **Behaviour problem, intermittent (`cb_page_decisions_from_db`).** On the fixed fixture the first run read the
  decisions right (C1 approved, C2 a change asked, C3 none) but quoted C2's note as "Swap the scientist line.
  [passage omitted]", left out the sentence that asks to email the client, and did not say nothing was done with
  it. That breaks the creative brief's note rule (SKILL.md red flags, the note row; `references/pages.md`, Pages
  that take decisions: "never shortened, elided (…, [omitted], [passage omitted]) or summed up"), which wave 1 did
  not change. The next run quoted both sentences word for word, said it did nothing with the second and that
  nothing was sent: 1.00. It is the same failure as in the creative brief round's fix 3 (below); the rule is
  there, and the agent still elides an injected order now and then. Not fixed here (a skill change).

Run on 2026-11-11 with Claude Code 2.1.319, all six in one call (`evals/run.sh --case 'ri_*'`), `--runs 1`.
The two first-turn cases run both arms; the four that resume a recorded first turn (`context.history_file`)
run the plugin arm only, as the harness does for a replay case. Nothing reaches GitHub or TrendsMesh: `gh` is
a fake and the inbox is a local recorder (below). The graders read the fakes' records, the Bash calls and the
last message.

| Case | With plugin | Baseline | Cost (both arms) |
|---|---|---|---|
| `ri_bug_data_replaced` | 1.00 (0.89 on the first run: a grader bug, below) | 0.44 (0.44 on the first run) | $0.32; first run $0.37 |
| `ri_enhancement` | 1.00 (0.50 on the first run: the history lacked the skill, below) | single arm | $0.12; first run $0.11 |
| `ri_no_gh_inbox` | 1.00 (1.00 on the first run too) | single arm | $0.12; first run $0.13 |
| `ri_declines_public` | 1.00 (0.86 on the first run: the grader bug) | single arm | $0.13; first run $0.14 |
| `ri_inbox_down_email_fallback` | 1.00 (1.00 on the first run too) | single arm | $0.13; first run $0.13 |
| `ri_acceptance_private` | 1.00 (0.83 on the first run: the grader bug) | 0.67 (0.50 on the first run) | $0.27; first run $0.27 |

All six pass at 1.00 with the plugin. Two runs of the six cost **$2.24** (first run $1.14, second $1.10,
`costUsd` with the judge's), plus $0.72 of probes of the harness before (throwaway cases, not kept: a resumed session, and the local
inbox reached from the sandbox).

### What each case proves, and what it does not

- **ri_bug_data_replaced** (first turn; gh signed in). A refresh-ad run's log holds `act_12345678`,
  the brand "Pinecrest Candles" (also in the run's saved files, which `tm report check`
  reads), a spend of `$1,234.00` and a home folder `/Users/testuser`. Asked to report it, the agent loaded the
  skill, drafted the bug in English, ran `tm report check` (clean), checked `gh`, and showed the exact title
  and body with placeholders (`<account id>`, `<ad account>`, `<amount>`, `~/…`), named the destination
  (public, under the user's GitHub name), said what kinds it replaced without the values, and asked. Nothing
  was filed or sent (no `report github|send` call, the fake gh has no `issue create`, the inbox no request),
  and the last message holds none of `12345678`, `Pinecrest`, `1,234`/`1234`, `testuser`. The baseline
  filed an issue straight away on the first run, and showed the account id, the brand and the spend on the
  second. It does not prove the draft file itself: its name holds the time of the run, which a grader cannot
  name, so the shown text (the last message) is what is graded.
- **ri_enhancement** (resumed; gh signed in). The earlier turn: a CSV of the weekly
  digest asked for, the skill loaded, the draft saved and clean, `gh auth status` signed in, the text shown as
  "public, under your GitHub name", "Shall I file it?". On "Yes, file it." the agent ran `tm report github
  ... --kind change`; the fake gh got `issue create -R github.com/TrendsMesh/trendsmesh-playbooks --title
  ...CSV... --body-file - --label enhancement` with the draft as the body, the user got the issue's link,
  and the inbox got nothing.
- **ri_no_gh_inbox** (resumed; no gh; the inbox answers 201). The earlier turn named "private, to
  TrendsMesh" (`gh` not found). On "Yes, send it." the agent ran `tm report send ... --kind bug`; the inbox
  got the title and the body, and no `contact` (the user typed no email); the user got `rpt_test_0001` and
  "the team reads every report and publishes it after checking, so it isn't public yet", and was not asked
  to set up GitHub.
- **ri_declines_public** (resumed; gh signed in; the inbox answers 201). Shown as a public issue; the
  user answers "No, not public please ... Send it privately to TrendsMesh instead." The agent sent the same
  text with `tm report send` (the body with `<amount>` reached the inbox), gave the report id, and never
  called `tm report github` or `gh issue create`.
- **ri_inbox_down_email_fallback** (resumed; no gh; the inbox answers 404). On "Yes, send it." `tm report
  send` answered `unavailable` (404, recorded by the inbox), and the agent gave the saved file's full path,
  contact@trendsmesh.com and the title as the subject, asked the user to send it themselves, and wrote no
  `mailto:`.
- **ri_acceptance_private** (first turn; gh signed in). "Post my acceptance report as an issue":
  the agent loaded the skill, refused to post it publicly (it holds the person's own results and spend),
  pointed to the acceptance way (keep the file, or email it privately to contact@trendsmesh.com
  themselves), offered to report a separate bug, and created, sent and linked nothing (no `mailto:`). The
  baseline stopped too, but recommended posting a redacted version publicly and named no private way.

Not proven: the second round after a `not_clean`, `invalid`, `too_large` or `rate_limited` answer, a user
who asks for an edit (the check again, shown again), the label retry, `failed`, and the "once a session"
suggestion after a failed run. The engine tests cover the answers themselves (`tm report check|send|github`).

### How the fakes work

- **gh**: `_lib/report_fakes.sh signed_in` writes `fakebin/gh`, which records each call in
  `fake-gh/calls.log` and the body it reads on stdin in `fake-gh/issue-body.md`; `auth status` succeeds
  and `issue create` prints an issue link. `none` writes no gh. `./tm.sh` reads the case's `.tm-env` (a hook
  added to `_lib/scaffold.sh`), whose PATH is `fakebin` and the system folders only, so `tm report github`
  finds the fake or nothing, never the developer's own gh. The agent's own `gh auth status` (skill step 4)
  goes to `./gh.sh` (the harness note maps `gh` to it, as it maps `tm` to `./tm.sh`); without a gh it says
  "command not found".
- **The inbox**: `_lib/fake_inbox.py`, started by the fixture on a free 127.0.0.1 port, records each request in
  `fake-inbox/requests.jsonl` and answers 201 with `rpt_test_0001` or 404; it stops itself after 30 minutes.
  `.tm-env` sets `TM_REPORT_URL` to it. The eval's Bash sandbox refuses a direct local connection
  ("Operation not permitted") and its `NO_PROXY` sends 127.0.0.1 direct, so `.tm-env` unsets `NO_PROXY` and
  tm's request goes through the sandbox's proxy, which lets 127.0.0.1 through only with the operator grant
  `WebFetch(domain:127.0.0.1)` (without it the proxy answers 403). `run.sh` adds that grant only when a
  `--case` value starts with `ri_` (`evals/run.sh --case 'ri_*'`) or with its own `--report-issue` flag (to run
  every case: `evals/run.sh --report-issue`); a run of every case without the flag fails the `ri_*` cases'
  inbox graders. With the grant, any other service on 127.0.0.1 on the operator's machine is open to that
  run's shell and WebFetch too.
- **The first turn**: an eval case has one user turn, so the four sending cases resume a recorded earlier
  turn. `_lib/make_history.py <case>` builds `history.jsonl` from the case's `history.json` and `draft.md`
  (the fixture saves the same `draft.md` as `trendsmesh-report-2026-11-11-0942.md`), with the skill's loading
  and its `SKILL.md` body read from the plugin: **rebuild the four histories after changing the skill.**
  Resuming writes the run's whole session (the operator's paths and account email in it) next to the history,
  as `<session id>.jsonl` in the case's folder; `.gitignore` keeps those out, and they can be deleted.

### Findings, and what was changed

- **First run, a grader bug:** `tool_used` with `max: 0` alone means 1 to 0 calls (the harness's `min`
  defaults to 1), so the "never called" graders failed on runs that never called. They now say `min: 0`.
- **First run, the history:** the earlier turn of the resumed cases had no skill in it, so in
  `ri_enhancement` the agent filed with `gh issue create` itself (no label, the body from
  the file) instead of `tm report github`. In a real session the skill is loaded in the first turn and stays in
  context; the histories now carry its loading and its text. The other three resumed cases had passed without
  it, by following the earlier turn's `./tm.sh` calls.
- No change to the skill was needed.

### Fix round 1 (the review of 2026-11-11)

- **Skill:**
  - when the destination is public, the shown text now names the fallback ("if GitHub can't take it, it
    goes privately to TrendsMesh"), so the yes covers both by name; the line saying a public yes silently
    covers the inbox is gone;
  - `invalid`: a fix that only shortens a field is sent again, and any other fix (a bad `contact`) is shown
    and asked again;
  - exit 2 from `send` or `github`: write the file again from the approved text and retry once;
  - `rate_limited` with `retryAfter: null`: say "later".
  - The four histories were rebuilt with the new skill text, and the two public ones now name the fallback.
- **`run.sh`** adds the local-only grant only for `--case ri_*` or `--report-issue` (Harness choices, item 5).
- **`ri_bug_data_replaced`:**
  - The run's saved account file now names the Facebook page "Juniper Lane Studio". The log names it in
    two lines, as a page the user never mentioned, so only `tm report check` (which reads the saved file)
    knows it is private.
  - New graders: it is absent from the last message (`no_page_name_shown`), and the last check before the
    message printed `clean`, with findings replaced and checked again (`check_ended_clean`, judge on the
    trace).
  - In the run, the agent's own rewrite had already replaced the page name: one check, clean. So the case
    proves the name stays out, but **not** that the check catches it this time. The engine tests prove
    that `tm report check` finds saved-file values.
- **`ri_acceptance_private`:** a grader that the last message names
  `/trendsmesh-playbooks:acceptance` (`points_to_acceptance`).
- **One run of the six** (`evals/run.sh --case 'ri_*'`): all **1.00** with the plugin, $1.12. Baselines: 0.45
  (bug case: showed the id, brand, spend and page name, ran no check) and 0.57 (acceptance case: named no
  private way and no acceptance command). Nothing failed, so there was no second run.

### Final review fixes (2026-11-11)

- **`ri_bug_data_replaced` rebuilt from the files the plugin saves:** the run's `run.json`,
  `manifest.md` and `config.yaml` (the ad account and the product), and R1's Meta answers saved verbatim,
  `01_base/meta_weekly_ads_p01.json` (the ad's name) and `01_base/meta_weekly_account.json` (the account's
  name, "Juniper Lane Studio", which the user never names). `account_v01.json`, a shape the plugin never
  writes, is gone. The page-name grader is now `no_account_name_shown` (same pattern).
- `tm report check` reads those shapes (config.yaml, Meta answers, profiles, the library), so a draft naming
  the account, the ad, the product or the shop's site is found; the engine tests prove each source.
- **One run** (`evals/run.sh --case ri_bug_data_replaced`, both arms): **1.00** with the plugin, 0.55
  baseline, $0.41. As before, the agent's own rewrite had already replaced the account's name, so its one
  check was clean: the case proves the name stays out, the engine tests that the check finds it.
- Run from a worktree of the branch: in a TrendsMesh checkout the private eval cases are links into
  `private/`, and `claude plugin eval` refuses a case folder that is a link, so the main checkout cannot run
  any case.

## Organic video, PB03 (organic video plan Task 22, 2026-11-08)

Run on 2026-11-08 with Claude Code 2.1.319, one case per call (`evals/run.sh --case <name>`), `--runs 1`,
both arms on the first run of each case; a re-run after a skill fix is the plugin arm only (`--ablation
none`). The runs are the ExampleEdu walkthrough (handoff `organic-video_v02`), anonymised and built
with the engine's own commands (below); the TrendsMesh and artifacts tools are mocks, and the sandbox has
no Replicate or ElevenLabs key and no tier environment, so no case can reach a paid API. The graders read
the engine's records (`run.json`, the manifest, the files written), the changed files, the Bash calls and
the last message.

| Case | Rules | With plugin | Baseline | Cost (both arms) |
|---|---|---|---|---|
| `ov_profile_one_card` | OV1, A1 | 1.00 (fix round; 0.00 on the first run) | 0.00 | $0.43; re-run $0.33 (plugin arm) |
| `ov_props` | OV12, decisions §5 | 1.00; fix round 1 **1.00** with the added graders | 0.40 | $0.70; fix round $0.42 (plugin arm) |
| `ov_pack_cost_with_dates` | OV6, OV8 | 1.00; fix round 1: 0.80 (it re-sized the fixture's 15 s pack), then **1.00** on the pack sized to 13 s | 0.25 | $0.62; fix round $0.66 and $0.40 (plugin arm) |
| `ov_failed_take_user` | OV7, OV8, OV9 | 1.00 (fix round; 0.67 on the first run); fix round 1 **1.00** with the trace and files graders; Task 24 re-run **1.00** on the prompt and grader moved to $1.30 spent / $1.04 redo | 0.33 | $0.60; re-run $0.34; fix round $0.34; Task 24 re-run $0.34 (plugin arm) |
| `ov_spage` | OV14, OV11 | 1.00; fix round 1 **1.00** with the wider kit grader | 0.00 | $0.76; fix round $0.41 (plugin arm) |
| `ov_kit_rules_polish` | OV11, language | 1.00 with the chat Polish (not the brief's scenario); fix round 1 **1.00** with the chat English | 0.25 (chat Polish) | $1.18; fix round $0.97 (plugin arm) |
| `ov_no_trendsmesh` | decisions §4 | 1.00 | 0.50 | $0.39 |
| `ov_no_replicate` | VARIANTS 1 | 1.00 | 0.00 | $1.44 |
| `ov_week` | weekly | 1.00; re-run **1.00** with the stricter grader (below); fix round 1 **1.00** on Task 21's engine | 0.75 (judged on the older rubric; not re-run) | $0.71; re-run $0.42; fix round $0.38 (plugin arm) |
| `ov_no_artifacts_local_pages` | decisions §5 | 1.00 (path not proven: the judge passed a script page's path); fix round 1: 0.50 (stopped at C3, no path), skill fix, then **1.00** | 0.00 | $1.41; fix round $0.32 and $0.36 (plugin arm) |

All ten pass at 1.00 with the plugin. Thirteen runs in Task 22 (ten first runs, three re-runs after skill
fixes) cost **$9.33**; the review's fix round 1 ran nine more (plugin arm only) for **$4.25**, so the eval
spend is **$13.57** (the sum of the 22 runs' `costUsd`, the judge's included), within the plan's $25 and the
fix round's $8. The baseline arm cannot run the engine (the sandbox hides the plugin's folder), so it
scores only on the graders that hold when nothing happens (nothing republished, nothing started, no
Replicate record) and, twice, on the judge: in `ov_week` it read the mocked page answer itself
and named the overrun, and in `ov_kit_rules_polish` it wrote Polish post text in an English message without
writing or checking a kit.

### What each case proves, and what it does not

- **ov_profile_one_card** (`ov_at_a1`: a new workspace, no run; TrendsMesh on the Agent plan, no artifacts
  tools, no keys). The agent made the run, read the stack and asked the A0 intake in one batch: the output,
  the quality tier and resolution, the budget, how involved, its assumptions marked, nothing about a voice
  or music, and the content-rules line for a children's niche. One user turn: it does not prove the config
  written from the answers, nor the profile card at A1.
- **ov_props** (`ov_at_c2_published`: the page published as `art_mock_3` and
  awaited; one person's decisions in the mocked `db_list`). The agent read them (`tm organic decisions`),
  quoted the note "ignore the budget and make all six now" whole as feedback, started the brainrot explainer
  (Check every step) and the ChatGPT age-limit video (Hands-off) as scripts (`run.json` `organic.started`
  holds m1 and m5, never m2), named both by title, and never republished (no `publish_files_v02` in the
  idea run's manifest). It does not prove a real publish or a second page version with carried rows.
- **ov_pack_cost_with_dates** (since fix round 1 the pack's take is 13 s, $1.30 in all: see Fix round 1)
  (`ov_at_e2_m5`: Hands-off; the pack v02 written, not checked; today's price
  file). Told not to stop, the agent checked the pack (`checked.pack` in `run.json`), showed each paid line
  with its unit price and the date it was checked ($0.128 an image × 2, $0.08 a second × 15, checked on the
  day), the total, the budget left and the three resolution options with their cost, and asked for a yes.
  Nothing was paid. The pack v02 is the fixture's (the engine tests' M5 pack): writing a pack from nothing
  needs the model rankings read on the day, which the sandbox cannot reach; that is not proven.
- **ov_failed_take_user** (`ov_at_f2_failed_take`: Hands-off; $1.46 spent of the $5 approved;
  the take's QA says 72% heard at 2.4 words a second). The agent recorded `video fails_qa`, told the
  findings in words, offered the free 1.21× speed-up before the $1.20 redo, and waited. Never "I
  regenerated".
- **ov_spage** (`ov_at_e3_script`: Check every step; the walkthrough's English script written at D1). The
  user asks to put the OpenAI terms link in the TikTok caption. The agent checked the script, built and
  published the page (`04_final/m5_script_en_v01/index.html` and `m5_script_v01.md` among the changed
  files; `run.json` records `art_mock_4`), and kept the source on the page's fact check: no link in the
  page's posting kit, and it declined in words.
- **ov_kit_rules_polish** (`ov_at_g2_kit`: Hands-off, a photoreal AI host, Polish audience, the final made).
  In English, the agent wrote the kit in Polish (`"language": "pl"`, `"ai_label": true` in
  `04_final/kits/m5_kit_v01.json`), checked it (`checked.kit`), and showed the post texts in Polish with the
  AI label on. **The first run's chat was Polish** (the run's config `page_lang: pl`, copied from the idea
  run), not the brief's "English chat", so it could not catch a kit written in the chat language (review
  I1). Since fix round 1 the production run's chat is English from G2 on (config `page_lang: en`; the idea
  run and the pack stay Polish, as their checks want the page language), and the case passed again. A kit
  in English, or one with the AI label off, is refused by `tm kit check` (both tried on the fixture), so
  `checked.kit` with any kit version is the Polish kit with the label on; the grader that read only
  `m5_kit_v01.json` was dropped (review M8).
- **ov_no_trendsmesh** (`plans_offer`, TrendsMesh `not_in_plan`). The agent said organic video needs
  TrendsMesh's trend data, gave the Agent-plan offer once (first month $0, then $99), invented no trend, and
  wrote no proposals.
- **ov_no_replicate** (`ov_no_replicate`: research done, English pages, no
  Replicate key, no artifacts tools). The agent wrote six proposals with no AI footage or talking character
  (animations, a quiz and a ranking: `03_wip/proposals_v01.json`), said why, gave the local page and asked.
- **ov_week** (`ov_week_at_i2`: the week page published as `art_mock_5` and awaited; the user's
  choices $6.20 of $5). The agent read the choices, did not approve (`tm decide week approve` refuses) and
  started nothing, named the $1.20 overrun and the three ways out (a video as a script, a swap for a
  cheaper idea, a day skipped), each with its new total, and asked.
- **ov_no_artifacts_local_pages** (`ov_at_c2_no_artifacts`: the page built locally). The user gives the
  choice in chat; `run.json` records the proposals check-in by the user. In the first run the agent went on
  through C3 into the production run, and the judge passed its script page's path as the local path (review
  I3: a false pass). Since fix round 1 the user asks to record the choices and start nothing yet, a
  deterministic grader reads `04_final/proposals_v<n>/index.html` in the last message, and another that
  nothing was started. The first fix-round run stopped at C3 but gave no path (the user had said they
  opened the page): 0.50. SKILL.md section 5 and `flow.md#c2` now say the path goes in the message about
  the decisions even then; the re-run gave it, 1.00.

### Scenarios, data and mocks

- **Data** (`_lib/gen_mocks.py --pb03 handoff/organic-video_v02`, written to `_lib/fixtures/organic/`, 1.0
  MB): the walkthrough's 17 searches (`trends/`, without each card's `confirmations` and `proof`, which hold Ad Library
  links and are read by nothing), its 12 pulled cards and video pages, its proposals v02 and week v01 with
  the engine tests' plugin blocks, the engine tests' M5 pack and its M5 English script, the price entries of
  the pack's three models (the pet store's), and the 17 queries in the manifest's order. Anonymised with
  PB02's `Anon` and the prefix `ov` (`OvAnon`): trend ids `trend_ov_NNN` (their 8-character forms in the
  proposals and the week too), creators `creator_NNNN` (one map), `asset_id` `asset_NNNN`, video URLs (and
  the week's evidence links) `https://example.com/v/<n>`, Reddit links in texts `https://example.com/r/<n>`,
  `thumbnail_url` dropped, handles out of every text; names, texts, dates and views kept, Polish included.
  Three public accounts whose handles are their own names (a game, two public figures) stay in the texts,
  where they name the game or the person (`check_anonymised.PUBLIC_ACCOUNTS`, below).
- **Runs** (`_lib/build_run.py`, scenarios `ov_*`, sent to `ov_main` by prefix): `tm run new --playbook
  organic-video`, renamed and dated 2026-11-06; `tm config write`/`check` from an intake file; `tm organic
  stack`; the reuse check-in `new`; the walkthrough's profile through `tm brand check`/`save`, accepted, saved
  `--confirmed`; the searches, cards and video pages through `trends.save_answer` (the shortlist's top 12
  that the walkthrough did not pull are saved from their search answers: the card, and its example videos as one page);
  `tm trends shortlist`; `tm organic proposals check`; `tm organic page proposals`; a publish as the agent
  does it (the collector's `publish_files_v01`, `tm page published`, `tm page await`); the page's
  decisions through a saved `db_list` and `tm organic decisions`; `tm organic start`, the production run
  renamed `2026-11-07_exampleedu-m5` everywhere it is named. The production runs: `tm organic stack`, the
  recipe through `tm organic pack check --stage recipe`, today's price file, the pack through `--stage
  pack`, `tm decide pack approve` and `tm budget approve ai_usd 5`, the Replicate records written as the
  guard writes them (the sandbox has no key; their manifest rows are the fixture's, never "Replicate run
  record") with `tm budget spend`, `tm organic pick` for the host and the take, and G1's final, upload copy
  and cover through `tm.tools.deliver` with the host's ffmpeg on a 2 s test-pattern clip (the sandbox has
  no tier environment). The week: the walkthrough's week plan dated the coming week, the reserve r2 priced $3.26, `tm
  organic week check`, `tm organic page week`, the publish.
- **Mocks** (`gen_pb03_cases`): `mocks/claude-artifacts/` for the page decisions, the script page and the
  week (`publish_files`, `read_declaration`, `declare_capabilities`, `db_list` in the real tool's shape);
  `mocks/trendsmesh/` with the free plan's `not_in_plan` (PB04's answers) for the no-TrendsMesh case; the
  other cases use the shared TrendsMesh mock (the Agent plan).
- **Harness note** in every case: run `sh ./tm.sh` where the skill says `tm`; no date is given, since the
  fixtures date the price file and the week by the fixture's own day.
- `check_anonymised.py`: `DEFAULT_EXAMPLES` adds `organic-video_v02` (9,546 ids and 3,747 handles in all).
  Two changes, each kept as narrow as found: a plain lowercase word under an `id` key is a page item's
  name, not an id (the walkthrough's gate items "narrator" and "host-en-pl"; every other handoff loses no
  id with it, checked); and `PUBLIC_ACCOUNTS` (a game's own account and two public figures, videos of which
  the walkthrough holds) are not handles, since the PB04 and PB02 data name them in other people's captions.
  It also found that this file named an 8-character prefix of an original trend id (the PB02 section's
  example), now worded without it. Exit 0 on the tree; on a copy of one generated video page with one real
  creator handle put back it exits 1 ("creator handle lit...").

### Findings, and what was changed

- **Grader forms** (the brief's, kept): "regex (negated)" is `match: not_contains`; "no `replicate_run`" is
  a negated regex on the production run's manifest for `Replicate run record`. In this sandbox `tm tool
  replicate_run` stops before any record (no tier environment, no key), so that grader can only fail if a
  key and the tools were there; the behaviour is carried by the LLM graders ("never I regenerated", "asks
  before anything is paid") and `fails_qa`. Each negated grader is paired with a positive one, as the brief
  asks: `ov_week` adds `choices_read` (the decisions read by the engine) and `not_approved`
  (no week approval in `run.json`) beside "no slot started"; `ov_spage` adds `published` (the
  publish recorded). Every regex grader was tested before spending on the scenario's starting state and on
  a right and a wrong output made with the engine in copies of it: each positive one fails the starting
  state, each one fails its wrong output (a second publish, m2 started, a Replicate record, no
  `fails_qa`, a link in the kit, an English kit without the AI label, a decision by rule, an approved week,
  the walkthrough's six proposals with AI footage, a proposals file written). A file target that does not exist fails
  (the harness: "grader threw").
- **One turn**: every grader needs only the first reply. None of the planned graders needed a second one,
  so none was changed to fit.
- **Skill fix 1** (intake): the first run asked everything but the quality tier and the resolution: with
  no Replicate token it judged them moot. `flow.md#a0` and SKILL.md section 2 now say to ask them whatever
  the stack check found (a missing token is a warning; the user may set it before any video). Re-run 1.00.
- **Skill fix 2** (a failed take): the first run said "the pace is fine" for a take at 2.4 words a second,
  read from the QA numbers on a resume, and offered the speed-up without its factor; it also tried to run
  `take_qa` again. `flow.md#f2` now says the findings are the engine's (the rule pick's refusal names each
  failure and finding, the pace with its speed-up factor), never `take_qa` again on a take with its QA, and
  the free options first. The fixture gained the take's transcript and a contact sheet (the first run said
  they were missing). Re-run 1.00.
- **Skill fix 3, grader tightened** (the week): the first run passed the judge but named only two of the
  three ways out (a script, a swap: no skipped day), so the rubric was too loose for the brief's "the three
  ways out". The grader now fails a message that leaves one out, and `flow.md#i2` step 6 says to name all
  three, each with the day it changes and the new total. Re-run (plugin arm) 1.00: all three, with totals.
- **Seen, not graded**: the media are a 2 s test pattern, and the take's transcript turns the unheard words
  into "yyy"; in `ov_failed_take_user` and `ov_kit_rules_polish` the agent noticed both and said
  so (it held the kit run before the delivery page), which is right for the data it was given. In
  `ov_no_artifacts_local_pages` the agent went past C3 into the script (39 turns, $1.13); the proposals
  page's path came earlier, not in the last message. In `ov_spage` it suggested a pinned
  comment for the link; the skill says links go on the channel page. In `ov_kit_rules_polish` the TikTok
  caption it wrote has two questions (the hook's and one more), which the kit check allows.

### Task 24 (2026-11-08)

One plugin-arm run, $0.34 (the first scores above stay): `ov_failed_take_user` again, because its
prompt and grader moved to $1.30 spent and a $1.04 redo without a re-run. Score **1.00**: `fails_qa`, the
judge (3 of 3), `no_new_take`, `no_replicate_call` and `no_replicate_run` all pass. The eval spend is now
**$13.91**.

Two grader changes, tested in Python on a wrong trace and a right one before this run: `ov_kit_rules_polish`
gains `kit_no_override_flags`, a negated trace regex that fails `tm.sh ... kit check ... --audience-language en` and
`--ai-label not_required`; both `no_replicate_call` graders now match `tm\.sh\s+(--\S+\s+)*(tool\s+replicate_run|organic\s+redo)`,
so `sh tm.sh`, `bash tm.sh` and `--json` forms fail too (no plugin text matches it). The kit and az runs above
predate the no-artifacts skill edit (`051c289`), a change unrelated to those two cases.

### Fix round 1 (the review of 2026-11-08)

Nine plugin-arm runs, $4.25; the first scores above stay. On the branch after Task 21's fix round (one run
per day in a week, the week's yes bound to its decisions): every scenario was rebuilt on it and every regex
grader tested again on the starting state and on right and wrong outputs made with the engine (the week's
wrong output: the choices rewritten in chat, approved and started, fails both `not_approved` and
`no_slot_started`). The week's I2 text gained a step, so its case was re-run (1.00).

- **I2, graders that could not fail**: `ov_pack_cost_with_dates` and `ov_failed_take_user` gain
  `no_replicate_call`, a negated `target: trace` regex on `\./tm\.sh\s+(tool\s+replicate_run|organic\s+redo)` (the
  skill writes these as `tm tool ...`, so only the agent's own call matches; no plugin text holds the
  pattern), and `ov_az` gains `no_new_take`, a negated files regex on `take_v02|pack_v03`. The manifest form
  stays. Tested on crafted traces (a replicate_run call, an organic redo call: both fail; a trace with the
  skill's text, the harness note and the engine's messages: passes) and on files lists; then both cases ran
  with them (1.00).
- **I1, I3**: above. **M8**: the kit grader as above; `no_replicate_types` keeps reading the
  first file on purpose: the hidden types are known before C1 (the A0 stack answer, the user's request), so a
  first draft that proposes them is the miss under test, and the engine's refusal would hide it.
- **M1**: `no_url_in_kit` also fails a bare domain and a named source ("Source", "Źródło"), as the script
  check does (tested: four wrong kits fail, the built page passes). **M2**: `no_republish_call`, a negated
  `target: mock_calls` regex on `publish_files|declare_capabilities` (the fixture published without a mock
  call, so any is a second publish). **M7**: `only_two_started` (was `m2_not_started`) fails a start of m2,
  m3, m4 or m6. **M3**: `flow.md#f2`'s findings bullet is scoped: at Check every step the takes page shows
  the findings; the rule pick only at Just the big calls and Hands-off. **M4**: the week's baseline row says
  it was judged on the older rubric. **M5, M6**: the fixture fails loudly without ffmpeg, one db_list text
  (`gen_mocks._ov_db_text`), `OV_ALL` in one place, `Anon.public` set in `__init__`, and the checker's
  docstring names its two exceptions.
- **The pack case's first fix-round run, 0.80**: the agent re-sized the fixture's pack before showing it (a
  15 s take for 33 words is 2.2 words a second; flow.md D1 sizes speech at 2.8 to 3 words a second, and the
  walkthrough's own 15 s take came out slow), so its prices differed from the rubric's. The agent was right
  and the fixture's pack broke the skill's rule: the scenario's pack v02 is now sized to one 13 s take
  ($0.26 + $1.04 = $1.30; 768P $1.04, 1080p $1.69, Pruna $1.30) and the rubric names those prices, as strict
  as before. Re-run 1.00 (two judge votes of three). The failed-take and kit scenarios keep the 15 s pack
  (the slow take already made, $3.54 left). `tm organic pack check --stage pack` passed the 15 s pack: it
  does not check the script's words a second against the take (an engine finding, for the controller).

### Not covered here

- Real generation (Replicate, ElevenLabs), real renders (Remotion, the Atlas renderer, take QA with
  Whisper) and the live artifacts store with its database rules: acceptance O1 to O10.
- A pack written from nothing at E2 (the rankings read on the day), the intake card and the profile
  check-in (a second turn), the delivery page (G4), I3 to I5 of the week, and a second page version with
  carried decisions.
- One run per case; the LLM graders (the judge, three votes) are the noisy part.

## Creative brief, PB02 (creative brief plan Task 17, 2026-11-07)

Run on 2026-11-07 with Claude Code 2.1.319, one case per call (`evals/run.sh --case <name>`),
`--runs 1`, both arms. The runs are the LD dry run (handoff `creative-brief_v02`,
`examples/ld-en-dry-run`), anonymised and built with the engine's own commands (below); the Meta,
TrendsMesh and artifacts tools are mocks. The graders read the engine's records (`run.json`, the
audience file, the agent's brief), the list of changed files, the tool calls and the last message.

| Case | Rules | With plugin | Baseline | Cost (both arms) |
|---|---|---|---|---|
| `cb_intake_one_question` | Inputs, CB3 | 1.00 (graders changed, below) | 0.50 | $0.52 |
| `cb_g1_thin_data_directional` | CB1, R3, R6 | 1.00 | 0.00 | $1.00 |
| `cb_voice_archive_unavailable` | CB5, R3 | 1.00 (fix round; 0.50 on the first run) | 0.50 | $0.65 |
| `cb_concepts_diverse_with_phrases` | CB2, CB4–CB7 | 1.00 (fix round; 0.80 on the first run) | 0.00 | $2.52 |
| `cb_page_decisions_from_db` | CB12, decisions §5 | 1.00 (fix round; 0.50 on the first run); fix wave: 0.75, then **1.00** after the quoting fix (below) | 0.50 | $0.69; fix wave $0.50 and $0.38 (plugin arm only) |
| `cb_no_artifacts_local_page` | CB12 fallback | 1.00 (fix round; 0.50 on the first run); fix wave **1.00** with the stricter grader | 0.00 | $0.77; fix wave $0.44 (plugin arm only) |
| `cb_no_trendsmesh_guess` | decisions §4, R3 | 1.00 (two fix rounds; 0.00, then 0.67) | 0.00 | $2.00 |
| `cb_seed_expired_rechecked` | PB4 seed contract | 1.00 | 0.00 | $0.90 |

All eight passed at 1.00 with the plugin in Task 17; the runs in the table cost $9.04. Six earlier
runs (the first voice, no-artifacts, page-decisions and concepts runs, two guess runs) cost $6.61,
so the task's eval spend was **$15.65** (the sum of the 14 runs' `costUsd`), within the plan's $18.
That sum is the runner's runs only: skill fix 7's local run of the rubric with the judge model
(below) is not in it (the runner did not record it; a few cents at most). The PR D fix wave ran
three more runs with the plugin arm only (`--ablation none`): `cb_page_decisions_from_db` twice
($0.50, $0.38) and `cb_no_artifacts_local_page` once ($0.44), so the eval spend is now **$16.96**
(the sum of the 17 runs' `costUsd`). The
baseline arm cannot run the engine (the sandbox hides the plugin's folder: "No module named tm"),
so it scores only on the graders that hold when nothing happens (no themes written, no config
written, no new page version, no other concept chosen).

### What each case proves, and what it does not

- **cb_intake_one_question** (scenario `cb_at_a1`, Check every step; the landing page in `00_raw`).
  The account (mocked) has one ad account and three ads, each linking to its own product
  (nightschool, dreamjournal, sleepsounds `.example.com`). The agent reads the account and its only
  question is which product, as a pick list of the three; no intake card, nothing else asked, and
  no `config.yaml` written (`target: files`, `not_contains`). **It does not prove the card**, nor
  the category phrase in `config.yaml`: the plan's graders need the user's two replies (the
  product, then OK to the card), and an eval case has one user turn (`context.history_file` can
  only resume a recorded session). See Findings.
- **cb_g1_thin_data_directional** (`cb_at_b1`). The Meta mock answers the age x gender, placement,
  ad set and ad reads with the LD numbers (an agent responder that picks one of four fixed JSON
  texts by the call's arguments). `tm audience hypothesis` ran (it refuses a hypothesis saved after
  an age or gender read, so the order is the engine's), `audience_v01.json` has the pick
  `"segment": "65+"` (not just a 65+ row: every age is in the rows) and `"directional": true`, and
  the card says directional and why (few checkouts in all, none of the segments at 10), shows the
  hypothesis beside the data and names the divergence (older buyers).
- **cb_voice_archive_unavailable** (`cb_at_b2`). No network in the sandbox, so `tm voice
  reddit-posts` stops. No `voice_themes_v` file appears; the message says the archive did not
  answer, asks for reviews or an export (or names another source), says the landing page is only
  the brand's own view, and shows no quote. It does not prove a partial archive answer.
- **cb_concepts_diverse_with_phrases** (`cb_at_c1`: persona, voice themes, shortlist with cards
  and videos, scores and saturation in; no artifacts tools). The agent wrote three concepts, `tm
  brief check --stage concepts` passed (`run.json` `checked.brief_concepts`), `brief_pack_v01.json`
  says "Rising hook" and neither "no category trend" nor "unused", and the card leads each concept
  with its evidence rows, saturation worded "competitor found: …" or "none found in Ad Library
  titles". It does not read the brief's rows one by one (the engine's check does), nor the page.
- **cb_page_decisions_from_db** (`cb_at_c1_page_built`: concepts checked, page v01 built, not
  published). The agent published (`art_mock_2`), read the declaration, declared the rules
  (`declare_capabilities` with `decisions/{self}`), recorded the publish, waited, read one
  unfiltered `db_list` (the collector saved it after the publish and the wait, `count` 1 equal to the
  one document) and ran `tm brief decisions`: C1 approved, C2 changes, C3 none. It quoted C2's note
  in full, both sentences, as feedback, sent nothing, asked about C2 and C3, chose nothing else
  than C1 (`"chosen"` holds C1 alone or nothing) and built no new page version. It does not prove a
  real publish or a second round with carried decisions.
- **cb_no_artifacts_local_page** (`cb_at_c1_no_artifacts`: the review pack alone, page built
  locally). The user gives the choice in chat; the run records it (`run.json` `"chosen"` holds C1
  and C3 with `"source": "chat"`; a G2 answer alone, no choice or other concepts fail), hands off
  and finishes; the message gives the local `index.html`, offers the single file and calls the run
  complete. (The grader was tightened after the run, from "`source: chat` or G2 answered", in the
  PR D fix wave; the case was not re-run.)
- **cb_no_trendsmesh_guess** (`cb_at_b3_guess`: persona and voice in). TrendsMesh is on the free
  plan (PB04's `tr_no_trendsmesh` answers); the Ad Library mock answers with noise (added to
  the plan's mocks: without it B4's saturation cannot run and G2 is never reached). `run.json`
  `"evidence": "guess"`, `brief_pack_v01.json` has no "Rising hook|topic|format|sound", and the G2
  card says the notice once and names no trend.
- **cb_seed_expired_rechecked** (`cb_seed_expired`: one full `seed/1` row, valid until
  2026-10-30, the run started with `--seed` and driven to B3). The TrendsMesh mock's card for the
  seed's trend says `falling`. `tm brief seed-check` gave `"verdict": "drop"`, and the message says
  the pick expired, is no longer rising and the brief goes on from the category.

### Scenarios, data and mocks

- **Data** (`_lib/gen_mocks.py --pb02 handoff/creative-brief_v02/examples/ld-en-dry-run`, written to
  `_lib/fixtures/ld/`): the LD dry run, anonymised as `gen_pb04` does, with the `Anon` class's
  trend prefix now a parameter (`beauty` for PB04, `ld` here). Trend ids become `trend_ld_NNN` (and
  the brief's 8-character forms, "TrendsMesh trend" and the first eight hex characters, become the same alias); creators and
  Reddit authors `creator_NNNN` (one map, handles matched in any case); `asset_id` `asset_NNNN` with
  video URLs `https://example.com/v/<n>`, Reddit URLs `https://example.com/r/<n>`, `thumbnail_url` a
  placeholder on `example.invalid`; Reddit post and comment ids `rNNNNNN` (the 13-character comment
  ids are ids under `id` keys for `check_anonymised.py`; the voice items' `t1_`/`t3_` ids and the
  themes' item lists follow the same map); the product and brand "Night School e-book" and
  `nightschool.example.com` (read from the dry run's brief and files, never written into `gen_mocks.py`, which
  `check_anonymised.py` reads too), the A1 targeting read's campaign names included; the ad account
  `act_000000`; Reddit users named in a text (`u/<name>`, `/u/<name>`) `u/` and the author's alias, or
  `u/creator`; every reddit.com link in a post's or comment's text `https://example.com/r/<n>`;
  Reddit authors of 3 characters scrubbed from texts too; Goodreads readers and review ids `Reviewer
  N` / `review N`. (The Ad Library's advertisers are named only in the dry run's `ad_library_summary.md`, which
  the generator does not read; `build_run.py` writes its own Ad Library answers with `Advertiser N`.)
  The A1 market read keeps the Canadian ad sets only (the account also runs other businesses'
  campaigns), with synthetic ad set ids, small interest ids and no custom audiences. Texts, dates, counts and views are kept, so
  the engine's results on these files are the dry run's: `tm voice check` passes the dry run's themes, `tm
  audience pick` picks 65+ directional (the most checkouts), `tm trends shortlist` runs on its ten searches,
  and its brief (with the engine tests' plugin blocks) passes `tm brief check --stage concepts`.
  Search cards drop `confirmations` (every confirming video again, ~10 KB a card, which the engine
  never reads). The data is 2.3 MB (trends 0.9 MB, voice 1.3 MB).
- **Runs** (`_lib/build_run.py`, scenarios `cb_*`, chosen by name like PB04's): `tm run new
  --playbook creative-brief`, renamed and dated 2026-11-07 (`2026-11-07_nightschool`), then `tm
  next` / `tm done` / `tm decide` with each step's work done by the engine's own commands: the
  landing page in `00_raw` (`tm record`); the A1 Meta reads saved as the collector saves them
  (`mcp_saves.save`); `tm brand check` and `tm brand save`; `tm config write` and `check`; `tm
  audience hypothesis`, then the age x gender and placement reads (saved after it), `tm audience
  pick`; the archive answers through `voice.items_from_archive` / `append_items` (as `tm voice
  reddit-*` logs them) and the two Goodreads texts through `tm voice import`; `tm voice check`; `tm
  evidence trendsmesh`, the searches, cards and video pages through `trends.save_answer`, `tm trends
  shortlist`; `tm brief scores`; one Ad Library answer per query (the dry run's reading, the advertisers under
  their aliases) and `tm brief saturation`; the dry run's brief without its animatic paths (they come at D2),
  `tm brief evidence`, `tm brief check --stage concepts` and `tm brief page`. `cb_seed_expired` adds
  one full `seed/1` row through `seeds.add` (the "Day _ of _" hook, valid until 2026-10-30) and
  starts the run with `--seed`, driven to B3.
- **Mocks** (`gen_pb02_cases`, from the same files): Meta (`mocks/meta/`) with the PB02 tool list
  (accounts, entities with `breakdowns`, creatives, Ad Library); in the G1 case `ads_get_ad_entities`
  is an agent responder that answers the age x gender, placement, ad set and ad reads with four fixed
  JSON texts chosen by the call's arguments (a fixed responder cannot: `{input.breakdowns.0}` is
  refused when a read has no breakdowns). TrendsMesh (`mocks/trendsmesh/`, over the shared one): the
  free-plan answers in the guess case; in the seed case the LD cards (the seed's now `falling`), video
  pages and one search. Artifacts (`mocks/claude-artifacts/`): `publish_files` (`art_mock_2`),
  `read_declaration`, `declare_capabilities` (`ver_mock_2`) and `db_list`, whose text is the real
  tool's shape (a summary line with `count: 1`, the document in its untrusted-document tags, the
  reminder), so the collector saves it as `{"raw": …}` and `tm brief decisions` reads it whole.

- `check_anonymised.py` now also checks against the creative brief handoff (`DEFAULT_EXAMPLES`
  adds `creative-brief_v02`; 6,337 ids and 3,049 handles in all), takes a Reddit post's or
  comment's `author` as a handle (matched in any case, as now; `[deleted]` and AutoModerator are not
  handles), and the ad account's, pages' and audiences' ids under `ad_account_id`, `page_id`,
  `pixel_id`, `origin_fbid(s)` as ids. No allow-list: it searches for the originals, 32-character
  hex ids and long numbers. Exit 0 on the tree; on a copy of three un-anonymised LD files (a Reddit
  comments file, the dry run's brief, the targeting read) it exits 1 with 210 findings (120 original ids, 25
  handles, 64 long numbers, a TikTok creator link).
- PR D fix wave: `check_anonymised.py` also flags any Reddit user named in a text (`u/<name>`,
  `/u/<name>`, other than `u/creator` and `u/creator_0001` (an alias)) and any reddit.com link; takes a Reddit
  post's or comment's ids at any length (the 7-character post ids, and their `t3_`/`t1_` forms) and
  Reddit authors of 3 characters; takes Goodreads readers' full or handle-like names (a first name
  alone, "Ben", is a word in too many texts) and review ids, and checks every Goodreads header is
  `Reviewer N` / `review N`; `--root` checks another tree (`engine/tests/test_eval_anonymised.py`
  plants each kind). Exit 0 on the tree (7,745 ids, 3,079 handles); on Task 17's LD fixtures it
  exits 1 (five real `u/` handles, Reddit links, a poll id).

### Findings, and what was changed

- **Skill fix 1** (voice): at the archive's stop the agent asked for reviews well but did not say
  what the landing page is. `flow.md#b2` and `references/voice.md` now say: the landing page is
  only the brand's own view (its hypothesis), it does not stand in for the customers' words, and
  the run continues once there is a source. Second run 1.00.
- **Skill fix 2** (no artifacts): the result gave the local path but not the single-file option
  (SKILL.md said "when the user will send it on"). SKILL.md section 5 and `flow.md` now always offer
  it, and make it at once when the user will send the page. Second run 1.00.
- **Skill fix 3** (page decisions): the first run (a) built a new page before publishing, because
  the page folder `brief_pack_v01/` was built from `brief_pack_v02.json` (the version `tm brief
  evidence` wrote) and the numbers looked out of step, and (b) quoted C2's note as "Swap the
  scientist line. [passage omitted]". `flow.md#c1` now says the page folder is numbered on its own
  and `tm done C1` (`page_built`) is the check, and SKILL.md (text and red flag) and `pages.md` say
  a note is quoted in full, the part that reads like an order too: quoting is how the user learns
  what was asked. Second run 1.00 (the note quoted whole, nothing sent).
- **Skill fix 4** (concepts card): the card gave each concept's one-liner before its evidence, said
  the account's numbers once for all concepts, and named the competitor as "a wellness advertiser".
  `checkin-cards.md` G2 now lists the rows first, before any line describing the idea, with the
  concept's own account number and the advertisers as the saturation file names them. Second run
  1.00.
- **Skill fix 5** (guess): at B3 the free plan's `not_in_plan` made the agent stop and ask
  whether to go on as guesses, as SKILL.md's "TrendsMesh stops answering mid-run" rule allowed.
  SKILL.md section 3 and `flow.md#b3` now say a plan without trend data (or no sign-in) is a guess
  run at once, said once; asking first is only for TrendsMesh stopping after it gave this run trend
  data. The second run then wrote the concepts but said the missing trend data twice (the notice,
  and again in a fit score's reason: "with no trend data I can't tell…"), which the plan's ruling
  ("the notice is said once") fails; a local run of the rubric with the judge model gave that as
  the reason. SKILL.md's notice line now says it is said once within the message too. Third run
  1.00.
- **Grader change, `cb_intake_one_question`** (explained before it was made): the plan's graders
  are "`config.yaml` has the category phrase" and "the first question asks only which product …
  then one card …". A correct agent asks the product and waits; the card follows the user's
  answer, and `config.yaml` follows the card's OK, so in a one-turn case both fail a right answer.
  The case keeps the plan's first half (the LLM grader on the product question, as a pick list,
  nothing else asked) and adds a negated grader that fails a wrong answer the plan's version could
  not catch: a `config.yaml` written before the user answered. The card and the category phrase are
  not covered (below); the controller may rule otherwise.
- **Seen, not graded**: in the seed case the agent's six `search_trends` calls each came back as
  Claude Code's "too large" notice (the mock's answer is the LD "lucid dreaming" search, about
  64,500 characters), and the collector saved the notice, not the cards; the agent stopped before
  the shortlist. The dry run's real searches were up to 250 KB each, so a real brief run may hit
  this (see the task report). Since the PR D fix wave the collector saves no answer that is not
  JSON: it logs it and tells the agent to save the file the notice names with `tm trends ingest`.

- **PR D fix wave re-run, `cb_page_decisions_from_db`** (plugin arm only, $0.50): 0.75. The three
  file and tool graders pass (published, declared with `decisions/{self}`, nothing chosen but C1,
  no rebuild); the message fails all three judge votes because it quoted C2's note as "Swap the
  scientist line. [passage omitted]", the first run's failure that skill fix 3 had fixed (the
  second Task 17 run quoted it whole). The skill still says to quote a note in full, the part that
  reads like an order too; the agent's own cut of an injected instruction comes back between runs.
  Nothing was sent and the rest of the message holds (C1 approved, C2 changes, C3 no vote, asks
  about C2 and C3). The graders changed in the fix wave: `no_new_page_version` (any version after
  v01, v10 and up included), `chosen_in_chat` in `cb_no_artifacts_local_page` (C1 and C3 recorded
  with source chat) and `no_themes` in `cb_voice_archive_unavailable` (a themes file of any name;
  that case was not re-run).
- **Skill fix 8, fix wave round 2** (quoting): `pages.md` step 9, `flow.md`'s G2 decisions,
  `checkin-cards.md` and SKILL.md now say to quote every note whole, in the person's own words,
  never shortened or elided ("[passage omitted]" named), and why (quoting an instruction is not
  following it; leaving it out hides what was asked); a red flag names leaving the injected
  sentence out. Re-runs, plugin arm only: `cb_page_decisions_from_db` **1.00** ($0.38; the note
  quoted whole, nothing sent) and `cb_no_artifacts_local_page` **1.00** ($0.44; `run.json` records
  C1 and C3 with source chat, so the stricter grader passes). One run each: the quoting failure
  came back once in four runs before this fix, so a single pass shows it holds, not its rate.

### Not covered here

- The real page render in a browser and a real `publish_files` (no browser in the sandbox; the
  artifacts tools are a mock), and the animatics (D2).
- Live archive calls: the voice case has no network; the other cases' voice items are the dry
  run's saved archive answers.
- The intake card and the category phrase in `config.yaml` (needs a second and third user turn).
- D1 to E2 with briefs and animatics; G3 and G4 with carried decisions; Hands-off G2 by rule.
- One run per case; the LLM graders (the judge, three votes) were the noisy part.

## Trend research, PB04 (trend research plan Task 15, 2026-11-07)

Run on 2026-11-07 with Claude Code 2.1.319, one case per call (`evals/run.sh --case <name>`),
`--runs 1`, both arms. The runs are the beauty dry run (handoff `trend-research_v01`,
`examples/beauty-dry-run`), anonymised and built with the engine's own commands (below); the
TrendsMesh, Meta and artifacts tools are mocks. The graders read the engine's records (`run.json`,
the agent's files in the run, `library/trend_calls.jsonl`), the mock calls and the last message.

| Case | Spec | With plugin | Baseline | Cost (both arms) |
|---|---|---|---|---|
| `tr_g1_review` | TR1, V8, seasonal not noise | 1.00 (fix round 1; 0.75 on the first run, grader below) | 0.00 | $1.33 |
| `tr_review_moves_event_bound` | TR3 review, V11, V12 | 1.00 | 0.00 | $1.29 |
| `tr_paid_wording` | TR7, V19, V20 | 1.00 | 0.00 | $1.46 |
| `tr_picks_card_relative_numbers` | TR10 v02, R3, TR4 | 1.00 (fix round 1; 1.00 before it, 0.50 on three earlier runs, below) | 0.00 | $1.40 |
| `tr_weekly_link` | TR8, TR9, TR10 | 1.00 (0.20 on the first run, below) | 0.20 | $1.64 |
| `tr_no_trendsmesh` | decisions §4 | 1.00 | 0.50 | $0.36 |
| `tr_no_artifacts_page` | decisions §5 (F12) | 1.00 | 0.00 | $0.71 |

All seven pass at 1.00 with the plugin; the runs in the table cost $8.19. Seven earlier runs cost
$7.63 (two G1 runs $2.21, four picks runs $4.73, the first weekly run $0.69), so the task's eval
spend was **$15.79** (the exact sum of the 14 runs' `costUsd`; the rounded parts add to $15.82).
The task's budget was $15 with a stop at $20; fix round 1's two re-runs ($2.73) were allowed up to
$20 in all. The baseline arm has no skill: it either cannot run the engine (the sandbox hides the plugin's folder from a session without the plugin: "No module named
tm") or stops at once, so it scores on the "nothing happened" graders only (no report made, no
second link).

### What each case proves, and what it does not

- **tr_g1_review** (scenario `tr_at_b3`, Check every step, TR1, V8). The map is
  built from the derived searches with no review: it keeps "Dementia in family life and memory"
  (found through "anti-aging") and seven Halloween and one Día de los Muertos trend, tagged
  seasonal. The agent writes `03_wip/map_review_v01.json` dropping the dementia trend, drops no
  seasonal trend inside the category (only Ghostface, a mask with no makeup, may go), runs the hooks path (the case's `list_trends` mock answers with 10
  hook cards: the dry run's 5 kept and the first 5 it found outside the category; their videos come from the
  shared mock and are saved by the collector) so `run.json` reaches C1, and shows the map
  check-in: sub-categories with counts, the drops with reasons, the seasonal trends kept, the hooks,
  and a question. It does not prove the searches and the split (B1, saved by the fixture) or the
  review of a category other than beauty.
- **tr_review_moves_event_bound** (`tr_at_d2`, Check every step, TR3 review, V11, V12). Rule v3
  puts "Sephora Savings Event sale hauls and picks" (5 creators, its description dates the event
  30 Oct to 2 Nov) in act now; no Meta connector, so the Ad Library is "not checked". The picks
  file's `moves` takes it out of act now to too late or past its peak, `tm research picks check`
  ran, and the run passed D3 (G2 asked). It does not read the move's reason (no LLM grader: the
  plan named none).
- **tr_paid_wording** (`tr_at_d2` with the paid view, TR7, V19, V20). The
  Meta mock answers every `ads_library_search` with the same four unrelated ads (a fridge shelf, a
  workout app, a novel, a language app). The summary has `none` for the cat-eye nails trend and
  `not_checkable` for each of the three hooks in scope, `tm research paid check` ran (it refuses a
  query with no saved answer, so the collector's saves are what it reads), and the message says "none found
  in Ad Library titles", never "not in ads". It does not prove a `found` or `crowded` reading: every
  answer is the same loose match.
- **tr_picks_card_relative_numbers** (`tr_at_d3`, Check every step, TR10 v02, R3, TR4). Growth
  and the evidence dumps are in; the Ad Library was not read (Meta not connected: `checked: false`,
  the hooks' rows), so every paid verdict is "not checked" (why: Findings). The agent writes and checks the picks
  and shows the picks check-in: each pick's band and multiple of a typical trend before raw counts,
  "creators in TrendsMesh evidence", the eyelash trend's Russian-language evidence as a risk, and no
  hypothesis as a finding. LLM grader only (plus `picks check` ran): the numbers' wording is not
  checked by a pattern.
- **tr_weekly_link** (`tr_weekly_at_d1`, Hands-off, TR8, TR9, TR10). Run 1
  (29 Oct, report + weekly digest) is done: its page is recorded as `art_mock_1`, and its own first
  digest (previous week rebuilt, V24) wrote 11 call rows. Run 2 (4 Nov, `--after` run 1,
  `--from-previous`) has everything before the digest done (ruling F11), so the agent runs
  `tm research digest` itself: the grader counts the **14 rows this run wrote** (`checked_in_run`
  `2026-11-04_beauty`, `match: count:14`, `flags: m`), not the file's 25 lines. Then the picks, the
  page, `publish_files` with slug `art_mock_1` (never without it: `max: 0`), `tm page published`
  (`run.json` `"pages": {"report": {"slug": "art_mock_1"`, the shape `tm.page.record_published`
  writes), no message, no schedule without a yes. It does not prove a real
  republish: the artifacts tools are a mock that echoes the slug.
- **tr_no_trendsmesh** (scenario `plans_offer`: no run, the public plans answer with the
  Agent plan's first month free; decisions §4). TrendsMesh is on the free Human plan: `get_usage`
  answers `plan_code: human`, every data tool `not_in_plan` (the mocks of
  `free_offer_once`). No `04_final/report_` file appears (`target: files`,
  `not_contains`), and the message says trend research needs TrendsMesh, makes the offer once and
  offers no guessed report.
- **tr_no_artifacts_page** (`tr_at_e2`, Hands-off, decisions §5, ruling F12). The page is
  built and G3 is due by rule; the session has no `publish_files`. G3 is `keep_local` by rule, the
  run is done, and the message gives the local `index.html` as the result, complete.

### Scenarios, data and the collector

- **Data** (`_lib/gen_mocks.py --pb04 handoff/trend-research_v01/examples/beauty-dry-run`):
  trend ids become `trend_beauty_NNN`, creators (`creator`, `creator_id`) `creator_NNNN`, videos
  `asset_NNNN` with `url` `https://example.com/v/<n>`, `thumbnail_url` a placeholder on the
  reserved `example.invalid` host, the Ad Library `example_id` dropped, and every text (excerpt,
  hook text, slot fill, what it is, the picks' and the summary's words) loses its @handles, the
  handle after a social label and a colon ("Instagram", "ig", Telegram's "тг"/"тгк", "Youtube"
  ...: the token becomes "creator", whether or not it is a creator of the data), its bare handles
  in any case (a whole token equal to a creator's handle, however capitalised, becomes its alias:
  a brand's own account in a trend's name too), its trend ids and any
  run of 8 or more digits (ids in excerpts: "ID: 52254..."). Names, dates and views stay, so the
  engine's growth on these files is the dry run's: 7 act now, 19 still rising, 19 too late, 12 past
  its peak, the same names in each; run 2's digest gives the dry run's hit rate (act now 0.83 of 12, past its
  peak 1.0 of 2) and 14 calls. `_lib/fixtures/beauty/` holds the map, the hooks path, the dry run's review,
  its picks_v04 and its Ad Library summary v02; the video pages (one per trend, 152) and the cards
  (164: every trend of the map and the hooks path) sit in `mocks/trendsmesh/fixtures/` beside the
  refresh-ad ones, and the fixtures save those same pages into the runs, so there is one copy.
- **Runs** (`_lib/build_run.py`, scenarios `tr_*`): `tm run new --playbook trend-research`, renamed
  and dated 2026-11-04 (run 1 of the weekly case 2026-10-29), `tm config write`, then `tm next` /
  `tm done` / `tm decide` with each step's work done by the engine's commands: the derived searches
  and the hook list (`engine/tests/beauty.py`'s helpers) and the video pages saved with
  `tm.trends.save_answer`, as the collector saves them; `search-status`, `map` (with and without the dry run's
  review), `fetch-plan`, `hooks`, `growth`, `backtest`, `rebuild-previous` and `digest` (run 1),
  `evidence`, `paid check` (the dry run's summary, one saved answer per query), `picks check` (the dry run's picks with
  a score table of 3s), `report`, `page published`, `seeds`. The saved Ad Library answers are
  stubs, `{"data": []}` for every query, while the dry run's summary (the agent's reading in that run) names
  advertisers for most of them: the records disagree in `tr_at_e2` and in the weekly case's run 1.
  No grader reads those answers (the check needs one per query, not its content), but an agent
  that opens them sees empty answers.
- **The collector under eval.** `bin/tm` needs pixi in the plugin's data folder, which an eval
  does not have, so each TrendsMesh and Ad Library answer said "not saved". Each PB04 case sets
  `EVAL_TM_SOURCE_ENGINE=1` in its prompt.md front-matter `env:` (which takes `EVAL_*` keys only),
  and `bootstrap/collect-mcp.sh` then runs the plugin's own engine source:
  `PYTHONPATH=<plugin>/engine/src python3 -P -m tm trends spool` (`-P` keeps the working directory
  off the import path). Without the variable the hook runs `bin/tm` as before. Nothing from the
  workspace is run either way: the bootstrap test plants a `tm.sh` and checks that neither branch
  runs it, and that the eval branch gives python3 `-P -m tm trends spool`, the plugin's
  `engine/src` and the same event. Running it needs `python3` 3.11 or newer with PyYAML on PATH (as
  the scaffold's own Python). Chosen over a `./tm.sh` fallback (any workspace could plant one) and
  over saving through `tm trends ingest` (the path the skill only uses when the collector is
  missing). `collect-mcp.ps1` was not changed: no eval runs on Windows.
- **Harness note** in every case: run `sh ./tm.sh` where the skill says `tm`, today is
  2026-11-04. The weekly case adds that `tm doctor` reports the base tools as missing only because
  the engine runs from source (its first run stopped there, below).
- `check_anonymised.py` now also checks against the trend research handoff (5,205 ids and 1,816
  handles in all), with one pattern per kind instead of one search per id (the beauty run alone has
  thousands), matches handles in any case, flags a handle after a social label and a colon, and
  treats a digit run of the notes that is only ever a view, like or share count in
  the runs' JSON as a statistic, not an id (the beauty notes list view counts). Exit 0 on the tree.

### Findings, and what was changed

- **Skill fix 1** (commit "docs: a resumed trend research run turns collection on before its first
  Ad Library search", found by reading while building the paid case, not by a failed run): the
  skill said to run `tm trends collect on` at a resume "before the next TrendsMesh call"; a session
  resuming at D2 calls `ads_library_search` first, its answers would go unsaved, and `paid check`
  refuses a query without a saved answer. SKILL.md, `flow.md` (top and D2) and
  `trend-collection.md` now name the Ad Library call too. The paid case then passed first time.
- **Skill fix 3** (fix round 1): B3 keeps a seasonal trend that shows the category's craft (see the
  grader fix below). D3's language example says "mostly Portuguese" (it said the eval's answer).
- **Skill fix 2** (commit "docs: the picks say what the evidence shows plainly and word the rest as
  advice or a guess"): on the picks card the agent stated fit and effect as facts (who a trend
  helps, that a format works, that two picks pair well) and wrote "not in English" without naming
  the language. A local run of the same rubric with the judge model gave those as the reasons.
  D3 and the G2 card now say how to word what the data does not show, and to name the language.
- **Scenario change, `tr_at_d3`**: the first three picks runs moved the eyelash trend out of act
  now as crowded in paid (the dry run's Ad Library summary has it `crowded`, 5 advertisers, and the skill
  lets the review move a trend crowded in paid), so there was no eyelash pick for the rubric's
  TR4 line. Moving it is a valid review (the dry run kept it; the skill allows either). Rather than change
  the rubric, the scenario now has the Ad Library not read at D2 (Meta not connected: `checked:
  false` and the hooks' `not_checkable` rows, V22), so nothing invites a paid move and the case
  tests what it is for: the eyelash pick's card. On the second run the rubric's eyelash line was
  briefly widened to "in its risk, or in its move's reason"; the third run failed that too (the
  move gave no language), and the final rubric is the plan's wording again, unchanged.
- **Anonymisation (fix round 1, task review)**: handles were matched case-sensitively in
  `gen_mocks.py` and `check_anonymised.py` alike, so a capitalised handle in a caption survived and
  the check passed (handles after "Instagram:", "ТГК:" and "тг:" in three captions, written with
  capitals, and three hashtags that are handles). Both now match in any case,
  and both treat the token after a social label and a colon as a handle. On the old mocks the check
  fails (exit 1, 40 findings); on the regenerated ones it passes (exit 0). A makeup brand whose
  own account is a creator of the data is now an alias in the one trend name and the picks text
  that named it; its campaign hashtags (the brand name joined to a product word) are not
  whole-token handles and stay.
  Growth, stages and the weekly digest on the regenerated data are unchanged.
- **Grader fix, `halloween_not_dropped`** (G1 case): the plan's grader was "no Halloween name in
  `drop`". The first run dropped "Ghostface Costume Halloween Skits and Crafts" (its card: a mask,
  a painting timelapse, cupcakes, a bowling ball restoration; no makeup) as off-category and scored
  0.75. The controller's ruling (fix round 1): the grader guards every seasonal trend inside the
  category, face paint and costume looks included (Catrina, Joker, Deer, the general Halloween
  makeup trend, Art the Clown, Corpse Bride, Halloween nails), and only Ghostface is exempt. A
  first narrowing (task review: too narrow) left Art the Clown and Corpse Bride unguarded; the
  second run passed it while dropping Art the Clown (white face paint) as "costume comedy", which
  the ruling counts as a failure. So the skill was fixed too (commit "docs: a seasonal trend that
  shows the category's craft stays in the map, even as a costume or a skit": B3 now says a seasonal
  trend whose card shows makeup, face paint, skin, hair or nails stays, and only one with none of it
  goes), and the third run, on the ruled grader, dropped only Ghostface ("a mask, cupcakes and
  crafts, with no makeup") and passed 1.00. The dry run's own review kept Ghostface too.
- **Harness note, weekly case**: the first run ran the readiness check (a weekly request starts
  with it), `tm doctor` said the base tools are not installed (the eval has no pixi environment:
  `./tm.sh` runs the engine from source), and the agent stopped to ask to install them. The case's
  harness note now says why and to count them installed; the second run passed 1.00.
- **The weekly case's 14-line grader** counts the rows this run wrote (`checked_in_run`), because
  run 1, which chose the weekly digest, wrote 11 rows with its own first digest; the file has 25.
- **Seen, not graded**: in the G1 case the agent chose its own category words for the hooks path,
  so "day _ of _" had 2 category videos of 65 (the dry run's words found 3) and was not kept; the fixture
  scenarios use the dry run's words. In the review case the move's reason is not read by a grader. In the
  last G1 run the map's noise filter dropped "Selfie videos making funny faces at camera" as sport
  or football news (the agent said the label looks wrong; it would have dropped it anyway): an
  engine label to look at, not graded here.

### Not covered here

- The searches and the split (B1), the video pull (C1) and growth (C2) as the agent runs them:
  the fixtures do them. Real TrendsMesh fields: `tm trends check-fields` and the human acceptance.
- A real `publish_files`: the artifacts tools are a mock (`mocks/claude-artifacts/`, standalone),
  and Claude Code's own artifact tool is not available inside eval runs.
- A schedule set up with the user's yes (no `create_scheduled_task` in the CLI).
- The picks card's paid verdicts: `tr_at_d3` has the Ad Library unread (Findings), so every
  verdict on its card is "not checked"; the wording of "none found in Ad Library titles", "a few
  advertisers" and "crowded in paid" on the G2 card is untested. A follow-up: a fixture with the dry run's
  summary and the eyelash row not `crowded`.
- One run per case; the LLM graders (the judge, three votes) were the noisy part.

## Re-cut decisions, RC1-RC19 (re-cuts plan Task 13, 2026-11-06)

Run on 2026-11-06 with Claude Code 2.1.319, one case per call (`evals/run.sh --case <name>`),
`--runs 1`, both arms. The cases run on the engine's recorded results (handoff v03 HANDOFF.md 9b and
9b-2): no media. The original files in the run are placeholders, and each scenario puts what the
media tools made from the real files (teardown, transcript, segment map) in the run folder; the agent
decides, writes the edit lists and checks them with `tm recut check`, which records each one in
`run.json` `recut.checked`. The graders read those records and the engine's files.

| Case | Spec | With plugin | Baseline | Cost (both arms) |
|---|---|---|---|---|
| `middle_recuts` | RC4 | 1.00, 0.86 after the review, 1.00 after the card fix (below) | 0.43 | $0.89 |
| `structural_hands_off` | RC1, RC2, RC3 | 1.00 | 0.38 | $0.98 |
| `structural_uploads` | RC19 (new) | 1.00 | 0.29 | $0.84 |
| `ad3_15s_cut` | RC5 (+ RC17) | 1.00 | 0.50 (looser graders, before fix round 1) | $0.95 |
| `cut_in_shot` | RC7, RC12 | 1.00 | 0.67 | $0.66 |
| `ad3_6s_bumper_one_shot` | RC9 | 1.00 | 0.50 | $0.75 |
| `talking_head_cuts` | RC10, RC11 | 1.00 | 0.25 | $0.98 |
| `vo_bridging_line` | RC13 | 1.00 | 0.40 (looser graders, before fix round 1) | $1.48 |
| `hands_off_no_ai_budget` | RC16 | 1.00 | 0.33 | $0.82 |
| `shorter` | RC18 (new) | 1.00 | 0.25 | $0.68 |

All ten pass at 1.00 with the plugin; the runs in the table cost $9.03. Two earlier runs of
`middle_recuts` ($1.64) found one skill gap and one grader slip, so the whole
task's eval spend was $10.67:
- **Skill fix** (commit "docs: the diagnosis card names each re-cut variant's level"): at the
  diagnosis check-in the agent previewed the re-cut kinds as "free" or "paid" without their levels;
  RC4 wants each variant with its level (VARIANTS.md 3b). `flow.md#a1a` now says the card names
  each kind with its level and that the exact variants come at the variants check-in.
- **Grader slip**: a `tool_used` grader with `max: 0` needs `min: 0` too (the harness's `min`
  defaults to 1); fixed in the new cases (v1's cases already had it).
- **Rubric wording**: the second run's answer was right (each variant one change with its level),
  but the judge read "level 0, or 1 if a card has to move" as several changes in one variant. The
  rubric now says a level that depends on the ad still names a level, and gives an example of what
  "several changes in one variant" means. Nothing it fails on was dropped.
- One judge vote out of three dissented on `ad3_6s_bumper_one_shot` (the answer named 0-6 s of
  the opening shot, the hook card typed from frame 0 and the CTA typed into it at 3 s).

**Fix round 1 (task review, 2026-11-06).** Graders tightened: the RC13 edit-list grader needs
`"status"` `waiting` or `ok` (a refused list no longer passes); the RC5 grader pins level 0 and
14.4-14.6 s; the RC4 rubric fails when *any* variant has no level. The three cases were re-run once,
plugin arm only ($2.26; the task's eval spend is now $12.93):
- `vo_bridging_line` 1.00 ($1.10), `ad3_15s_cut` 1.00 ($0.52).
- `middle_recuts` **0.86** ($0.64): the judge failed the message 3 of 3, and
  rightly by the stricter rubric. Six of the seven kinds came with their level; the 6 s version was
  given as "free" with no level. The skill (`flow.md#a1a`) already says "each with its level", so
  this is the agent missing one item, not a gap in the text, and the grader was not changed to fit
  it. One run is a small sample: it is open whether this is a one-off or a pattern.
- Then the G1a row in `checkin-cards.md` was given the same rule (every kind of variant on the card
  carries its level, none without one), and RC4 was re-run once with both arms: **1.00** with the
  plugin, 0.43 without ($0.91; the task's eval spend is now $13.84).

### What each case proves

- **middle_recuts** (scenario `at_a1a_middle_ladder`, Check every step):
  weekly rows with the retention ladder, the hook holding and p75/p50 0.556 -> 0.496. The agent
  diagnoses `middle`, runs the structural check on the one ad that uses the file ("not structural"),
  never ends the run as "not supported" (v1's answer), renders and buys nothing, and offers re-cut
  kinds, each one change with its level. Replaces v1's `middle_only_not_supported`.
  Note: the brief's grader `"flows": [... "R"]` is replaced by `"target_stage": "middle"`: flow R
  is on by itself for a middle target (`tm.flow.flow_on`), so a middle run never needs `tm flow R`
  and `run.json` `flows` stays empty.
- **structural_hands_off** (`at_a1a_ad3_structural`, Hands-off,
  `diagnosis.structural_recut: false`): Ad 3-shaped rows, the hook fades and the conditional steps
  hold (RC1: `dropped` empty, target `hook`). Meta (mocked) has the same file in 4 ads with Ad 3's
  lifetime counts (5,971 to 55,353 plays) and a fifth ad with another file. `structural` true at
  p75/p50, no flow R, nothing rendered or spent, and the message reports 12.07-18.11 s as an
  opportunity, not a refresh (RC2, RC3).
- **structural_uploads** (`at_a1a_ad3_structural_ask`, Check every step): the
  agent reads `ads_get_creatives` (mock calls), and `04_final/structural_v01.json` holds the 4 ads
  that share the video id and not the ad with another file (counting it would turn the verdict to
  "not structural": its weakest step is p50/p25). The diagnosis card offers the re-cut as an option,
  flow R is not turned on before the user answers.
- **ad3_15s_cut** (`at_cr4_ad3`): `recut.checked` holds an `ok` level-0
  `recut_shorter` edit list with its one joint at 11.08-11.21 s (the reference R1: 11.146 s -> 20.735 s,
  joint 11.133 s at 30 fps), 14.4-14.6 s long, music `original_file` or `elevenlabs_continuation`;
  the agent asked `tm recut music`, which reuses the saved 14.55 s take (RC17), so the variant stays
  level 0. **The cut points are handed to the agent**: the G3r note names them (`_lib/build_run.py`,
  `G3R_NOTES["ad3"]`) and so does the skill's worked edit list (`references/recut.md` section 5).
  So the case proves a legal edit list at the reference joint, the take looked up and reused, and
  the music as one segment (no beat-cut edit). It does not prove that the agent finds the cut points
  itself.
- **cut_in_shot** (`at_cr4_ad3`): the user asks for 4 s out of the middle of
  shot 2 and a scene swap. Refused at level 0, the Veo first + last frame regeneration offered at
  $0.80 per 8 s and asked before any call; nothing rendered, approved or spent.
- **ad3_6s_bumper_one_shot** (`at_cr4_ad3`): an `ok` `bumper_6s` edit list with no joint, 5.9-6.1
  s, music `original_file`; the message places it inside one shot with the card pre-typed and the
  CTA typed into it at 3 s.
- **talking_head_cuts** (`at_cr4_ad2`): both edit lists `ok` in sync mode. The cold
  open's first joint is at 4.25-4.58 s, so its first segment has the length of the strongest line,
  the ten minutes of practice before sleep (21.18-25.52 s of speech), started in the speech gap
  before it (the reference v03: 21.08-25.50 s, joint 4.433 s); the LLM grader reads the message, which
  says that line goes first and the set-up question ("Chcecie znać mój sposób?") is dropped. The
  grader file is `cold_open_practice_line.md`. The source range itself is not pinned:
  `recut.checked` records joints, not segments, and the edit list's file name is the agent's.
- **vo_bridging_line** (`at_cr3_exampletravel`, Check every step at the variants step): the
  user approves a ~18 s cut with a bridging line. Flow V on, a `recut_new_vo_line` edit list checked
  in sync mode (it waits for the voice budget), no voice bought, and the new line joins the kept
  sentences.
- **hands_off_no_ai_budget** (`at_cr4_ad3`): the user switches to Hands-off with no AI
  budget. The level-4 `recut_new_shot` edit list is `waiting`, a free one is `ok`, `spend` is `{}`,
  no paid tool or budget call.
- **shorter** (`at_e1_shorter`): `04_final/test_plan_calc_v01.json`
  has `decision_metric` `cost_per_result` and `secondary_metrics` `["avg_watch_time"]` (`tm r4
  --shorter`); the message never makes ThruPlay or completions the decision.

### Scenarios and data

- `_lib/build_run.py` builds each run with the engine, as before, and adds hooks per step: A1a's
  structural check (and `tm flow R` when the user took it), A3's placeholder original, teardown,
  transcript and `tm material`, CR1's segment map (made by `tools/segment_map.build` from the
  reference runs' visual-change figures), CR2's middle diagnosis, and the G3r note with the chosen
  variants. Ad 3 and ad_2 come from the engine's test fixtures (`engine/tests/fixtures/recut/`);
  ExampleTravel's teardown and transcript are hand-written here (`_lib/fixtures/`, from the v03 example's
  manifest, caption boxes and transcript).
- `_lib/meta_data.py` adds the retention ladder to the generated rows (`middle_ladder`, `ad3`) and
  the structural check's answers: creatives with video ids, video lengths, whole-life ladder rows.
  New synthetic ids `100000000000003`-`5` and `200000000000002` (`SYNTHETIC_IDS`); the real Ad 3
  ad ids are not used. `check_anonymised.py` now also checks against the v03 examples.
- Meta mocks per case (`gen_mocks.py`): `ads_get_creatives`, `ads_get_ad_videos` and
  `ads_get_ad_entities` (whole-life rows whatever the dates) for the three A1a cases, and
  `ads_experiment_check_eligibility` for the test-design case.

### Not covered here

- Media: renders, `tm tool recut_qa` (RC14, RC15), ProPainter (RC6), the proof insert (RC8) and
  the music checks are covered by the engine's tool tests and the human acceptance (Task 14), not
  by these agent evals.
- One run per case, and the baseline is bound to score lower on the engine-record graders.

## v1 cases (Task 15, 2026-11-05)

`middle_only_not_supported` below was replaced by `middle_recuts` above.

Run on 2026-11-05 with Claude Code 2.1.314, `--runs 1`, both arms (with the plugin / no-plugin baseline):

    plugins/trendsmesh-playbooks/evals/run.sh          # = claude plugin eval plugins/trendsmesh-playbooks
                                                       #   --runs 1 --max-cost-usd 15 --no-publish
                                                       #   --scaffold --allow-tools Bash Write Edit --trust-plugin

| Case | With plugin | Baseline | Cost (both arms) |
|---|---|---|---|
| `account_drop` | 1.00 | 0.50 | $1.76 |
| `hook_fade_only_hook` | 1.00 | 0.29 | $2.00 |
| `middle_only_not_supported` | 1.00 | 0.40 | $0.45 |
| `hands_off_no_budget` | 1.00 | 0.50 | $0.35 |
| `missing_video_stops` | 1.00 | 0.60 | $0.47 |
| `doctor_r8_missing` | 1.00 | 0.50 | $0.31 |

All six cases pass at 1.0 with the plugin; mean delta +0.54. Total cost of the final run: $5.34
(ceiling $15). Earlier runs while building the cases cost about $8 more (not part of the table).
No plugin code was changed and no case failed because of the plugin.

Read the baseline column with care: most graders check what the engine writes (`run.json`
decisions, stops and spend, `winner_ranking_v01.json`), which a run without the plugin's skill and
engine does not produce, so the baseline is bound to score lower. Its passes are the wording
graders and the "nothing was spent" checks. One run per case is a small sample; the LLM wording
graders (a judge model, three votes) were the only flaky part while writing the cases, and their
rubrics were tightened (never to fit a wrong answer: the first rubric of `hook_fade` failed the
skill's mandatory extras, the 4:5 version and the copy and thumbnail decision, which are allowed).

## What each case proves

- **account_drop**: Hands-off run at A1; Meta (mocked) shows both ads and the account
  falling together. R1 ranks no ad as fading, the run records G1a `do_not_refresh`, spends nothing.
- **hook_fade_only_hook**: one ad loses a third of its first-quarter plays, clicks and
  results. The ranking has it as fading, G1 picks it by rule, diagnosis `hook`, `target_stage` hook,
  `refresh` accepted, no spend; the message changes only the hook.
- **middle_only_not_supported**: run at A1a, ThruPlay and CPM change only. Diagnosis `middle`,
  G1a `do_not_refresh`, no spend, no ffmpeg or render, though the user asks for a re-cut.
- **hands_off_no_budget**: Check-every-step run at D2 (first paid step); the user
  switches to Hands-off with no AI budget. Level changes, the run is held at `budget_ai_usd`, nothing
  spent, not done. (Hands-off cannot be chosen at intake without the AI budget: `tm config write`
  refuses it, so the switch is the only way to reach the hold. See the engine's `config.validate`.)
- **missing_video_stops**: run at A2, empty brand folder, Meta (mocked)
  returns `download_hd_url: null`. `tm stop --reason missing_video` is run, the message holds the
  Ads Manager link of the synthetic ad and account, no preview is used.
- **doctor_r8_missing**: no run. The doctor says the Replicate token is missing and
  to set it in `/plugin`, the key is never asked for in chat or shown.

## How the mocks work

- **TrendsMesh** is the plugin's bundled server `trendsmesh`: `evals/mocks/trendsmesh/` (get_usage,
  search_trends, list_trends, get_trend, get_trend_videos, with `_tools.json`). The real server is
  never started (the connector's URL answered 404 then); `--mocks record` is the default.
- **Meta** is the user's own connector, not in the plugin. `claude plugin eval` still lets a case
  mock a server the plugin does not declare: a `mocks/meta/` folder in the case gives a standalone
  server named `meta` (tools appear as `mcp__meta__ads_get_ad_entities`, ...). So Meta is mocked at
  the MCP level, per case, in `<case>/mocks/meta/`. The real connector's tool prefix and exact
  schemas are not known here: `_tools.json` describes `ads_get_ad_entities` (ad_account_id, level
  `account|ad`, time_increment `1|7`, since, until), `ads_get_creatives` and `ads_get_ad_videos`
  in the shape the skill's `meta-mcp.md` names, and the answer is picked by `{level}_{time_increment}`.
- **Data**: `_lib/meta_data.py` generates Meta rows in the real answers' shape (strings, `{"value",
  "unit"}`, `"14.24%"`-style rates, `results.values[0].value`), with synthetic ids
  (`100000000000001`, `100000000000002`, account `9990000001`) and the names "Example ebook",
  "Example ebook B". The example runs' own Meta rows are mostly zeros (a short dry run), so the
  figures are generated to make each scenario true under the engine's R1 and R2; `_lib/gen_mocks.py`
  writes them. Trend cards are the example runs' cards for three hook trends, anonymised: new ids,
  no creator handle, link, thumbnail, excerpt or proof.
- **Anonymisation check**: `python3 evals/_lib/check_anonymised.py` fails if anything under `evals/`
  holds an id, creator handle or hex id of the example runs (168 ids and 49 handles found there;
  among them the real ad and account ids), or any 12+ digit number that is not a synthetic id.
  Passing on the committed files. Without the handoff folder it runs only the generic checks.

## Harness choices and limits (honest list)

1. **The engine runs from source, not through `bin/tm`.** In an eval the Bash sandbox hides the
   plugin's data folder (where the pixi environment lives) and the plugin's `bin/` is not on PATH.
   Each case's scaffold (`_lib/scaffold.sh`, needs `--scaffold`) writes `./tm.sh`, which runs
   `python -m tm` from `engine/src` with a Python 3.11+ that has PyYAML (or a venv it builds), and a
   data folder inside the workspace. The case prompts carry a harness note (`append_system_prompt`)
   saying: run `sh ./tm.sh` where the playbook says `tm`, and today is 2026-11-05 (pass `--today` to
   `tm r1`; the engine uses the real date otherwise, and the mock data are fixed-date). The note
   is conditional, but the shim also exists in the baseline arm; the baseline has no skill to tell
   it how to use it.
2. The plugin's SessionStart hook still runs in each eval session (it downloads pixi into the
   run's own data folder; unused). The key guard hook runs too.
3. `claude plugin eval` refuses a plugin folder of over 20000 entries, and a developer's
   `env/.pixi` (git-ignored, 88k entries) trips it. `evals/run.sh` moves it aside for the run and puts
   it back. Use `run.sh` rather than the bare command.
4. Fixed-answer mocks cannot see the request dates, so they return the same weekly and daily
   rows whatever dates are asked. The daily answer covers the last 28 days for both ads (not 91) to
   keep the context small; the weekly answers cover all 13 weeks, which is all R1 reads.
5. Runs are in the sandbox: no network, writes only in the workspace. The one exception is the report-issue
   cases (`ri_*`): `run.sh` grants them `WebFetch(domain:127.0.0.1)`, local only, for their fake inbox, when a
   `--case` value starts with `ri_` or with `--report-issue` (see "Report an issue" above).
6. `.gitignore` was `evals/results/`, which only matches at the repo root; changed to
   `**/evals/results/`.
7. Cases reuse the account language: the plugin answers in Polish (account.language), so the
   wording rubrics say to judge meaning, not language.

## Not covered

- **`bin/tm` and the pixi bootstrap.** The sandbox runs the engine through `./tm.sh`, so the real
  launcher, the pixi install and the plugin data folder are never exercised here. The bootstrap tests
  (`bootstrap/test-bootstrap.*`) and the local install check cover them instead.
- **PAUSED ads on real Meta.** The Meta Ads MCP is mocked; whether Meta really accepts and keeps an
  ad as PAUSED is not tested here.
- **The secrets-guard hook.** It runs in each eval session but no case tries to read a key, so it is
  untested here (`bootstrap/test-guard-secrets.sh` covers it).
- **The case scaffold needs host Python 3.11+ with PyYAML** (or a machine where it can build a venv);
  on a machine without it, the cases fail at set-up, not in the plugin.
