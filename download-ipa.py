#!/usr/bin/env python3
"""Download the latest successful DarkPubg IPA artifact into ./packages.

Usage:
    python3 download-ipa.py                # latest successful run on main
    python3 download-ipa.py --run-id 123   # a specific workflow run id

Authentication: GH_TOKEN env var, or the github.com entry in
~/.git-credentials / /root/.git-credentials.
"""

import argparse
import json
import os
import subprocess
import sys
import tempfile
import urllib.parse
import zipfile
from pathlib import Path

REPO = "dungleioshax-droid/DarkLQ"
WORKFLOW = "build-darkpubg.yml"
OUT_DIR = Path("packages")


def find_token():
    token = os.environ.get("GH_TOKEN") or os.environ.get("GITHUB_TOKEN")
    if token:
        return token
    for path in (Path.home() / ".git-credentials", Path("/root/.git-credentials")):
        if not path.exists():
            continue
        for line in path.read_text().splitlines():
            if "github.com" not in line:
                continue
            parsed = urllib.parse.urlparse(line.strip())
            if parsed.password:
                return urllib.parse.unquote(parsed.password)
    raise SystemExit("No GitHub token found (set GH_TOKEN or configure git credentials).")


def api_get(url, token, raw=False):
    cmd = [
        "curl", "-fsSL",
        "-H", f"Authorization: Bearer {token}",
        "-H", "Accept: application/vnd.github+json",
        "-H", "X-GitHub-Api-Version: 2022-11-28",
        url,
    ]
    result = subprocess.run(cmd, capture_output=True)
    if result.returncode != 0:
        raise SystemExit(f"GitHub API request failed: {url}\n{result.stderr.decode(errors='replace')}")
    return result.stdout if raw else json.loads(result.stdout)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--run-id", type=int)
    args = parser.parse_args()

    token = find_token()
    base = f"https://api.github.com/repos/{REPO}"

    if args.run_id:
        run_id = args.run_id
    else:
        runs = api_get(
            f"{base}/actions/workflows/{WORKFLOW}/runs?status=success&per_page=20",
            token,
        )["workflow_runs"]
        if not runs:
            raise SystemExit("No successful workflow runs found. Push to main first.")
        run = next((r for r in runs if r["head_branch"] in ("main", "master")), runs[0])
        run_id = run["id"]
        print(f"Using run #{run['run_number']} ({run['head_sha'][:7]}): {run['html_url']}")

    artifacts = api_get(f"{base}/actions/runs/{run_id}/artifacts?per_page=100", token)["artifacts"]
    ipa_artifacts = [
        a for a in artifacts
        if (a["name"].startswith("DarkLQ_") or a["name"].startswith("DarkPubg_"))
        and "symbols" not in a["name"]
    ]
    if not ipa_artifacts:
        raise SystemExit(f"No IPA artifact found in run {run_id}.")
    artifact = ipa_artifacts[0]
    print(f"Downloading artifact: {artifact['name']} ({artifact['size_in_bytes']} bytes)")

    OUT_DIR.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        archive = Path(tmp) / "artifact.zip"
        subprocess.run(
            ["curl", "-fsSL", "-H", f"Authorization: Bearer {token}",
             "-o", str(archive), artifact["archive_download_url"]],
            check=True,
        )
        with zipfile.ZipFile(archive) as zf:
            ipa_names = [n for n in zf.namelist() if n.endswith(".ipa")]
            if not ipa_names:
                raise SystemExit("Artifact does not contain an .ipa file.")
            for name in ipa_names:
                target = OUT_DIR / Path(name).name
                with zf.open(name) as src, target.open("wb") as dst:
                    dst.write(src.read())
                print(f"Wrote {target}")


if __name__ == "__main__":
    main()
