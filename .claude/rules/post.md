---
paths:
  - "_posts/**"
  - "scripts/validate_posts.rb"
  - "scripts/consolidate_tags.rb"
  - "_data/tag_aliases.yml"
---

# Post e contenuti

- **Data di un post nuovo: mai nel futuro (UTC)** — `_config.yml` non imposta `timezone`, quindi Jekyll ragiona in UTC e **salta i post con data futura**. Un `{% post_url %}` verso un post cosi' rompe la **build intera** ("Could not find post … in tag 'post_url'"), e il deploy si ferma: successo il 2026-10-12 col post sul premio Sevilla FC+, datato "2026-10-13 10:00" e mergiato alle 00:41 ora italiana (22:41 UTC del giorno prima). Senza un `post_url` che lo cita il post viene invece **scartato in silenzio**: build verde, deploy riuscito, pagina 404. In locale non si vede, perche' il fuso e' quello italiano: per verificare come la CI, `TZ=UTC bundle exec jekyll build` e poi cercare il file in `_site/`. Data e nome file di un post nuovo = un'ora gia' passata in UTC.
- **Tag: una sola scrittura per argomento** — `iOS` e `ios` per Jekyll sono tag diversi ma hanno lo stesso slug, quindi generano due chip e due archivi con meta' dei post ciascuno. `validate_posts.rb` avvisa quando due tag collidono sullo slug; per unificarli c'e' `scripts/consolidate_tags.rb` (canonica: la variante gia' uguale al proprio slug, altrimenti la piu' usata).
- **Immagini nei post**: usare **URL relativi** per coerenza (vedi commit recenti).
- **Git LFS**: i `.MOV` sotto `assets/video/` sono LFS-tracked e la checkout CI **non** scarica gli oggetti LFS → i video self-hosted arrivano al sito live come pointer file rotti. Nuovi video = **embed YouTube con la facade `<lite-youtube videoid="…">`** (non `<iframe>`, non file nel repo). La facade è `_includes/youtube-facade.html`.
- **Video YouTube morti: si controlla `i.ytimg.com`, non `watch?v=`** — per un video inesistente YouTube serve la sua pagina di errore con **200**, quindi sondare `watch?v=` non distingue nulla; l'oembed e `hqdefault.jpg` invece danno 404. Il controllo va fatto con uno User-Agent da browser e **validato contro un id notoriamente vivo**: senza quel riferimento non si distingue "video morto" da "sono stato bloccato", e si cancellerebbero embed buoni. Un video rimosso non lascia solo un player vuoto: da quel videoid `_plugins/youtube_thumbnails.rb` deriva la thumbnail, che e' anche l'`og:image` del post (#170).
- **Paginazione `/blog` attiva** (`paginate: 10`): `jekyll-paginate` v1 conta anche i progetti `hidden`, quindi le pagine vecchie mostrano <10 item (dettaglio in `docs/architecture.md`).

## Content model

Tutto in `_posts/YYYY-MM-DD-slug.markdown`. Il campo front-matter `category` separa i due tipi:

**Blog post** (`category: blog`) — elencato su `/blog`:
```yaml
---
title: "Post Title"
layout: post
date: 2024-04-27 13:00
tag:
- some-tag
image: ""
headerImage: false
description: "Short description"
category: blog
author: allan
---
```

**Progetto** (`category: project`) — elencato su `/projects`, nascosto dal blog:
```yaml
---
title: "Project Name"
layout: post
date: 2019-01-18 20:30
tag:
- javascript
projects: true       # appare nella pagina projects
hidden: true         # fuori dalla paginazione blog
category: project
author: allan
externalLink: https://example.com   # opzionale: la pagina projects linka qui
---
```

Altri flag: `star: true` (evidenzia in listing), `hidden: true` (esclude dal blog). `author` deve corrispondere a una chiave sotto `authors:` in `_config.yml` (oggi solo `allan`).
