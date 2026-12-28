---
title: "Alexa, domani si arrampica?"
layout: post
date: 2026-12-28 08:00
tag:
- climbing
- alexa-skill
- javascript
- vercel
- github-actions
image: "https://raw.githubusercontent.com/Allan-Nava/cragcast-alexa/main/public/og-card.png"
headerImage: false
description: "Meteo falesie, una skill Alexa in italiano che dice a voce se si arrampica domani: cosa le si può chiedere e come gira gratis su Vercel."
category: blog
author: allan
lang: it
locale: it_IT
---

A ottobre ho raccontato [cragcast]({{ site.url }}{% post_url 2026-10-15-allan-nava-cragcast %}), che dice se
una falesia è asciutta domani. Nel frattempo è cresciuto: da 75 falesie in Lombardia a circa 780, con
Piemonte e Trentino-Alto Adige, più le vie ferrate lombarde. Mancava un modo per chiederlo
a voce. Così è nata **Meteo falesie**, una skill Alexa in italiano:

> **Io:** Alexa, chiedi a meteo falesie dove si arrampica domani in provincia di Lecco.
>
> **Alexa:** Domani, domenica 27 dicembre, in provincia di Lecco, si va in 45 falesie su 48, forse in 3.
> Per esempio: Placca del Bhikku, a Barzio; Lagoland, a Varenna; Sass Negher, a Colico. Vuoi sapere altro?

## Cosa le si può chiedere

- **dove si arrampica**, per regione, provincia o comune, oggi, domani, dopodomani o nel weekend;
- **qual è il giorno migliore**, e confronta i tre giorni;
- **perché no?**, e dice cosa pesa: freddo, vento, roccia ancora bagnata;
- **come sono le ferrate**, per la Lombardia.

Dopo una risposta basta continuare: *e lunedì?*, *e a Bergamo?*. Tutte le frasi, con una ricerca sui
luoghi, sono nella [guida](https://cragcast-alexa.vercel.app/guida).

## Si chiede un luogo, non una falesia

La prima scelta è stata rinunciare ai nomi delle falesie. Per il riconoscimento vocale
italiano *Lecco* o *Arco* sono facili, *Klettergarten Hintersegg* no. Quindi si chiede una zona, e la skill risponde con quante
falesie vanno bene e tre nomi da cui partire: prima quelle di cui si conosce l'esposizione, poi le più
asciutte, poi le più calde.

Il giudizio resta quello di cragcast. La skill lo legge e conta, senza ricalcolare niente: così la
pagina e l'Echo dicono sempre la stessa cosa.

## Come gira, senza spendere

Amazon ospitava gratis il codice delle skill, ma dall'8 dicembre 2026 non lo fa più per quelle nuove. L'ho
messo su **Vercel**, nel piano gratuito, e questo ha portato un lavoro in più: un indirizzo pubblico
deve verificare da solo che ogni richiesta arrivi davvero da Amazon. La skill controlla la catena di
certificati, la firma, l'orario e il proprio identificativo; tutto il resto riceve un errore 400.

È JavaScript **senza dipendenze**: legge il JSON che cragcast pubblica ogni tre ore su GitHub Pages. Se i dati
sono più vecchi di dodici ore, lo dice a voce.

Il resto lo fanno le **GitHub Actions**:

- a ogni modifica girano i test, e le frasi nuove arrivano ad Amazon da sole;
- ogni lunedì l'elenco dei luoghi si allinea a cragcast, e si ferma se ne sparissero troppi insieme;
- dopo ogni invio partono i controlli di certificazione di Amazon.

## A che punto è

Funziona a voce sul mio Echo. L'ho mandata ad Amazon il 26 dicembre per lo store italiano, gratis, e sto
aspettando la risposta. Fino ad allora si può
[installare sul proprio Echo](https://cragcast-alexa.vercel.app/installa), con account gratuiti e un po' di
pazienza.

Il prossimo passo è già scritto: *ricorda la provincia di Lecco*, così basta aprire la skill per avere la
risposta della propria zona.

Il giudizio è una stima dalle previsioni: non sostituisce uno sguardo alla roccia, né il bollettino
valanghe. Il codice è su [GitHub](https://github.com/Allan-Nava/cragcast-alexa) (MIT), e se l'Echo non
capisce il nome di un luogo, una segnalazione lì è il contributo più utile.
