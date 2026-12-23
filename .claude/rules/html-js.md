---
paths:
  - "_includes/**/*.html"
  - "_layouts/**"
  - "*.html"
  - "sw.js"
  - "assets/js/**"
---

# HTML, script inline e servizi esterni

- **Script inline: MAI commenti `//`** — `_layouts/compress.html` collassa le newline, quindi tutto ciò che segue `//` sulla riga collassata finisce commentato e lo script muore in silenzio. Usare `/* … */` (vale per `_includes/interactions.html` e `_includes/projects-filter.html`).
- **`jemoji` entra anche negli `<script>`**: gira dopo Liquid sull'HTML finito e ignora solo `pre`/`code`/`tt` (la pipeline è cablata nel gem 0.12.0, non c'è opzione per aggiungere `script`). Basta **un** shortcode tipo `:video_camera:` nella pagina — e 10 post ce l'hanno nel titolo — e succedono due cose: lo shortcode dentro una stringa JS diventa `<img class="emoji" …>` e le virgolette rompono la stringa (*Unexpected identifier*, pagina morta); inoltre jemoji ri-parsa e ri-serializza **tutto** il documento con Nokogiri, che scambia per markup le stringhe HTML dentro il JS e ne riscrive gli attributi (`'<a href="' + s.url` → `'<a href="'%20+%20s.url`). Ha ucciso `/map`. Contromisure in `map.html`: titoli passati con `| replace: ":", "\u003a"` (in JS vale `:` ma non fa scattare il pattern, quindi il documento non viene nemmeno ri-parsato) e popup costruiti con il DOM invece che concatenando HTML.
- **`data-count` è già preso**: il conteggio animato della home in `interactions.html` **sostituisce il contenuto** di ciò che seleziona. Selezionava `[data-count]` senza altri vincoli e ha svuotato la galleria dei post (#154), che usava lo stesso attributo per il numero di foto, lasciandoci dentro solo la cifra. Ora il selettore è `.stat-value[data-count]` e la galleria usa `data-photos`: tenere gli attributi dati aderenti al componente, mai generici.
- **Service worker** (`sw.js`, alla radice perché lo scope non può salire): l'HTML è **sempre network-first** e il nome della cache **non** è versionato per build — il cron giornaliero svuoterebbe la cache offline di tutti ogni giorno. In cache solo CSS (col suo hash nel nome, anche nel precache)/font/icone (cache-first) e immagini (stale-while-revalidate); `search.json`, `feed.xml`, `sitemap.xml`, `robots.txt` mai. **Per disattivarlo non basta cancellare il file**: chi lo ha installato continua a usarlo — serve deployare un worker che fa `unregister()` (ricetta in testa a `sw.js`).
- **giscus**: `repo-id`/`category-id` in `_config.yml` sono **node id GraphQL**, non valori da giscus.app — si rileggono con `gh api repos/:owner/:repo --jq .node_id` e una query GraphQL su `discussionCategories`. L'include costruisce lo `<script>` in JS perché `data-theme` deve seguire i due temi del sito e va deciso **prima** che l'iframe esista (dopo si cambia solo via `postMessage`).
- **Analytics**: `analytics-google: 'G-X841VQSHB8'` — GA4 attivo da agosto 2026 (proprietà "Allan Nava github pages - GA4", flusso web 5725926646); si spegne ricommentando la chiave. L'include non è lo snippet gtag standard — costruisce il tag da sé per poter **non** caricarlo: salta localhost/127.0.0.1 (niente statistiche da `jekyll serve`, Lighthouse CI e smoke test) e rispetta DNT/GPC. Attivarlo non tocca i punteggi Lighthouse (misurato).
- **Webmentions (#133)**: `_includes/webmention-links.html` mette i due `<link>` (webmention + pingback) nel `<head>` di **ogni** pagina — un mittente li cerca sulla pagina che sta linkando, non solo sui post; `_includes/webmentions.html` disegna la sezione sotto il post. Entrambi non emettono **nulla** finche' `webmentions.domain` e' vuoto in `_config.yml`: dichiarare l'endpoint di un dominio non registrato manda i mittenti su un 404. Il contenuto lo scrivono sconosciuti, quindi **solo `textContent` e `createElement`, mai `innerHTML`**, si usa `content.text` e mai `content.html`, e ogni `href` passa da un controllo di schema — un `javascript:` in `href` viene eseguito al click. Costruire il DOM invece di concatenare stringhe protegge anche da jemoji (nessuna stringa HTML da ri-parsare). Quel che non sta nel repo: registrare il dominio su webmention.io e collegare gli account su brid.gy.

## Pagine extra

- `map.html` (`/map`, post con `lat`/`lng`)
- `fitness.html` (`/fitness`, dati in `_data/workouts.yml`)
- `gear.md` (`/gear`)
- `archive.html` (`/archive`)
- `stats.html` (`/stats`)
- `stack.html` (`/stack`, le competenze da `_data/skills.yml`: ognuna dice **dove** è stata usata — al lavoro, in un ruolo precedente, nei progetti — e lo dice anche con la forma del segno, non solo col colore; in home le stesse in una griglia a riquadri)
- `videos.html` (`/videos`, apre col banner del canale YouTube in `_includes/channel-banner.html`: creste e scritta del banner del repo `cv`, colori dai token, numeri e ultimo video calcolati dai post a ogni build)
- `search.html` + `search.json` (`/search`, indice generato a build time)
- `play.html` (`/play`, il gioco Ridge run: tutto in `assets/js/ridge-run.js`, file statico senza front matter, quindi niente Liquid ne' jemoji; creste del banner, colori dai token).
