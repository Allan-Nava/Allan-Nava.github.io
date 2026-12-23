# CLAUDE.md — allan-nava.github.io

Portfolio/blog personale di Allan Nava (`https://allan-nava.github.io`): **Jekyll** sul tema Indigo, pubblicato su **GitHub Pages** da GitHub Actions. Contenuti in `_posts/` (blog e progetti, ita/eng), documentazione per le persone in `docs/`.

## Regole di lavoro

- **MAI `git push`** — lo fa sempre Allan. **Commit solo se richiesto esplicitamente.** MAI `Co-Authored-By` nei commit.
- **Si lavora su `master`** (non esiste `main`): ogni push su `master` pubblica il sito.
- **Documentare sempre, senza chiederlo**, le modifiche a build, content model o workflow: i `.md` in `docs/`, `_config.yml`, template e script devono dire la stessa cosa.
- **Dopo una modifica a `_posts/`**: `ruby scripts/validate_posts.rb`.
- **Dopo una modifica a build, template o stili**: `rake test_internal`, più `ruby scripts/check_contrast.rb` se tocchi i colori. Se il build locale non gira, dirlo e lasciarlo alla CI (`checks.yml`, `lighthouse.yml`).

## Regole per area

I dettagli stanno in `.claude/rules/`. Claude Code li carica da solo quando legge o modifica un file di quell'area; **se modifichi con uno script o con `sed`, o se sei un altro agent, leggi prima il file**.

| Se tocchi | Leggi |
|---|---|
| `_posts/`, tag, content model | [post.md](.claude/rules/post.md) |
| `<head>`, titoli, description, lingua, feed, sitemap, `robots.txt`, `llms.txt` | [seo.md](.claude/rules/seo.md) |
| `_sass/`, colori, temi, copia di nava-ui | [stili.md](.claude/rules/stili.md) |
| `_includes/`, `_layouts/`, pagine, script inline, `sw.js` | [html-js.md](.claude/rules/html-js.md) |
| `_plugins/` | [plugin.md](.claude/rules/plugin.md) |
| `scripts/`, `_data/`, sync, immagini e anteprime video | [script.md](.claude/rules/script.md) |
| Gemfile, Ruby, workflow, deploy | [build-ci.md](.claude/rules/build-ci.md) |

Una regola nuova va nel file della sua area; qui solo se serve in quasi ogni sessione.

## Errori che costano di più

- **Data di un post mai nel futuro in UTC**: Jekyll lo scarta in silenzio, e un `post_url` che lo cita rompe l'intera build. Usare un'ora già passata in UTC.
- **`{{ … }}` da mostrare in un post** va dentro `{% raw %}…{% endraw %}`, anche inline.
- **Mai file `.MOV` nel repo**: i video sono embed YouTube con `<lite-youtube videoid="…">`.
- **Script inline: mai commenti `//`**, solo `/* … */`: il layout toglie gli a capo e lo script muore in silenzio.
- **Colori solo nei token**, in tutti e due i temi: mai hex nei componenti. `_sass/vendor/` non si modifica a mano.
- **Cambi il titolo di una pagina?** Aggiorna `checkfleet.yml`, o il sito risulta giù.
- **I post col marker `github:` sono generati**: il corpo lo riscrive `scripts/sync_github.rb`, le modifiche a mano si perdono.

## Comandi

```bash
bundle install                 # Ruby 3.3 (.ruby-version); serve LANG=en_US.UTF-8
bundle exec jekyll serve       # http://localhost:4000
bundle exec jekyll build       # in _site/; TZ=UTC davanti per vedere le date come la CI
rake test_internal             # build + html-proofer sui link interni
rake test                      # anche i link esterni: ~1010 fallimenti attesi
ruby scripts/validate_posts.rb # post, veloce, senza bundle
```

## Nuovo post

`_posts/YYYY-MM-DD-slug.markdown`; front matter completo in [post.md](.claude/rules/post.md).

- **Blog**: `category: blog` → `/blog`.
- **Progetto**: `category: project` + `projects: true` + `hidden: true` → `/projects`.
- In italiano: aggiungere `lang: it` e `locale: it_IT`.

## Struttura

- `_config.yml` — identità, social, interruttori delle feature (`projects`, `about`, `blog`, `read-time`, `show-tags`, `related`, `show-author`, `animation`, `width`).
- `_layouts/` — `default.html` (estende `compress.html`, che minifica), `page.html`, `post.html`. `_includes/` — partial condivisi.
- Pagine alla radice = template Liquid sottili. `assets/images/`, `assets/video/` — media dei post.
- `docs/` — `getting-started.md`, `writing-content.md`, `architecture.md`, `deployment.md`, `ROADMAP.md`. [intent.md](intent.md) — perché il sito esiste e cosa ci entra.
