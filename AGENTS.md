# AGENTS.md — allan-nava.github.io

Portfolio/blog personale di Allan Nava (`https://allan-nava.github.io`): **Jekyll** sul tema Indigo, pubblicato su **GitHub Pages**.

**Le regole operative stanno in [CLAUDE.md](CLAUDE.md) e valgono per qualsiasi agent** (Copilot, Claude, altri tool AI): leggerlo per intero prima di modificare qualcosa. I dettagli di ogni area (post, SEO, stili, script, plugin, CI) stanno in `.claude/rules/`: la tabella in `CLAUDE.md` dice quale file leggere, e solo Claude Code li carica da solo. Questo file non li ripete: una seconda copia era rimasta indietro di mesi e dava indicazioni sbagliate. Una regola nuova si scrive solo in `CLAUDE.md` o in `.claude/rules/`.

Le tre che non ammettono eccezioni, per chi legge solo questo file:

- **MAI `git push`** — lo fa sempre Allan. **Commit solo se richiesto esplicitamente.** MAI `Co-Authored-By` nei commit.
- **Dopo ogni modifica a `_posts/`**: `ruby scripts/validate_posts.rb`.
- **Documentare SEMPRE** le modifiche a build, content model o workflow: allineare i `.md` in `docs/` senza chiederlo.

Il perché del progetto è in [intent.md](intent.md), la documentazione per le persone in `docs/`.
