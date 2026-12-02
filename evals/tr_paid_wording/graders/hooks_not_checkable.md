---
# The engine accepted an Ad Library summary (tm research paid check), whichever version: it refuses one that leaves a
# trend in the paid scope out, or gives a hook with no B4 check any level but not_checkable, so its yes means the
# three hooks (trend_beauty_066 to 068) are not_checkable. Reading ad_library_summary_v01.json alone failed an agent
# whose v01 missed a hook, which the check caught and its v02 fixed.
type: regex
target: trace
pattern: 'The Ad Library reading holds'
---
