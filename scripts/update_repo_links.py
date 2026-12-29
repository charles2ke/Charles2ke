#!/usr/bin/env python3

from __future__ import annotations

import argparse
import html
import json
import os
import re
import sys
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

REPO_OWNER = "charles2ke"
PROFILE_REPO = f"{REPO_OWNER}/{REPO_OWNER}"
README_PATH = Path(__file__).resolve().parents[1] / "README.md"
CURATED_DESCRIPTIONS_PATH = Path(__file__).resolve().with_name("curated_descriptions.json")
SECTION_START = "<!-- repo-links:start -->"
SECTION_END = "<!-- repo-links:end -->"
API_URL = "https://api.github.com/users/{owner}/repos?per_page=100&page={page}&type=owner&sort=full_name"
BADGE_URL = "https://img.shields.io/badge/{label}-{message}-{color}?style=flat-square"
FIELD_COLOR = "0A66C2"
VALUE_COLOR = "2EA043"
DEFAULT_BADGES = ("Software Engineering", "Hands-on learning and experimentation")
NO_DESCRIPTION = "No description provided."

# Repository name (case-insensitive) → (field it impacts, value it adds).
REPO_BADGES: dict[str, tuple[str, str]] = {
    "5-mins": ("Disaster Alerts", "Early warning awareness"),
    "advantage": ("Insurance", "One-stop policy management"),
    "aero": ("Aerospace Engineering", "Applied flight fundamentals"),
    "agent-chaos-monkey": ("Reliability Engineering", "Safer agent failure recovery"),
    "basa": ("Elder Care", "Coordinated caregiving"),
    "beat-it": ("Cancer Information", "Weekly-updated cancer research"),
    "crabs": ("Visa Appointments", "Instant slot alerts"),
    "gitdb": ("Data Storage", "Git-backed persistence"),
    "glue": ("Stamp Collecting", "Collection preserved digitally"),
    "graphql": ("API Engineering", "Flexible data access"),
    "heal": ("Wellbeing", "Small steps toward a better world"),
    "jarvis": ("Personal AI", "Private offline assistant"),
    "legacy": ("Digital Legacy", "Consent-first shared memories"),
    "message-flow": ("Software Design", "Decoupled message handling"),
    "nakshatra": ("E-Commerce", "Streamlined online shopping"),
    "night-sky": ("Astronomy Visualisation", "Accurate sky reconstruction"),
    "open-baby-model": ("Private AI", "Grounded personal answers"),
    "open-card": ("Payments", "Open payment infrastructure"),
    "open-design-patterns": ("Software Design", "Reusable design knowledge"),
    "open-enterprise-force": ("CRM and Work Management", "Accountable AI agents"),
    "open-farming": ("Organic Farming", "Beginner growing guide"),
    "open-mail": ("Email", "Self-hosted mail in one binary"),
    "open-philanthropy": ("Philanthropy", "Pathways into giving and volunteering"),
    "open-portfolio-watcher": ("Investment Research", "Research-to-portfolio workflow"),
    "open-recorder": ("Speech Recognition", "Live thought transcription"),
    "open-tax-break": ("Taxation", "Simplified tax filing"),
    "open-trading": ("FinTech", "Risk-free trading practice"),
    "open-workflows": ("Workflow Automation", "Less repetitive manual work"),
    "pixel": ("Personal Media", "Private permission-controlled albums"),
    "platform-shared": ("Platform Engineering", "Reusable shared services"),
    "si": ("AI Platforms", "Local-first AI app development"),
    "social": ("Social Media", "Coordinated audience engagement"),
    "tit-os": ("Agent Platforms", "Purpose-built agent runtime"),
    "tito": ("Scheduling", "All-or-nothing group release"),
    "tito-docs": ("Collaborative Editing", "Self-hosted real-time editing"),
    "travel": ("Travel", "Easier trip discovery"),
    "workout": ("Health and Fitness", "Consistent training habits"),
    "x-big-brother": ("Digital Privacy", "Control over personal data"),
}

# Collapsible README section → the badge fields it groups, in display order.
DOMAINS: dict[str, tuple[str, ...]] = {
    "AI and Agents": (
        "Agent Platforms",
        "AI Platforms",
        "Personal AI",
        "Private AI",
        "Reliability Engineering",
        "Workflow Automation",
    ),
    "Architecture and Developer Tools": (
        "API Engineering",
        "Data Storage",
        "Platform Engineering",
        "Scheduling",
        "Software Design",
    ),
    "Finance and Insurance": (
        "FinTech",
        "Insurance",
        "Investment Research",
        "Payments",
        "Taxation",
    ),
    "Business and Productivity": (
        "Collaborative Editing",
        "CRM and Work Management",
        "E-Commerce",
        "Email",
        "Social Media",
        "Speech Recognition",
    ),
    "Health and Care": (
        "Cancer Information",
        "Elder Care",
        "Health and Fitness",
        "Wellbeing",
    ),
    "Science and Space": (
        "Aerospace Engineering",
        "Astronomy Visualisation",
    ),
    "Community and Everyday Life": (
        "Digital Legacy",
        "Digital Privacy",
        "Disaster Alerts",
        "Organic Farming",
        "Personal Media",
        "Philanthropy",
        "Stamp Collecting",
        "Travel",
        "Visa Appointments",
    ),
}
DEFAULT_DOMAIN = "More Projects"
ENTRY_PATTERN = re.compile(r"^\d+\. \[([^\]]+)\]\(([^)]+)\) — (.*)<br>$", re.MULTILINE)


def _badge(label: str, message: str, color: str) -> str:
    def encode(value: str) -> str:
        return urllib.parse.quote(value.replace("-", "--").replace("_", "__"), safe="")

    source = BADGE_URL.format(label=encode(label), message=encode(message), color=color)
    alt = html.escape(f"{label}: {message}", quote=True)
    return f'<img alt="{alt}" src="{source}">'


def build_badges(name: str) -> str:
    field, value = REPO_BADGES.get(name.casefold(), DEFAULT_BADGES)
    return f"{_badge('Field', field, FIELD_COLOR)} {_badge('Value', value, VALUE_COLOR)}"


def fetch_repositories(owner: str) -> list[dict[str, object]]:
    token = os.getenv("GITHUB_TOKEN")
    repos: list[dict[str, object]] = []
    page = 1

    while True:
        request = urllib.request.Request(
            API_URL.format(owner=urllib.parse.quote(owner), page=page),
            headers={
                "Accept": "application/vnd.github+json",
                "User-Agent": f"{owner}-profile-readme-updater",
                **({"Authorization": "Bearer " + token} if token else {}),
            },
        )

        try:
            with urllib.request.urlopen(request, timeout=30) as response:
                batch = json.load(response)
        except urllib.error.HTTPError as error:
            raise SystemExit(f"GitHub API request failed: {error.code} {error.reason}") from error

        if not batch:
            break

        repos.extend(batch)
        page += 1

    return repos


def domain_for(field: str) -> str:
    return next(
        (domain for domain, fields in DOMAINS.items() if field in fields),
        DEFAULT_DOMAIN,
    )


def load_curated_descriptions() -> dict[str, dict[str, str]]:
    return json.loads(CURATED_DESCRIPTIONS_PATH.read_text(encoding="utf-8"))


def describe(name: str, about: str, curated: dict[str, dict[str, str]]) -> str:
    """Return the curated wording until the About text it was reviewed against changes."""
    entry = curated.get(name)
    return entry["readme"] if entry and entry["about"] == about else about


def build_repo_lines(repositories: list[dict[str, object]]) -> str:
    curated = load_curated_descriptions()
    groups: dict[str, list[tuple[str, str, str, str]]] = {
        domain: [] for domain in (*DOMAINS, DEFAULT_DOMAIN)
    }

    for repo in repositories:
        full_name = str(repo.get("full_name", ""))
        if (
            full_name.casefold() == PROFILE_REPO.casefold()
            or repo.get("fork")
            or repo.get("archived")
        ):
            continue

        name = str(repo.get("name", "")).strip()
        html_url = str(repo.get("html_url", "")).strip()
        about = " ".join(str(repo.get("description") or NO_DESCRIPTION).split())
        field, _ = REPO_BADGES.get(name.casefold(), DEFAULT_BADGES)

        groups[domain_for(field)].append(
            (name, html_url, describe(name, about, curated), field)
        )

    if not any(groups.values()):
        return "1. No repositories to show yet."

    markdown_pattern = re.compile(r"([\\`*_{}\[\]<>()#|~])")
    sections = []
    position = 0
    for domain, entries in groups.items():
        if not entries:
            continue

        entries.sort(key=lambda entry: entry[0].casefold())
        fields = ", ".join(sorted({entry[3] for entry in entries}, key=str.casefold))
        lines = []
        for name, html_url, description, _ in entries:
            position += 1
            marker = f"{position}. "
            indent = " " * len(marker)
            description = markdown_pattern.sub(r"\\\1", description)
            lines.append(
                f"{marker}[{name}]({html_url}) — {description}<br>\n{indent}{build_badges(name)}"
            )

        sections.append(
            f"<details>\n<summary><b>{domain}</b> ({len(entries)}): {fields}</summary>\n\n"
            + "\n".join(lines)
            + "\n\n</details>"
        )

    return "\n\n".join(sections)


def read_section() -> str:
    contents = README_PATH.read_text(encoding="utf-8")
    match = re.search(
        rf"{re.escape(SECTION_START)}\n(.*?)\n{re.escape(SECTION_END)}",
        contents,
        re.DOTALL,
    )
    if not match:
        raise SystemExit(f"Repository list markers not found in {README_PATH}")
    return match.group(1)


def find_drift(current: str, expected: str) -> list[str]:
    """Explain how the README's ``current`` list differs from the ``expected`` one."""
    if current == expected:
        return []

    listed = {name: (url, text) for name, url, text in ENTRY_PATTERN.findall(current)}
    live = {name: (url, text) for name, url, text in ENTRY_PATTERN.findall(expected)}

    problems = [
        f"{name}: public repository is missing from the README"
        for name in live.keys() - listed.keys()
    ]
    problems += [
        f"{name}: no active public repository has this name (renamed, archived or removed)"
        for name in listed.keys() - live.keys()
    ]
    for name in listed.keys() & live.keys():
        if listed[name][0] != live[name][0]:
            problems.append(f"{name}: link should be {live[name][0]}")
        if listed[name][1] != live[name][1]:
            problems.append(f"{name}: description should be: {live[name][1]}")

    return sorted(problems, key=str.casefold) or [
        "Grouping, order, numbering or badges differ from the generated list"
    ]


def update_readme(section_body: str) -> bool:
    contents = README_PATH.read_text(encoding="utf-8")
    pattern = re.compile(
        rf"{re.escape(SECTION_START)}\n.*?\n{re.escape(SECTION_END)}",
        re.DOTALL,
    )
    replacement = f"{SECTION_START}\n{section_body}\n{SECTION_END}"
    updated = pattern.sub(lambda _: replacement, contents, count=1)

    if updated == contents:
        return False

    README_PATH.write_text(updated, encoding="utf-8")
    return True


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Refresh the README repository list.")
    parser.add_argument(
        "--check",
        action="store_true",
        help="report drift and exit 1 instead of rewriting the README",
    )
    args = parser.parse_args(argv)

    if not README_PATH.exists():
        raise SystemExit(f"README not found at {README_PATH}")

    section = build_repo_lines(fetch_repositories(REPO_OWNER))

    if args.check:
        problems = find_drift(read_section(), section)
        for problem in problems:
            print(f"::error file=README.md::{problem}")
        if problems:
            print("Run `python scripts/update_repo_links.py` to refresh the list.")
            return 1
        print("README repository list matches GitHub.")
        return 0

    changed = update_readme(section)
    print("README updated." if changed else "README already up to date.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
