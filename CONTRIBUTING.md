**Navigation:** [English README](README.md) | [المصرية (Arabic README)](README.ar.md)

# Contributing & Design System Guide

This repository follows a strict **documentation-first bilingual design system** so every new module added in future phases looks, reads, and tests consistently.

## Adding a New Module

1. Create a folder under `docs/<NN>-<topic-slug>/` with both:
   - `README.md` (using [`docs/_templates/CHAPTER_TEMPLATE.md`](docs/_templates/CHAPTER_TEMPLATE.md))
   - `README.ar.md` (using [`docs/_templates/CHAPTER_TEMPLATE.ar.md`](docs/_templates/CHAPTER_TEMPLATE.ar.md))
2. Ensure **both** language files cover all 22 sections with equivalent technical depth and include language navigation at the top.
3. Add minimal, pure Dart runnable examples in `examples/<NN>_<topic_slug>/` following Dart's `lower_case_with_underscores` (`file_names`) lint (e.g., `ex01_...dart`).
4. Add a starter practice task in `exercises/<NN>_<topic_slug>/` and a verified solution in `solutions/<NN>_<topic_slug>/`.
5. Add deterministic unit tests in `test/module_<NN>_<topic_slug>_test.dart`.
6. Update `README.md`, `README.ar.md`, `ROADMAP.md`, and `PROGRESS.md`.

## Quality Gates Before Committing

Every change must pass:

```bash
dart format --output=none --set-exit-if-changed .
dart analyze --fatal-infos
dart test
```

And every runnable example must execute cleanly to completion without hanging open `ReceivePort`s or timers.

