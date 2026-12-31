# Arena Chat Export (2026-12-15)

Organized contents of `arena-chat-export-json+txt-2026-12-15T15-21-06-863Z.zip` (original archive removed after verified unpacking and merge in PR #1; still retrievable from git commit `4e29f6f`).

## Summary

- **Total chats:** 100 (200 exported files: `.json` + `.txt` pairs)
- **Date range (createdAt, UTC):** `2026-12-05` → `2026-12-15`
- **Record types:** 72 `evaluation` · 28 `agentic`
- **Status:** 83 active · 17 archived in Arena (placed in `archived/` subfolders within their topic)
- **Duplicate groups:** 1 (`46dcb7d5ec638039`: 2 archived 2-message chats in `roleplay/slice-of-life/archived/`)
- **Exporter:** Arena.ai / LMSYS Arena Chat Exporter v2.6.0-beta.6 (`exportedAt`: `2026-12-15T15:21:06.471Z`)

## Navigation

- [INDEX.md](INDEX.md) — full directory by category, archived list, duplicate group, and chronological timeline
- [index.json](index.json) — machine-readable metadata and original→new path map for all 100 chats
- [manifest.json](manifest.json) — original export manifest (unchanged)
- [diagnostics.json](diagnostics.json) — original export diagnostics (unchanged)

## Categories

| Folder | Chats | Active | Archived | Eval | Agent | Description |
|---|---:|---:|---:|---:|---:|---|
| [`roleplay/`](roleplay/) | 58 | 47 | 11 | 58 | 0 | Roleplay transcripts, folklore/literary adaptations, fandom scenarios, and slice-of-life stories |
| [`gaming/`](gaming/) | 12 | 10 | 2 | 3 | 9 | Game guides, research, modding (`my_mod` / CK2 bloodlines), and game lookups |
| [`art-and-images/`](art-and-images/) | 11 | 8 | 3 | 7 | 4 | Image generation/editing prompts, ASCII video analysis, and artist/picrew references |
| [`education-and-study/`](education-and-study/) | 5 | 5 | 0 | 0 | 5 | University English exam prep, curriculum lookup, school presentations, and lesson topics |
| [`ai-and-policy/`](ai-and-policy/) | 5 | 5 | 0 | 3 | 2 | AI policy questions, roleplay rule framing, and critiques/analyses of AI responses |
| [`archive-and-repo-ops/`](archive-and-repo-ops/) | 4 | 4 | 0 | 0 | 4 | Agent sessions managing previous GitHub chat archive exports |
| [`web-and-misc/`](web-and-misc/) | 5 | 4 | 1 | 1 | 4 | Link lookups, service reviews, memes/lore questions, and personal message variations |

## Organization Rules

- **Paired files kept together:** each chat's `.json` and `.txt` stay side by side in the same folder.
- **Original filenames and file contents preserved byte-for-byte:** matches `manifest.json` without modifying any exported data.
- **Archived chats separated within topic:** the 17 chats with an `archivedAt` timestamp are placed in `<topic>/archived/` so active chats are easier to browse without losing topical grouping.
- **Cross-note:** `gaming/crusader-kings-2/` contains one agent chat (`01a26e8a`) that also searches the GitHub chat archive for CK2 bloodline chats.

## Export Warnings (from `manifest.json`)

- Attachments and workspace files are not downloaded; links may expire.
- Tool outputs are preserved as recorded; omitted `fetch_page` chunks, `read_file` ranges, or unavailable image bytes are not re-fetched.
- 83 exported chats have no `archivedAt` timestamp in Arena; this export may be the only copy for those.
