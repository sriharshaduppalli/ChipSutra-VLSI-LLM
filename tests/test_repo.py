"""Repo invariants: one settings file, Modelfiles as the only tag list, scripts without literals.

toolchain.env and modelfiles/ are exported from ChipSutra; these tests catch a hand edit or a
script that reintroduces a hardcoded tag, base model, URL or installer ID.
"""
from __future__ import annotations

import os
import re
import shutil
import subprocess
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parents[1]
MODELFILES = ROOT / "modelfiles"
SCRIPTS = sorted((ROOT / "scripts").glob("*.sh")) + sorted((ROOT / "scripts").glob("*.ps1")) + [ROOT / "setup.ps1"]
REQUIRED_KEYS = {
    "CHIPSUTRA_VLSI_MODEL",
    "CHIPSUTRA_VLSI_DEFAULT_TAG",
    "OLLAMA_URL",
    "OLLAMA_DOWNLOAD_URL",
    "OLLAMA_WINGET_ID",
    "CHIPSUTRA_PYTHON_VERSION",
}


def _env() -> dict:
    out = {}
    for line in (ROOT / "toolchain.env").read_text(encoding="utf-8").splitlines():
        if line and not line.startswith("#"):
            key, _, value = line.partition("=")
            out[key] = value
    return out


def _tags() -> dict:
    """tag -> base model, from modelfiles/Modelfile.<tag>."""
    tags = {}
    for p in sorted(MODELFILES.glob("Modelfile.*")):
        if p.name.endswith(".example"):
            continue
        m = re.search(r"^FROM\s+(\S+)", p.read_text(encoding="utf-8"), re.M)
        tags[p.name[len("Modelfile."):]] = m.group(1) if m else ""
    return tags


VERSION = (ROOT / "VERSION").read_text(encoding="utf-8").strip()


# ---------------- settings and Modelfiles ----------------
def test_toolchain_env_has_exactly_the_required_keys():
    assert set(_env()) == REQUIRED_KEYS
    assert all(_env().values()), "every toolchain.env key needs a value"


def test_default_tag_has_a_modelfile():
    assert _env()["CHIPSUTRA_VLSI_DEFAULT_TAG"] in _tags()


@pytest.mark.parametrize("tag", sorted(_tags()))
def test_modelfile_header_matches_version_and_has_from(tag):
    text = (MODELFILES / f"Modelfile.{tag}").read_text(encoding="utf-8")
    assert f"v{VERSION} " in text.splitlines()[0]
    assert _tags()[tag], f"Modelfile.{tag} has no FROM line"


def test_readme_model_table_matches_modelfiles():
    readme = (ROOT / "README.md").read_text(encoding="utf-8")
    name = _env()["CHIPSUTRA_VLSI_MODEL"]
    rows = dict(re.findall(rf"^\| `{re.escape(name)}:([^`]+)` \| `([^`]+)` \|", readme, re.M))
    assert rows == _tags()


# ---------------- no literals in scripts ----------------
def _literals():
    env = _env()
    yield env["CHIPSUTRA_VLSI_MODEL"] + ":"
    yield env["OLLAMA_URL"].rsplit(":", 1)[1]
    yield env["OLLAMA_DOWNLOAD_URL"]
    yield env["OLLAMA_WINGET_ID"]
    yield from sorted(set(_tags().values()))
    yield "Modelfile.3b"


@pytest.mark.parametrize("script", SCRIPTS, ids=lambda p: p.name)
def test_scripts_take_values_from_toolchain_env(script):
    text = script.read_text(encoding="utf-8")
    found = [lit for lit in _literals() if lit in text]
    assert not found, f"{script.name} hardcodes {found}; read toolchain.env / modelfiles instead"


# ---------------- scripts parse and run ----------------
@pytest.mark.skipif(os.name != "posix" or not shutil.which("bash"), reason="needs POSIX bash")
@pytest.mark.parametrize("script", sorted((ROOT / "scripts").glob("*.sh")), ids=lambda p: p.name)
def test_shell_scripts_parse(script):
    subprocess.run(["bash", "-n", str(script)], check=True)


@pytest.mark.skipif(not shutil.which("pwsh"), reason="needs pwsh")
def test_powershell_scripts_parse():
    files = ",".join(f"'{p}'" for p in SCRIPTS if p.suffix == ".ps1")
    cmd = (
        f"$bad = foreach ($f in @({files})) {{ $e = $null; "
        "[void][System.Management.Automation.Language.Parser]::ParseFile($f, [ref]$null, [ref]$e); "
        "if ($e) { \"${f}: $e\" } }; if ($bad) { $bad; exit 1 }"
    )
    subprocess.run(["pwsh", "-NoProfile", "-Command", cmd], check=True)


def _stub_ollama(tmp_path: Path) -> Path:
    log = tmp_path / "calls.log"
    stub = tmp_path / "bin" / "ollama"
    stub.parent.mkdir()
    stub.write_text(f'#!/bin/sh\necho "$*" >> "{log}"\n', encoding="utf-8")
    stub.chmod(0o755)
    return log


@pytest.mark.skipif(os.name != "posix" or not shutil.which("bash"), reason="needs POSIX bash")
def test_create_all_builds_every_modelfile(tmp_path):
    log = _stub_ollama(tmp_path)
    env = dict(os.environ, PATH=f"{tmp_path / 'bin'}:{os.environ['PATH']}")
    subprocess.run(["bash", str(ROOT / "scripts" / "create-all.sh")], env=env, check=True, capture_output=True)
    calls = log.read_text(encoding="utf-8").splitlines()
    name = _env()["CHIPSUTRA_VLSI_MODEL"]
    for tag, base in _tags().items():
        assert f"pull {base}" in calls
        assert f"create {name}:{tag} -f {MODELFILES}/Modelfile.{tag}" in calls


@pytest.mark.skipif(os.name != "posix" or not shutil.which("bash"), reason="needs POSIX bash")
def test_env_var_overrides_toolchain_env(tmp_path):
    log = _stub_ollama(tmp_path)
    env = dict(os.environ, PATH=f"{tmp_path / 'bin'}:{os.environ['PATH']}", CHIPSUTRA_VLSI_MODEL="my-vlsi")
    tag = _env()["CHIPSUTRA_VLSI_DEFAULT_TAG"]
    subprocess.run(["bash", str(ROOT / "scripts" / "create-all.sh"), tag], env=env, check=True, capture_output=True)
    assert f"create my-vlsi:{tag} -f {MODELFILES}/Modelfile.{tag}" in log.read_text(encoding="utf-8").splitlines()


@pytest.mark.skipif(os.name != "posix" or not shutil.which("bash"), reason="needs POSIX bash")
def test_unknown_tag_fails_before_pulling(tmp_path):
    log = _stub_ollama(tmp_path)
    env = dict(os.environ, PATH=f"{tmp_path / 'bin'}:{os.environ['PATH']}")
    r = subprocess.run(["bash", str(ROOT / "scripts" / "create-all.sh"), "99b"], env=env, capture_output=True, text=True)
    assert r.returncode == 1 and "Available:" in r.stderr
    assert not log.exists()


@pytest.mark.skipif(not shutil.which("pwsh") or os.name != "posix", reason="needs pwsh on POSIX")
def test_powershell_create_all_builds_every_modelfile(tmp_path):
    log = _stub_ollama(tmp_path)
    env = dict(os.environ, PATH=f"{tmp_path / 'bin'}:{os.environ['PATH']}")
    subprocess.run(["pwsh", "-NoProfile", "-File", str(ROOT / "scripts" / "create-all.ps1")],
                   env=env, check=True, capture_output=True)
    calls = log.read_text(encoding="utf-8").splitlines()
    name = _env()["CHIPSUTRA_VLSI_MODEL"]
    for tag, base in _tags().items():
        assert f"pull {base}" in calls
        assert f"create {name}:{tag} -f {MODELFILES / f'Modelfile.{tag}'}" in calls


# ---------------- docs and community files ----------------
def _markdown() -> list:
    out = subprocess.run(["git", "ls-files", "*.md"], cwd=ROOT, capture_output=True, text=True, check=True)
    return [ROOT / line for line in out.stdout.splitlines()]


def test_relative_markdown_links_resolve():
    link = re.compile(r"\[[^\]]*\]\(([^)\s]+)\)")
    broken = []
    for md in _markdown():
        for target in link.findall(md.read_text(encoding="utf-8")):
            if re.match(r"^(?:[a-z]+:|#)", target):
                continue
            path = target.split("#", 1)[0]
            if path and not (md.parent / path).resolve().exists():
                broken.append(f"{md.relative_to(ROOT).as_posix()} -> {target}")
    assert not broken, broken


def test_docs_do_not_describe_the_old_sync_direction():
    """The mirror is exported from ChipSutra; the old mirror-to-ChipSutra sync script is gone."""
    stale = [md.name for md in _markdown() if "sync-vlsi-llm" in md.read_text(encoding="utf-8")
             and md.name != "CHANGELOG.md"]
    assert not stale, f"{stale} still tell readers to run the retired sync script"


def test_security_policy_is_not_the_github_template():
    text = (ROOT / "SECURITY.md").read_text(encoding="utf-8")
    assert "Use this section to tell" not in text and "5.1.x" not in text
    assert "verification@chipsutra.ai" in text


@pytest.mark.parametrize("rel", [
    "SECURITY.md", "CONTRIBUTING.md", "CODE_OF_CONDUCT.md", "LICENSE", "CHANGELOG.md",
    ".github/CODEOWNERS", ".github/pull_request_template.md", ".github/ISSUE_TEMPLATE/config.yml",
    ".github/ISSUE_TEMPLATE/bug_report.yml", ".github/dependabot.yml",
    ".github/workflows/ci.yml", ".github/workflows/codeql.yml",
])
def test_community_and_governance_files_exist(rel):
    assert (ROOT / rel).is_file()


def test_changelog_mentions_the_current_version():
    assert f"[{VERSION}]" in (ROOT / "CHANGELOG.md").read_text(encoding="utf-8")
