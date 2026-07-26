# Contributing to pulse_mqtt

Thank you for your interest in contributing. This project is a Flutter/Dart port of
[Zomato pulse-droid](https://github.com/Zomato/pulse-droid). We welcome bug fixes,
documentation improvements, tests, and features that stay aligned with that design.

If you follow the **issue-first workflow** below and your pull request (PR) meets
the merge checklist, maintainers can review and merge it without back-and-forth.

---

## Table of contents

1. [Issue-first workflow (required)](#issue-first-workflow-required)
2. [Ways to contribute](#ways-to-contribute)
3. [Before you start](#before-you-start)
4. [Development setup](#development-setup)
5. [Branch and commit conventions](#branch-and-commit-conventions)
6. [Pull request workflow](#pull-request-workflow)
7. [Merge checklist](#merge-checklist)
8. [What we merge vs. what we usually decline](#what-we-merge-vs-what-we-usually-decline)
9. [Code style and testing](#code-style-and-testing)
10. [Changelog and releases](#changelog-and-releases)
11. [Getting help](#getting-help)

---

## Issue-first workflow (required)

**Do not open a pull request until a maintainer has assigned you to an issue.**

This avoids duplicate work and lets us agree on scope before you code.

```mermaid
flowchart TD
  A[Search existing issues] --> B{Issue exists?}
  B -->|No| C[Open a new issue]
  B -->|Yes| D[Comment on the issue]
  C --> E[Comment: I would like to work on this]
  D --> E
  E --> F[Wait for maintainer to assign you]
  F --> G{Assigned?}
  G -->|No| H[Do not start coding yet]
  G -->|Yes| I[Fork, branch, implement]
  I --> J[Open PR linked to the issue]
  J --> K[Review and merge]
```

### Step by step

1. **Search** [open issues](https://github.com/Arnoldaditya17/pulse-mqtt-livetracking/issues) for an existing report or request.
2. **Open an issue** if none exists (use a [bug report](https://github.com/Arnoldaditya17/pulse-mqtt-livetracking/issues/new?template=bug_report.yml) or [feature request](https://github.com/Arnoldaditya17/pulse-mqtt-livetracking/issues/new?template=feature_request.yml) template).
3. **Ask to work on it** — comment on the issue, for example:
   > I would like to work on this. Please assign it to me.
4. **Wait for assignment** — a maintainer will review the issue and **assign the ticket to you** on GitHub when you may start.
5. **Start coding only after you are assigned** — then follow the [pull request workflow](#pull-request-workflow) below.

If someone else is already assigned, do not work on the same issue unless a maintainer asks you to help.

PRs opened without an assigned issue may be closed with a request to follow this workflow first.

---

## Ways to contribute

You do not need to write library code to help:

| Type | Examples |
| ---- | -------- |
| **Bug reports** | Crashes, wrong retry behavior, messages not delivered |
| **Feature requests** | New API aligned with pulse-droid, better health monitoring |
| **Code** | Fixes, tests, refactors with clear scope |
| **Documentation** | README, `example/`, inline doc comments |
| **Examples** | Improvements to `example/` or `example/LIVE_TRACKING.md` |

All code contributions start with an [issue](https://github.com/Arnoldaditya17/pulse-mqtt-livetracking/issues)
and maintainer assignment — see [Issue-first workflow](#issue-first-workflow-required).

---

## Before you start

1. **Search existing issues and PRs** — someone may already be working on it or assigned.
2. **Open an issue** for every change you plan to submit (bugs, features, docs, tests, refactors).
3. **Comment that you want to work on it** and **wait until a maintainer assigns you**.
4. **Do not open a PR** until the issue shows your GitHub username under **Assignees**.

---

## Development setup

### Prerequisites

- Flutter **3.10+** and Dart **3.0+** (see `pubspec.yaml`)
- Git

### Clone and run checks

```bash
git clone https://github.com/Arnoldaditya17/pulse-mqtt-livetracking.git
cd pulse-mqtt-livetracking

flutter pub get
flutter analyze
flutter test
```

Optional — run the example app:

```bash
cd example && flutter pub get && flutter run
```

All three commands (`pub get`, `analyze`, `test`) must pass before you open a PR.

---

## Branch and commit conventions

### Branch names

Use a short prefix and descriptive slug:

```
fix/message-listener-on-reconnect
feat/auto-subscription-store-api
docs/live-tracking-setup
test/retry-policy-edge-cases
```

### Commit messages

Write clear, imperative subject lines (similar to existing history):

```
Fix incoming messages not delivered after auto-reconnect.
Add validation tests for PublishCommand empty payload.
Document HiveMQ Cloud TLS setup in README.
```

- One logical change per commit when possible.
- Reference the issue in the body when applicable: `Fixes #42`.

---

## Pull request workflow

This is the path from fork to merge:

```mermaid
flowchart LR
  A[Assigned to issue] --> B[Fork repo]
  B --> C[Create branch]
  C --> D[Make changes]
  D --> E[Run analyze + test]
  E --> F[Push and open PR]
  F --> G{Merge checklist met?}
  G -->|Yes| H[Maintainer review]
  G -->|No| D
  H --> I[Merged]
```

### Step by step

1. **Confirm you are assigned** to the linked issue before writing code.
2. **Fork** the repository on GitHub (if you do not have write access).
3. **Create a branch** from `main` — do not commit directly to `main`.
4. **Make focused changes** — one concern per PR when possible.
5. **Run locally:**
   ```bash
   flutter pub get
   flutter analyze
   flutter test
   ```
6. **Update docs** if you change public API or behavior (README, `example/`, doc comments).
7. **Add a CHANGELOG entry** under an `## Unreleased` section for user-visible changes (see below).
8. **Push** to your fork and **open a PR** against `main` — link the assigned issue (`Fixes #123`).
9. **Fill out the PR template** completely — incomplete PRs may wait longer for review.
10. **Respond to review feedback** — we aim to merge PRs that meet the checklist once review comments are addressed.

### PR title

Use the same style as commit messages:

- `Fix: …` for bug fixes
- `Feat: …` for new features
- `Docs: …` for documentation only
- `Test: …` for tests only

---

## Merge checklist

Maintainers use this checklist before merging. **Meet every item that applies to your PR.**

- [ ] **Assigned issue** — PR is linked to an issue (`Fixes #…`) and you were assigned to that issue before coding.
- [ ] **Scope** — Change is focused; unrelated edits are split into separate PRs.
- [ ] **Issue alignment** — The PR matches the agreed scope in the linked issue.
- [ ] **Design fit** — Behavior stays consistent with [pulse-droid](https://github.com/Zomato/pulse-droid) where applicable, or the PR explains intentional divergence.
- [ ] **Tests** — `flutter test` passes; new behavior has tests when practical.
- [ ] **Analysis** — `flutter analyze` passes with no new errors or warnings introduced by your change.
- [ ] **Documentation** — Public API / usage changes are reflected in README, `example/`, or dartdoc.
- [ ] **CHANGELOG** — User-visible changes have an entry under `## Unreleased` in [CHANGELOG.md](CHANGELOG.md).
- [ ] **No secrets** — No credentials, tokens, broker passwords, or private URLs in code or commits.
- [ ] **License** — You agree your contribution is licensed under the project [Apache License 2.0](LICENSE).
- [ ] **PR template** — Description, motivation, and test plan are filled in.

PRs that satisfy this list and pass review are **eligible to merge**. Final merge timing depends on maintainer availability and release planning.

---

## What we merge vs. what we usually decline

### Usually merged

- Bug fixes with a clear root cause and test or reproduction steps
- Documentation and example improvements
- Tests that cover real behavior (not trivial getters/setters)
- Features that mirror pulse-droid or clearly improve Flutter/Dart ergonomics without breaking existing API
- Dependency updates that stay within supported ranges and pass CI

### Usually needs discussion first

- Breaking API changes (require a major version bump and migration notes)
- New dependencies (especially native plugins)
- Large architectural rewrites
- Features that diverge significantly from pulse-droid semantics

### Usually declined

- **PRs without an assigned issue** — open an issue first and wait for assignment
- Drive-by refactors mixed with unrelated feature work
- Changes that fail `flutter analyze` or `flutter test`
- PRs without description or test plan
- Code that includes secrets or hard-coded production credentials
- Copy-pasted code without compatible license attribution

If you are unsure, open an issue and wait for assignment — we would rather align early than close a large PR.

---

## Code style and testing

- Follow [analysis_options.yaml](analysis_options.yaml) and `flutter_lints`.
- Match existing patterns: command-based API, `PulseMqttKitBridge`, listener mixins, retry policies.
- Prefer small, readable diffs over clever abstractions.
- Add tests in [`test/`](test/) for logic you add or fix. The current suite is a smoke test; meaningful coverage for your change is valued.
- Run `dart format .` on files you edit if formatting is inconsistent.

### Public API changes

If you add or change exported symbols in `lib/pulse_mqtt.dart` or `lib/src/pulse_mqtt_kit.dart`:

1. Document with `///` dartdoc comments.
2. Update README sections that reference the API.
3. Consider updating `example/lib/main.dart` if it helps demonstrate the change.

---

## Changelog and releases

For any user-visible change, add a bullet under a new section at the top of [CHANGELOG.md](CHANGELOG.md):

```markdown
## Unreleased

- Fix incoming messages not delivered after auto-reconnect.
- Add `TopicTypeConfig` validation for empty type labels.
```

Maintainers move `Unreleased` entries into a versioned section when publishing to pub.dev.

You do **not** need to bump `pubspec.yaml` version — maintainers handle releases.

---

## Getting help

- **Questions / ideas:** [GitHub Issues](https://github.com/Arnoldaditya17/pulse-mqtt-livetracking/issues)
- **Security issues:** Do not open a public issue. Contact the maintainer privately via GitHub.
- **Code of conduct:** See [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md)

---

Thank you for helping make `pulse_mqtt` better for the Flutter and MQTT community.
