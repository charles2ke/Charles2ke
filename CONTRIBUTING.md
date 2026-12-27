# Contributing

This repository contains a profile README, a static dashboard and automation
scripts. See [scripts/README.md](scripts/README.md) for architecture, commands,
configuration and deployment details.

Use Python 3.12 or newer and install the pinned development tools in an
isolated environment:

```sh
python -m venv .venv
. .venv/bin/activate
python -m pip install -r requirements-dev.txt
ruff check scripts/ tests/
python -m pytest tests/ -v
```

Some link checks require network access or an up-to-date Pages deployment and
may be skipped when those are unavailable. Review the skip reasons. Add focused
tests for changes, never commit credentials, and use dry-run options before
running automation that can modify repositories. See [SECURITY.md](SECURITY.md)
for private vulnerability reporting.
