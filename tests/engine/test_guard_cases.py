"""The key guard's two engines decide the same on one table of cases (issues 148 and 154).

tests/bootstrap/guard-cases.tsv holds the cases. Each engine on this computer (guard-secrets.sh, and guard-secrets.ps1
under PowerShell 7 and Windows PowerShell 5.1, the one Claude Code starts on Windows) decides every one of them.
tests/bootstrap/test-guard-secrets.sh has the guard's other cases.
"""

from __future__ import annotations

import json
import os
import re
import shutil

import pytest
from test_guard_programs import PLUGIN, _run_ps, _run_sh

TABLE = PLUGIN.parents[1] / "tests" / "bootstrap" / "guard-cases.tsv"


def cases() -> list[tuple[int, str, str, str, str]]:
    """(line number, expected, folder, tool, command), one for each folder a line names."""
    found = []
    for n, line in enumerate(TABLE.read_text(encoding="utf-8").splitlines(), 1):
        if not line or line.startswith("#"):
            continue
        expect, folders, tool, command = line.split("\t")
        assert re.fullmatch(r"allow|deny:[a-z-]+", expect) and tool in ("Bash", "PowerShell"), f"line {n}: {line}"
        found += [(n, expect, folder, tool, command) for folder in folders.split(",")]
    return found


@pytest.fixture
def folders(tmp_path) -> tuple[dict[str, str], dict[str, str]]:
    """({letter: folder}, the guard's environment)."""
    for ws in ("ws", "ws2", "ws3"):
        for run in ("runs/01-refresh-ad", "runs/x"):
            (tmp_path / ws / run).mkdir(parents=True)
        (tmp_path / ws / "runs" / "x" / "a.txt").write_text("", encoding="utf-8")
        (tmp_path / ws / "notes.md").write_text("", encoding="utf-8")
    (tmp_path / "ws" / ".secrets").mkdir()
    (tmp_path / "ws" / ".secrets" / "api_keys.env").write_text("", encoding="utf-8")
    (tmp_path / "ws3" / ".env").write_text("", encoding="utf-8")
    (tmp_path / "code").mkdir()
    home = tmp_path / "home"
    data = home / ".claude" / "plugins" / "data" / "trendsmesh-playbooks-x"
    data.mkdir(parents=True)
    for project in ("proj/src", "my proj"):
        (home / project).mkdir(parents=True)
    try:
        (home / "link").symlink_to(home, target_is_directory=True)
    except OSError:   # Windows without the right to make one: the case is a folder that isn't there
        pass
    env = {k: v for k, v in os.environ.items() if not k.startswith(("CLAUDE_PLUGIN_", "TM_PLUGIN_"))}
    env.update(CLAUDE_PLUGIN_DATA=data.as_posix(), CLAUDE_PLUGIN_ROOT=PLUGIN.as_posix())
    at = {"C": tmp_path / "code", "W": tmp_path / "ws", "W2": tmp_path / "ws2", "W3": tmp_path / "ws3",
          "R": tmp_path / "ws" / "runs", "H": home, "P": PLUGIN, "D": data}
    return {k: v.as_posix() for k, v in at.items()}, env


def _call(at: dict[str, str], folder: str, tool: str, command: str) -> str:
    command = command.replace("⏎", "\n")
    for letter, path in at.items():
        command = command.replace("{" + letter + "}", path)
    return json.dumps({"session_id": "s", "transcript_path": "/t.jsonl", "cwd": at[folder],
                       "hook_event_name": "PreToolUse", "tool_name": tool, "tool_input": {"command": command}},
                      ensure_ascii=False)


def decided(out: str) -> str:
    """What the guard printed, as the table writes it."""
    if not out:
        return "allow"
    answer = json.loads(out)["hookSpecificOutput"]
    assert answer["permissionDecision"] == "deny"
    rule = re.search(r"\(rule: ([a-z-]+)\)", answer["permissionDecisionReason"])
    assert rule, answer
    return f"deny:{rule.group(1)}"


@pytest.mark.parametrize("engine", ["sh", "pwsh", "powershell"])
def test_every_engine_decides_the_table(engine, folders, tmp_path):
    at, env = folders
    table = cases()
    calls = [_call(at, folder, tool, command) for _, _, folder, tool, command in table]
    if engine == "sh":
        outputs = _run_sh(calls, env)
    else:
        program = shutil.which(engine)
        if program is None:
            pytest.skip(f"no {engine} on this computer")
        outputs = _run_ps(calls, env, tmp_path, program)
    wrong = [f"line {n}, {folder}, {tool}: {command}\n    expected {expect}, got {decided(out)}: {out}"
             for (n, expect, folder, tool, command), out in zip(table, outputs) if decided(out) != expect]
    assert not wrong, f"{engine}: {len(wrong)} of {len(table)} cases:\n" + "\n".join(wrong)
