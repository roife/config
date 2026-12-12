---
name: manage-twitter-bookmarks
description: Archive, resume, or verify Twitter/X bookmark archives using the bundled scripts, or clear online bookmarks after verifying their archive.
---

# Manage Twitter Bookmarks

Resolve `SKILL_DIR` to the directory containing this file. Use the bundled scripts; do not reimplement pagination or destructive safety checks.

## Choose the operation

- **Archive or refresh** through download, video upgrade where applicable and local validation. **Resume** at the first incomplete stage using the existing files, manifest and quality report. Reuse the snapshot for quality-only repairs.
- **Verify** locally with `--validate-only`. Only fetch or repair when requested.
- **Export metadata** with `--metadata-only`. Require `bookmarkFetchComplete: true` even if media were skipped. In that case exit 2 and `complete: false` can still mean a successful export. A metadata-only snapshot cannot serve as a full archive for clearing.

## Setup when needed

Download/clear need `twitter-cli`; video upgrade needs `yt-dlp` and FFmpeg/FFprobe; local validation needs Python only. Check dependencies once per unchanged environment. Install missing tools only for the selected operation: `uv tool install twitter-cli`, `uv tool install yt-dlp`, or FFmpeg through the platform package manager.

Use the authenticated browser for `X_BROWSER` and `TWITTER_BROWSER`. Download/clear also accept securely supplied `TWITTER_AUTH_TOKEN` and `TWITTER_CT0`; video upgrade currently requires browser cookies. For blocked macOS cookie access, Full Disk Access and restarting Codex are optional user-controlled remedies. Keep secrets out of commands, logs, and reports.

Choose sibling directories, defaulting `METADATA` to `${TARGET}-metadata`:

- `TARGET`: flat media only (`.mp4`, `.jpg`, `.png`, `.webp`).
- `METADATA`: bookmark JSON/Markdown, manifests, and reports.

## Archive and download

```bash
"$SKILL_DIR/scripts/download_twitter_bookmarks.py" \
  --output "$TARGET" \
  --metadata-output "$METADATA" \
  --browser "$X_BROWSER"

"$SKILL_DIR/scripts/upgrade_twitter_media_quality.py" \
  --output "$TARGET" \
  --metadata-output "$METADATA" \
  --browser "$X_BROWSER"
```

Download preserves original images; upgrade selects videos by resolution then bitrate and replaces them atomically. Highest resolution means what X exposes; never upscale. Upgrade probes candidates and installed files with FFprobe; repeat probing only if files changed or those results no longer apply.

## Validate a full archive

```bash
"$SKILL_DIR/scripts/clear_twitter_bookmarks.py" \
  --metadata "$METADATA" --validate-only
```

This locally checks completeness, media paths/counts, nonempty files, flat layout, and matching video-quality results. It neither authenticates nor contacts X. Run before reporting a full archive complete; clear performs these checks itself.

## Clear all bookmarks

Require an explicit request to clear online bookmarks; it also authorizes recovery within that scope without repeated confirmation. Explain that online bookmark state is removed and not automatically recoverable. Preserve the local archive.

```bash
"$SKILL_DIR/scripts/clear_twitter_bookmarks.py" --metadata "$METADATA"
```

The script checks local completeness and live ID coverage before removals, then checks the live remainder. Use the current run’s diagnostics. A failed preflight can leave an older report in place.

- Exit 3 means no removal started. For missing IDs refresh and validate the archive. For a capped live snapshot raise `--max-bookmarks` on the clear command. Only explicit permission to remove unarchived content allows `--allow-unarchived`.
- After partial removal, retry through the same preflight while making progress. Stop on a repeated unchanged failure and report the blocker. Preserve the archive for recovery.
- Claim success only from this run’s `$METADATA/clear-bookmarks-report.json` with `complete: true`, empty `failed` and `remaining: 0`. Without a successful live check, the remainder is unknown.

## Report

Give the operation, relevant media and metadata paths, and applicable downloaded, reused, upgraded, failed or removed counts from current records. For incomplete work, identify what is usable and where to resume.
