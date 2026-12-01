"""The final page's pictures in place of its videos and sounds (issue #152): the published delivery stage (G4) holds one
video, the final's 720p preview, and only under 15 MB; everything else is a picture an agent can look at before it
publishes the page, and the file itself stays in the run folder, its exact path on the page.

    still(run, rel)          a video as one picture: its QA contact sheet when it has one, else a sheet made here
                             (`showcase/<its path>_stills.jpg`, free, local, kept); None when it cannot be made
    beats(run, video, pack)  the final's frames, one per line of the pack's script (its middle), else MOST / 2 evenly
                             spread: `showcase/<stem>_beat_NN.jpg`, at most MOST: [(file, seconds)]

A still that cannot be made (no ffmpeg, a file it cannot read) never keeps the page from being built: the item then
says where its file is.
"""

from __future__ import annotations

import subprocess
from pathlib import Path

from tm import organic_gates
from tm.runfolder import RunFolder

MOST = 12
VIDEO = (".mp4", ".mov", ".webm", ".m4v", ".mkv")
AUDIO = (".wav", ".mp3", ".m4a", ".aac", ".ogg")
WIDTH = 540


def is_video(src: object) -> bool:
    return isinstance(src, str) and src.lower().endswith(VIDEO)


def is_audio(src: object) -> bool:
    return isinstance(src, str) and src.lower().endswith(AUDIO)


def frame(video: Path, at: float, out: Path) -> None:
    """One frame of `video` at `at` seconds, a JPG `WIDTH` wide."""
    from tm.tools import _common as c
    c.run_ffmpeg(["-ss", f"{at:.3f}", "-i", c.media(video), "-frames:v", "1", "-vf", f"scale={WIDTH}:-2", "-q:v", "4",
                  str(out)])


def sheet(video: Path, out: Path) -> None:
    """The video's contact sheet, as take_qa's (6 frames spread over it)."""
    from tm.tools import _common as c, take_qa
    take_qa.contact_sheet(video, c.probe(video)["duration"], out)


def _made(run: RunFolder, out: Path, make) -> str | None:
    """`out` (run-relative), made once by `make(out)`; None when that fails."""
    from tm.tools import _common as c
    if not out.is_file():
        out.parent.mkdir(parents=True, exist_ok=True)
        part = out.with_name(f".{out.stem}.part{out.suffix}")
        try:
            make(part)
            if not part.is_file():      # ffmpeg writes nothing for a time past the end
                return None
            c.replace(part, out)
        except (OSError, ValueError, KeyError, subprocess.SubprocessError, c.ToolError, c.ToolStop):
            return None
        finally:
            part.unlink(missing_ok=True)
        c.record(run, out, "tm page build", None, model="ffmpeg", cost="0 (local)")
    return out.relative_to(run.path).as_posix()


def still(run: RunFolder, rel: str) -> str | None:
    path = run.path / rel
    sheets = sorted((path.parent / "qa").glob(f"{path.stem}_contact_v*.png"))
    if sheets:
        return sheets[-1].relative_to(run.path).as_posix()
    name = "_".join(Path(rel).with_suffix("").parts).removeprefix("03_wip_")
    return _made(run, run.path / organic_gates.SHOWCASE / f"{name}_stills.jpg", lambda out: sheet(path, out))


def times(pack: dict, duration: float | None) -> list[float]:
    """The middle of each script line, at most MOST; without timed lines, evenly over the video."""
    script = pack.get("script") if isinstance(pack.get("script"), dict) else {}
    at = [x.get("at") for x in script.get("lines") or [] if isinstance(x, dict)]
    mid = [(a[0] + a[1]) / 2 for a in at if isinstance(a, list) and len(a) == 2
           and all(isinstance(v, (int, float)) and not isinstance(v, bool) for v in a)]
    if mid:
        return mid[:MOST]
    n = MOST // 2
    return [duration * (i + 0.5) / n for i in range(n)] if duration else []


def beats(run: RunFolder, rel: str, pack: dict) -> list[tuple[str, float]]:
    video, duration = run.path / rel, None
    if not times(pack, None):
        from tm.tools import _common as c
        try:
            duration = c.probe(video)["duration"]
        except (OSError, ValueError, KeyError, subprocess.SubprocessError, c.ToolError, c.ToolStop):
            return []
    out = []
    for n, at in enumerate(times(pack, duration), 1):
        got = _made(run, run.path / organic_gates.SHOWCASE / f"{video.stem}_beat_{n:02d}.jpg",
                    lambda part, at=at: frame(video, at, part))
        if got:
            out.append((got, at))
    return out
