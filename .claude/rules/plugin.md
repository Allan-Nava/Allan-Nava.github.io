---
paths:
  - "_plugins/**"
---

# Plugin Jekyll

- **Gli hook `_plugins` girano DUE VOLTE sui post**: registrando su `[:posts, :pages, :documents]` un post è sia `:post` sia `:document`, quindi `post_render` scatta due volte sullo stesso output. Ogni trasformazione va resa idempotente (`responsive_images.rb` fa matchare `<picture>…</picture>` prima di `<img>`, `lazy_images.rb` usa un lookahead negativo) — altrimenti si ottengono elementi annidati.
- **I `_plugins/` girano anche sul sito pubblicato**: Pages e' su `build_type: workflow` (verificato con `gh api repos/:owner/:repo/pages`), quindi a pubblicare e' l'artifact di `jekyll.yml`, costruito con `bundle exec jekyll build` completo. Riscontro sul live: `/projects/` serve 158 `thumb-placeholder`, che li genera un filtro Liquid di `_plugins/card_placeholder.rb`. **Non era vero fino a #144**, quando Pages stava su `build_type: legacy` e il builder safe-mode di GitHub ignorava i `_plugins/`: se una feature costruita su un plugin non si vede sul live, ricontrollare prima di tutto quel campo.

## Elenco

- `_plugins/seo.rb` (dal crawl del 2026-11-25: data nel `<title>` dei post con titolo duplicato via `seo_title`; description dei progetti troppo corte arricchite, con l'originale in `card_description` per le card; "Page N of M" nelle pagine paginate di `/blog/`; `video_id` per il `VideoObject` di `_includes/schema-video.html`)
- `_plugins/video_descriptions.rb` (description generata per i post video che non l'hanno: titolo, autore, data, video verticale o no; segna `description_generated: true` e le card dei listing la saltano, #185)
- `_plugins/site_css.rb` (il CSS del sito come `assets/css/main-<hash>.css`, una compilazione per build, #181)
- `_plugins/lazy_images.rb` (lazy loading immagini)
- `_plugins/youtube_thumbnails.rb` (`image:` vuota + facade `<lite-youtube>` → thumbnail `i.ytimg.com`, 114 post)
- `_plugins/toc.rb` (riempie lo slot `toc-slot` di `post.html` con l'indice degli `h2`/`h3`, da 3 titoli in su)
- `_plugins/responsive_images.rb` (avvolge gli `<img>` locali in `<picture>` **solo se le varianti esistono su disco**; salta le thumbnail `.thumb` perché `home-blog-projects.sass` le stila con selettori a figlio diretto)
- `_plugins/photo_gallery.rb` (≥2 immagini consecutive → `<div class="gallery" data-photos="N">`, 22 post/76 foto; riconosce il blocco sia con sia senza `<picture>`, quindi non dipende dall'ordine di caricamento)
- `_plugins/page_lastmod.rb` (`<lastmod>` delle pagine nella sitemap, da git, #188)
- `_plugins/short_thumbs.rb` (copia da 270px delle anteprime verticali per le card, scritta da `scripts/cache_short_thumbs.rb`, #187)
- `_plugins/site_counts.rb` (unica fonte dei conteggi mostrati nelle pagine, #155: mai ricalcolarli in Liquid)
- `_plugins/project_tags.rb` (tag dei progetti per i filtri di `/projects`)
- `_plugins/text_filters.rb` (`strip_emoji_shortcodes`)
- Facade video: `_includes/youtube-facade.html`; lightbox: `_includes/lightbox.html` (incluso solo sui post)
- Tema: `_includes/theme-init.html` (nel `<head>`, applica la scelta salvata **prima del primo paint**) + toggle cablato in `_includes/interactions.html`.
