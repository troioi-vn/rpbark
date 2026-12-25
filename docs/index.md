# Documentation Index

This directory holds lightweight system documentation for `R.P.Bark`.

The goal is not to mirror the code line by line. The goal is to explain the parts of the project that are harder to recover from code alone: gameplay intent, animation rules, art assumptions, and structure that should stay consistent as the prototype grows.

## Principles

- Keep docs short, current, and useful during active development.
- Document systems and behavior, not every single file.
- Prefer explaining `why` and `how this should feel`, not only `what exists`.
- Treat animation and art-pipeline notes as real engineering documentation.
- When a system becomes annoying to re-explain, give it its own page here.

## Docs

- [Opening](./opening.md): the goodbye, the chain, the chase and the cat, with the numbers that matter when tuning.
- [Player System](./player.md): movement, jump, run and stamina, barking, interaction, animation rules.
- [Street Scene](./scene.md): layout, parallax rules, ground and camera ownership.
- [UI, Dialogue And Text](./ui.md): HUD, menus, dialogue, translations, button prompts, sound.
- [Saving](./saving.md): story progress, checkpoints, the save file and settings.
- [Release Protocol](./release.md): manual versioning, export, release notes, tag, and GitHub pre-release checklist.

## Notes

- `tmp/learning_curve.md` is intentionally not part of the shared project documentation set. It is a local working memory file for guided learning, not a repo-facing system doc.
