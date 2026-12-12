---
name: music-track-lyrics
description: "Inspect, find, clean, synchronize, or embed lyrics for one local M4A or MP3 file. Use for a specific audio file, not a folder or music-library batch."
---

# Music Track Lyrics

Work only on the identified M4A or MP3. Resolve `SKILL_DIR` to this directory and run only the needed subcommands:

```bash
uv run "$SKILL_DIR/scripts/music_track_lyrics.py" SUBCOMMAND --audio "$AUDIO_FILE" ...
```

Pass paths, endpoints, candidate choices, thresholds and backup destinations explicitly. Use `SUBCOMMAND --help` for flags and [interfaces](references/interfaces.md) for record contracts. Keep records tied to this file.

## Read or prepare a proposal

- **Inspect or look up.** Use `inspect` for tags or a requested baseline. For remote lyrics use `search`, `fetch` and `match` with an explicit duration tolerance. Check title, artist, version and duration against the recording. Distinguish live, remix, cover, TV-size, instrumental and accompaniment versions. Return the match or unresolved candidates for a lookup.
- **Clean or classify.** Follow [cleaning rules](references/cleaning.md). Preserve lyric wording. Use `clean` for logged removals, `segment` for reviewed breaks or timestamp gaps, and `classify` when track type matters. Leave empty unresolved or instrumental tracks empty. Only replace or remove existing lyrics within scope, including verified placeholders during authorized cleanup.
- **Synchronize.** Default to plain lyrics. For requested LRC, `align` needs a synchronized source. Per-line overrides supplement it. Never transcribe audio. Flag interpolated times for review. If the source is missing, report the gap and ask before substituting plain lyrics.

For proposal requests, return the reviewed proposal and any estimated timing without writing. Resolve routine choices from evidence. If multiple recordings remain plausible, show what distinguishes them and ask which to use before writing.

## Authorized embedding

1. Use `approve` to bind the exact proposal and current file hashes to an accepted decision. Record existing user authorization without asking again. Include the match record for remote lyrics. A known recording mismatch disqualifies the source.
2. Use `backup` at a new destination. Require an independent, byte-identical copy. Retain it after success.
3. Run `write` with that approval, proposal and backup. If the file or proposal changed, reassess before proceeding. Write UTF-8 to `©lyr` (M4A) or `USLT` (MP3), preserving audio, artwork and unrelated tags.

`write` captures its own baseline and verifies the result. Require `passed: true`. On failure check the actual file and rollback status. Reserve `verify` for later or independent checks and `report` for requested JSON and Markdown audits.

Identify the track and whether its lyrics changed. After a write attempt include the verification outcome and backup path.
