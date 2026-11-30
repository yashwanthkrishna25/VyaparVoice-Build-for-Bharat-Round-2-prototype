# Build for Bharat Round 2 — Pre-Submission Checklist

Verify every rule before clicking **Submit** (Deadline: **30 Nov, 11:59 PM** — Submit is final!):

1. **Public GitHub Repo (`Code on GitHub`)**
   - [ ] Repository visibility is **Public**.
   - [ ] `.env` is NOT committed; `.env.example` lists all placeholder variables.
   - [ ] No private Gemini API keys or service-account JSON files exist in git history.
   - [ ] `docker compose up` builds and opens the working app on `http://localhost:8080` with **no `.env` file** and **no login wall** (use the **"Instant Voice Demo (No Login Needed)"** button on the first screen!).
   - [ ] Run `git status` and push to GitHub.

2. **YouTube Demo (`<= 3 minutes`)**
   - [ ] Uploaded to **YouTube** as **Public** or **Unlisted** (NOT Vimeo or Google Drive!).
   - [ ] Duration is strictly **<= 3:00** (recommended 2:30–2:50).
   - [ ] Shows **live voice interaction** and end-to-end confirmation + ledger/stock update.

3. **Pitch Deck PDF (`<= 30 pages`, `<= 10 MB`)**
   - [ ] Export [HACKATHON_PITCH_DECK.md](HACKATHON_PITCH_DECK.md) to a **text-selectable PDF** (remember: judges' automated check reads text in the PDF, not text baked into images!).
   - [ ] Covers: Problem & Solution, Addressable Market, Third-Party Dependencies (with cost/availability risks), and Go-to-Market Plan.

4. **Optional Live Link (Bonus Points!)**
   - [ ] Deploy free on Firebase Hosting (Spark plan works!):
     ```powershell
     flutter build web --release --no-wasm-dry-run
     firebase deploy --only hosting
     ```
   - [ ] Public URL `https://vyaparvoice-c8353.web.app` loads directly without login blocking.
