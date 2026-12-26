---
paths:
  - "scripts/**"
  - "_data/**"
  - "_plugins/youtube_thumbnails.rb"
  - "_plugins/short_thumbs.rb"
  - "_includes/youtube-facade.html"
---

# Script, sync e immagini

- **Rilevare un binario: MAI `system('command', '-v', nome)` in forma ad array** — `command` è un builtin di shell e su Ubuntu non esiste come eseguibile, mentre su macOS `/usr/bin/command` c'è davvero: il controllo passa in locale e fallisce in CI. Ha ucciso `image-optimize.yml` con "Chrome non trovato" pur avendo Chrome installato. Usare la `which()` in Ruby puro che sta in `scripts/generate_og_cards.rb` (cerca nel PATH a mano), e tenere nei candidati anche i percorsi assoluti Linux (`/usr/bin/google-chrome`, …).
- **`magick` è ImageMagick 7, `convert` è la 6** — su Ubuntu `apt install imagemagick` installa la **6**, quindi il binario `magick` non esiste: cercare solo quello significa non trovare ImageMagick proprio dove è appena stato installato. Ha fatto fallire `image-optimize.yml` per tre esecuzioni (#141) con "Serve sips o ImageMagick", e per questo i post progetto nuovi restavano senza card social. `generate_og_cards.rb` e `generate_pwa_icons.rb` provano ora `sips` → `magick` → `convert` → `ffmpeg`: in CI vince **ffmpeg**, che c'è già per gli AVIF. Stessa famiglia della trappola su `command -v` qui sopra: **il binario che credi di aver installato va cercato col nome che ha su quella piattaforma**, e la verifica va fatta sul ramo che gira in CI (`JPEG_TOOL=` forza il convertitore).
- **`sync_github.rb` aggiorna solo i post col marker `github:`** — un post progetto **scritto a mano** resta fermo per sempre: il sync non lo tocca (nessun marker) e non crea nemmeno un doppione, perche' l'URL del repo compare gia' nel corpo (`skip (already linked)`). Erano 8 post, ora convertiti aggiungendo `github: <owner>/<repo>` al front matter — il sync ne rigenera il corpo col template, quindi si converte solo un post il cui corpo e' boilerplate. **Corollario**: i due skip che proteggono dai doppioni confrontano su **confine**, non su sottostringa — con un `include?` nudo un repo il cui nome e' prefisso di un altro non otteneva mai un post (`Allan-Nava/Docker-FFmpeg` saltato per via di `Docker-FFmpeg-Nvenc`, in silenzio e per anni).
- **Progetti in evidenza = `_data/featured.yml`**: l'unico elenco dietro la sezione "Open source" di `/about/` e la tabella "Featured Projects" del README del profilo GitHub (`Allan-Nava/Allan-Nava`). Il sito lo pubblica anche come `/featured.json`; `update-readme.yml` del repo profilo lo legge e riscrive la regione `FEATURED` del README. Ogni voce deve avere il suo post progetto (campo `github:`): `validate_posts.rb` fallisce altrimenti, e `/featured.json` ne porta l'URL nel campo `page`. `scripts/check_featured.rb` (in `checks.yml`) vuole repo pubblici, non archiviati, fuori dalla blocklist di `github_sync.yml`, e linguaggi tra quelli che hanno un badge in `update-readme.yml` del repo profilo (la sua lista `BADGES` e la tabella `BADGE` del workflow si cambiano insieme). Un progetto si aggiunge o si toglie solo qui, mai in una delle due copie. nakama-flutter non ci va mai.
- **Anteprime YouTube**: `hqdefault.jpg` è sempre 480x360 — nei 16:9 il frame sta fra due bande nere da 45px, nei verticali fra due pannelli sfocati messi da YouTube. Nel box **16:9** `object-fit: cover` ritaglia esattamente le bande (nessuno zoom serve: uno `scale(1.3334)` lì è un sovra-ritaglio del 33%); nel box **quadrato** di mobile le bande restano, e lì il 4/3 di zoom è l'unica cosa che le toglie. I video verticali hanno `thumb:` = `oardefault.jpg` (formato originale) e box verticale — `oardefault` esiste **solo** se il video non è 16:9, quindi la sua presenza è il segnale dell'orientamento, meglio del tag `short` (sbaglia 4 volte su 133). `image:` resta l'hqdefault: è anche l'`og:image` (#163).

## Elenco

- `scripts/validate_posts.rb` (gate PR/deploy)
- `scripts/check_inline_js.mjs` (sintassi degli script inline nelle pagine di `_site/`: trova il commento `//` che `compress.html` trasforma in script morto; `node scripts/check_inline_js.mjs _site`, gate in `checks.yml`)
- `scripts/check_contrast.rb` (contrasto WCAG sui due temi, legge `tokens.scss`)
- `scripts/optimize_images.rb` (varianti WebP+AVIF responsive, servono `cwebp` e `ffmpeg`; le varianti si committano)
- `scripts/generate_pwa_icons.rb` (icone PWA da `scripts/pwa_icon.html`, serve Chrome)
- `scripts/generate_og_cards.rb` (card social per-post in `assets/images/og/`, JPEG, serve Chrome)
- `scripts/sync_youtube.rb`, `scripts/sync_strava.rb`, `scripts/sync_github.rb` (repo GitHub → post progetto; crea i nuovi e **aggiorna** i post generati — marker `github:` — sui push del repo via campo `updated:`; config in `_data/github_sync.yml` con blocklist `exclude`)
- `scripts/sync_skills.rb` (gli stessi repo → competenze: linguaggio e topic, tramite la mappa scritta a mano `_data/skills_map.yml`, finiscono in `_data/skills_repos.yml`, **generato**; `/stack/` mostra i repo sotto ogni competenza e home e `/stack/` aggiungono quelle che `_data/skills.yml` non ha; `skills.yml` lo script non lo tocca mai; orario, nel workflow github-sync; `DRY_RUN=1`)
- `scripts/resync_locations.rb` (località YouTube nei post **già pubblicati** → `lat`/`lng`, girato dal workflow youtube-sync; `DRY_RUN=1`, `REFRESH=1`)
- `scripts/sync_robots_sitemaps.rb` (repo Pages di Allan-Nava con `sitemap.xml` 200 → `_data/pages_sitemaps.yml`, che `robots.txt` renderizza; config in `_data/robots_sync.yml`)
- `scripts/backfill_youtube.rb` (one-shot: backfill intero canale YouTube)
- `scripts/migrate_youtube_embeds.rb` (one-shot: iframe→facade `<lite-youtube>`)
- `scripts/sync_youtube_thumbs.rb` (anteprime formato originale dei video verticali → `thumb:`, girato dal workflow youtube-sync; `DRY_RUN=1`, `FULL=1`)
- `scripts/dedupe_title_heading.rb` (one-shot: toglie dal corpo il primo heading che ripete il titolo — 259 post; `validate_posts.rb` ora avvisa se ricompare)
- `scripts/remove_dead_youtube_embeds.rb` (one-shot: toglie le facade `<lite-youtube>` dei video non piu' esistenti — 17 embed su 7 post; `DRY_RUN=1`).
