"""What a stage component gets to build its materials: the run, the page's datasets, the page language, and a
way to put a run file on the page (copied into the page folder's `assets/media/`, never linked outside it)."""

from __future__ import annotations

import json
import re
import shutil
from pathlib import Path

from tm import page
from tm.run_page.template import Datasets
from tm.run_page.words import PREFIX, has, label, plural, t
from tm.runfolder import RunFolder
from tm.stops import Stop

MEDIA_EXT = (".mp4", ".mov", ".webm", ".m4v", ".mp3", ".wav", ".m4a", ".aac", ".ogg",
             ".png", ".jpg", ".jpeg", ".webp", ".gif")
_VERSION = re.compile(r"_v(\d+)$")


class Context:
    def __init__(self, run: RunFolder, folder: Path | None, lang: str, *, local: bool = False):
        self.run, self.folder, self.lang = run, folder, lang
        self.local = local                 # a page opened as a file, never published
        self.ds = Datasets()
        self._put: dict[str, str] = {}
        self.chat: list[str] = []          # the answers an open stage takes in chat (issue #134), by its component

    # words
    def t(self, key: str, **values: object) -> str:
        return t(key, self.lang, **values)

    def plural(self, key: str, count: object, **values: object) -> str:
        """The form of the count `run_page.<key>` that `count` takes in the page's language."""
        return plural(PREFIX + key, count, self.lang, **values)

    def t_or(self, key: str, default: object) -> str:
        """The table's words for `key` when it has them (a stage name, a badge), else `default` as it is."""
        return t(key, self.lang) if has(key, self.lang) else str(default)

    def col(self, key: str) -> str:
        return label("col", key, self.lang)

    def label(self, group: str, key: str) -> str:
        return label(group, key, self.lang)

    def tile_columns(self) -> list[tuple[str, str, str]]:
        return [("label", self.col("metric"), "text"), ("value", self.col("value"), "num")]

    # files
    def rel(self, path: Path) -> str:
        return path.relative_to(self.run.path).as_posix()

    def inside(self, rel: str) -> Path | None:
        """The run file `rel` names, when it is a file inside the run folder; else None."""
        if not isinstance(rel, str) or not rel.strip():
            return None
        path = (self.run.path / rel.replace("\\", "/")).resolve()
        try:
            path.relative_to(self.run.path.resolve())
        except ValueError:
            return None
        return path if path.is_file() else None

    def latest(self, stage: str, stem: str, ext: str) -> Path | None:
        try:
            return self.run.latest(stage, stem, ext)
        except (OSError, ValueError):
            return None

    def newest(self, folder: str, pattern: str) -> Path | None:
        """The newest file matching `pattern` in the run's `folder`: the highest `_vNN`, then the name."""
        base = self.run.path / folder
        found = [p for p in base.glob(pattern) if p.is_file()] if base.is_dir() else []

        def key(p: Path):
            m = _VERSION.search(p.stem)
            return (int(m.group(1)) if m else 0, p.name)
        return max(found, key=key) if found else None

    def json(self, path: Path | None):
        if path is None:
            return None
        try:
            return json.loads(path.read_text(encoding="utf-8-sig"))
        except (OSError, ValueError):
            return None

    def text(self, path: Path | None) -> str | None:
        try:
            return path.read_text(encoding="utf-8", errors="replace") if path is not None else None
        except OSError:
            return None

    def put(self, rel: str) -> str | None:
        """The run file `rel` copied onto the page (`assets/media/<name>`, Windows-safe and unique); its path on
        the page, or None when it is not a media file inside the run."""
        path = self.inside(rel)
        if path is None or path.suffix.lower() not in MEDIA_EXT:
            return None
        key = path.as_posix()
        if key in self._put:
            return self._put[key]
        served = f"assets/media/{len(self._put) + 1:02d}_{page.asset_name(path.name)}"
        if self.folder is not None:
            target = self.folder / served
            target.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(path, target)
        self._put[key] = served
        return served

    def playable(self, rel: str) -> str:
        """The video `rel` as the page plays it (issues #131 item 4 and #182): over the Artifact tool's 15 MB a file
        (`organic_pages.gate.VIDEO_MAX_BYTES`), its 720p preview (`showcase/<stem>_720p.mp4`, made here when it is
        missing, free and local, as Organic AI video's pages do), so the run page builds at that check-in and every
        later one; the full video stays in the run. Any other file is itself. A preview still over the limit is a
        Stop."""
        from tm.organic_pages.gate import VIDEO, VIDEO_MAX_BYTES   # the organic pages load this module
        path = self.inside(rel)
        if (path is None or not rel.lower().endswith(VIDEO) or path.stat().st_size <= VIDEO_MAX_BYTES
                or path.stem.endswith("_720p")):
            return rel
        from tm.tools import deliver   # ffmpeg is reached only for a video over the limit
        preview = deliver.preview_of(self.run, path)
        if not preview.is_file():
            deliver.make_preview(self.run, path)
        if preview.stat().st_size > VIDEO_MAX_BYTES:
            raise Stop(f"{rel} is {path.stat().st_size / 1e6:.1f} MB, and even its 720p preview "
                       f"({self.rel(preview)}, {preview.stat().st_size / 1e6:.1f} MB) is over the page's 15 MB a file, "
                       f"so the run page cannot show it. Make a shorter or lighter preview (tm tool deliver preview), "
                       f"or give the user the video's path; the run continues from the same place.")
        return self.rel(preview)

    def play(self, rel: str) -> dict | None:
        """The media item of the run file `rel`, put on the page: `{"src"}`, and for a video played as its preview
        `full`, the full-size file's run path, which the page names with a Copy button (issue #182); None when it
        is not a media file of the run."""
        if self.inside(rel) is None:
            return None
        shown = self.playable(rel)
        served = self.put(shown)
        if served is None:
            return None
        return {"src": served, **({"full": rel.replace("\\", "/")} if shown != rel else {})}
