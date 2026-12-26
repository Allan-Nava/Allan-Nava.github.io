---
paths:
  - "Gemfile"
  - "Gemfile.lock"
  - "Rakefile"
  - ".ruby-version"
  - ".github/workflows/**"
  - "lighthouserc.json"
  - "checkfleet.yml"
---

# Build, dipendenze, CI e deploy

- **Verifica link/immagini**: `rake test` (build + html-proofer, segnala 4xx) oppure `rake test_internal` (salta i link esterni). Non esiste linter né unit test — la validazione è l'html-proofer contro `_site/`. La fase sui link esterni riporta ~1010 fallimenti su ~1440 link (link rot di dieci anni di post): è rumore atteso, per questo `checks.yml` controlla solo gli interni e `link-check.yml` apre una issue mensile. Il vecchio **segfault in `ethon`/libcurl** su macOS/arm64 non si riproduce con html-proofer 5, ma `ethon` è ancora nel bundle: se torna, usare `rake test_internal`.
- **Nuove feature = CI verde, senza rompere i gate esistenti**: prima di considerare completa una feature far passare i controlli che gireranno in CI — `ruby scripts/validate_posts.rb`, YAML-parse di config/workflow, JSON dei config, `rake test` se tocchi build/template. I gate sono `checks.yml` (validate + build + html-proofer) e `lighthouse.yml` (budget Lighthouse). Se il build locale non è eseguibile, dirlo esplicitamente e lasciare la build a CI.
- **Build locale richiede locale UTF-8**: senza `LANG=en_US.UTF-8` il Sass fallisce con `Invalid US-ASCII character`. Il toolchain locale è **3.3.12** (`.ruby-version` nel repo, `~/.rbenv/versions/3.3.12`), la stessa minor della CI. **Non basta una 3.0**: `html-proofer ~> 5.0` richiede Ruby ≥ 3.1, quindi con la 3.0.7 `bundle install` non passa e il build muore con `Bundler::GemNotFound`.
- **Ruby version**: i workflow buildano con **Ruby 3.3** / `JEKYLL_ENV=production`, con `ruby/setup-ruby` pinnato per SHA (la versione precedente non conosceva la 3.3) e `BUNDLED WITH 2.4.22` nel lock — `setup-ruby` installa il bundler del lock, e il 2.1.4 di prima su 3.3 non regge.
- **Stack gem (#128)**: `github-pages` **232** (Jekyll 3.10, kramdown 2.4), `html-proofer` **5.x** pinnato `~> 5.0` (nokogiri 1.19). Due vincoli scoperti misurando: html-proofer **3.x va in segfault** col nokogiri di gh-pages 232, e html-proofer **5.x richiede Ruby ≥ 3.1** — quindi 5.x e il bump di Ruby sono un passo unico, non due. I flag CLI (uguali fra 4 e 5) sono rinominati rispetto alla 3.x: `--ignore-urls`, `--ignore-empty-alt`, `--assume-extension ".html"`, `--ignore-status-codes`. Tenere allineati `Rakefile`, `checks.yml` e `link-check.yml`. **Nel Rakefile passare sempre una copia delle opzioni** (`.dup`/`.merge`): html-proofer 5 modifica l'hash ricevuto, e `PROOFER_OPTIONS` è `freeze`d — passarlo diretto dà `FrozenError`.

## Deployment

Push su `master` → GitHub Pages via `.github/workflows/jekyll.yml` (push + cron giornaliero 10:00 UTC + dispatch manuale): build Ruby 3.3 / production, deploy dell'artifact `_site/`, poi job `smoke`: **checkfleet** sonda il sito **live** (target in `checkfleet.yml`, 3 tentativi a 20s — subito dopo il deploy la CDN può rispondere 5xx, e un 503 è un finding BAD che `retries:` non ritenta) e allega il report Markdown al job summary — `checks.yml` valida `_site` *prima* del deploy, quindi è l'unico controllo su ciò che Pages serve davvero. `uptime.yml` fa girare lo stesso check ogni 10 minuti. `checks.yml` gira `validate_posts.rb` su ogni PR.

## Workflow

- `jekyll.yml` (deploy)
- `checks.yml` (validazione PR; dopo il build anche `scripts/check_inline_js.mjs`)
- `lighthouse.yml` (budget Lighthouse su PR/push, config in `lighthouserc.json`)
- `youtube-sync.yml` (post automatici ogni 30 minuti, dalla playlist dei caricamenti: 1 unità di quota invece delle 100 di `search.list`, e il video c'è subito)
- `strava-sync.yml` (post da attività, richiede secret)
- `github-sync.yml` (repo → progetti, orario `29 * * * *`)
- `robots-sync.yml` (sitemap dei Pages live → `robots.txt`, giornaliero `0 4 * * *`)
- `uptime.yml` (probe checkfleet sul sito live ogni 10 min, target in `checkfleet.yml`)
- `bootstrap-milestone.yml` (one-shot issue/milestone)
- `image-optimize.yml` (varianti WebP/AVIF e card social, lunedì)
- `link-check.yml` (link esterni, issue mensile)
- `nava-ui-update.yml` (PR per una release nuova del kit, lunedì)
- `release.yml` (su un tag `v*`: GitHub Release con le note dalla sezione di `CHANGELOG.md`)
- `failure-issue.yml` (riusabile: apre o aggiorna una issue `ci-failure` quando un workflow schedulato fallisce; un cron nuovo lo richiama con un job `report-failure`).
