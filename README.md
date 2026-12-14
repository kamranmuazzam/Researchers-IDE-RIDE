<p align="center">
  <img src="assets/logo.png" alt="Researchers IDE (RIDE) Logo" width="88" />
</p>

<h1 align="center">Researchers IDE | RIDE</h1>

<p align="center">
  An integrated desktop research environment for <strong>Literature Review</strong>, <strong>Research Gap Discovery</strong>, <strong>Study Design</strong>, <strong>Data Analysis</strong>, <strong>Manuscript Drafting</strong>, and <strong>Publishing</strong>.
</p>

<p align="center">
  <a href="https://kamranmuazzam.github.io/Researchers-IDE-RIDE/"><strong>Website</strong></a> ·
  <a href="https://apps.microsoft.com/detail/9P2CBGGKGPB9"><strong>Microsoft Store (Windows 10/11)</strong></a> ·
  <a href="PRIVACY.md">Privacy Policy</a> ·
  <a href="LICENSE">License Notice</a>
</p>

---

## Official App & Ownership Verification

| Field | Value |
| --- | --- |
| **Application Name** | Researchers IDE \| RIDE |
| **Website (GitHub Pages)** | https://kamranmuazzam.github.io/Researchers-IDE-RIDE/ |
| **Publisher / Developer** | NATDS (Kamran Muazzam) |
| **GitHub Owner** | `@kamranmuazzam` |
| **Microsoft Store Product ID** | `9P2CBGGKGPB9` |
| **Microsoft Store Listing** | https://apps.microsoft.com/detail/9P2CBGGKGPB9 |
| **MSIX Package Identity** | `NATDS.ResearchersIDERIDE` |
| **Current Release** | `v0.2.1` |
| **Kado App ID** | `app_fyRwE-btJKq1TmhgLLyq9g` |
| **Kado Gateway Endpoint** | `https://api.kado.so/v1/chat/completions` |

> **Repository Scope Notice:** Full application source code, internal agent pipelines, and research workflows are maintained in a private repository (`kamranmuazzam/RIDE`) by NATDS. This public repository serves as the official public product page, Kado App ID verification record, and client-integration reference for **Researchers IDE \| RIDE**.

---

## Preview

<p align="center">
  <img src="assets/ride-screenshot.png" alt="Researchers IDE (RIDE) Interface" width="900" />
</p>

---

## Core Research Capabilities

- **Literature Review & Gap Discovery**: Systematically examine collections of research papers with citation-grounded synthesis matrices, methodology comparisons, and publication-ready reports.
- **Methodology & Study Design**: Structure research protocols, sampling plans, reporting checklists, and ethics review checkpoints.
- **Data Analysis**: Inspect tabular research datasets, run statistical checks, and summarize verified figures and outputs.
- **Manuscript Drafting & Publishing**: Write, review, polish, and prepare academic manuscripts directly alongside project files and bibliographies.
- **Built-in Knowledge Graph**: Connect papers, scripts, datasets, figures, and manuscript sections within a local workspace.

---

## Kado Integration Overview

RIDE connects authenticated users to Kado (`api.kado.so/v1`) through [the Kado provider module](src-tauri/src/llm/kado.rs):

- Sends the registered **`X-Kado-App-Id`** header (`app_fyRwE-btJKq1TmhgLLyq9g`) and verified Firebase Auth ID token (`Authorization: Bearer <id_token>`) on authenticated requests.
- Enforces non-bypassable client-side and server-side plan allowances (`Free`, `Plus`, `Pro`, `Ultra`) with UTC daily and Monday-start weekly usage caps (`src/lib/plans.ts`).
- Respects Kado policy without client-side quota-reset workarounds or web-search bypass (`x-kado-web-search: off`).

---

## Repository Contents

- [`package.json`](package.json) & [`src-tauri/tauri.conf.json`](src-tauri/tauri.conf.json) — Public application version and bundle metadata (`0.2.1`).
- [`src-tauri/src/llm/kado.rs`](src-tauri/src/llm/kado.rs) — Kado gateway client integration (`X-Kado-App-Id` + response handling).
- [`src/lib/plans.ts`](src/lib/plans.ts) & [`src/types/ide.ts`](src/types/ide.ts) — Plan tier definitions and public workspace/assistant TypeScript interfaces.
- [`.env.example`](.env.example) — Configuration variable template (zero secrets included).
- [`PRIVACY.md`](PRIVACY.md) — Privacy policy for RIDE desktop users.

---

## Support

For account, licensing, or developer verification inquiries regarding **Researchers IDE | RIDE**, contact **NATDS** (`kamranmuazzam@gmail.com`).
