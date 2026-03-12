# Release Guide

Use this checklist before publishing a new Hex release.

## Verify Quality Gates

Run the project checks:

```bash
mix format --check-formatted
mix test
mix compile --warnings-as-errors
mix credo --strict
mix dialyzer
```

## Refresh Docs

Generate docs locally and inspect the sidebar:

```bash
mix docs
```

The HexDocs site is configured to include:

- the README as the landing page
- grouped guides from `guides/`
- grouped API modules
- the changelog

## Build A Release Package

Before publishing, run a dry-run package build:

```bash
mix hex.build
```

If the Hex archive is installed and you want the full publish validation:

```bash
mix hex.publish --dry-run
```

## Publish

After tagging the release and authenticating with Hex:

```bash
mix hex.publish
mix hex.publish docs
```
