---
title: "Nomad to Kubernetes: what maps and what doesn't"
layout: post
date: 2026-12-08 12:00
tag:
- kubernetes
- nomad
- devops
- go
- migration
image: "https://allan-nava.github.io/nomad2k8s/assets/og-card.png"
headerImage: false
description: "What a Nomad job becomes in Kubernetes, field by field, and the parts that have no equivalent — a canary, a Vault template, a constraint — from building nomad2k8s."
category: blog
author: allan
---

<p align="center"><a href="https://allan-nava.github.io/nomad2k8s/"><img src="https://allan-nava.github.io/nomad2k8s/assets/logo.svg" alt="The nomad2k8s logo: a Nomad job, an arrow, a Kubernetes manifest" width="128" height="128"></a></p>

At work I run our platforms on **Nomad**, with Consul, across three data centres. We tried
Kubernetes on Talos a while ago and chose Nomad because it was simpler for our team, and I still
think that was right for us. But most of the market runs Kubernetes, so I have been learning it
from the inside: first by writing an operator,
[streamprobe-operator]({% post_url 2026-11-23-github-streamprobe-operator %}), and now by
building the thing I would want if we ever moved: a tool that turns a Nomad job into Kubernetes
manifests.

It is called **[nomad2k8s](https://allan-nava.github.io/nomad2k8s/)**: one Go binary, no
dependencies, open source. Writing it forced me to decide, field by field, what a Nomad job
*means* in Kubernetes. This post is that list, and the part that matters more: what does not
translate.

## The idea: manifests and a report

A converter that silently drops a canary or a Vault template produces manifests that apply
cleanly and behave differently. That is worse than no converter. So nomad2k8s writes two things:
the manifests, and a **report** of every field that has no Kubernetes equivalent, or only an
approximate one, with where it was and what to do instead.

```console
$ nomad job run -output web.nomad.hcl > web.json
$ nomad2k8s web.json > web.yaml
5 objects written; 8 fields not translated, 7 approximated

[not translated] group "api", router "shop": middlewares ratelimit@file
  → Traefik Middleware resources referenced with an annotation, or the controller's equivalents

[approximated] group "api", task "api": cpu = 500 MHz as 500m
  → Nomad counts MHz, Kubernetes cores: this assumes 1000 MHz is one core
```

The input is the job's JSON, the form `nomad job run -output` prints: Nomad turns HCL into it,
and it is the only parser that knows every version of its own syntax.

## What maps cleanly

Most of a job is mechanical, and that is the part worth automating:

| Nomad | Kubernetes |
|---|---|
| a `service` job | a Deployment per group |
| a `system` job | a DaemonSet |
| a periodic `batch` job | a CronJob (`prohibit_overlap` → `concurrencyPolicy: Forbid`) |
| group `count` | `replicas` |
| a task with the docker driver | a container |
| a `prestart` task | an init container (a sidecar one: a native sidecar) |
| a port with `to` | `containerPort`, plus `NOMAD_PORT_<label>` in the env so the app keeps working |
| a Consul `service` | a Service on the named port |
| `update` (`max_parallel`, `min_healthy_time`) | the rolling update, `minReadySeconds` |

One detail I like: **a Consul check becomes a readiness probe, not a liveness probe**. In Nomad,
a failing check takes the allocation out of Consul, which stops traffic; it restarts the task
only with `check_restart`. That is exactly readiness. Turning every check into a liveness probe
— the obvious mapping — would restart pods that are only slow, and make an outage worse.

## What maps, with an assumption

Some fields translate, but only by assuming something. The report says so every time:

- **CPU.** Nomad counts MHz, Kubernetes counts cores. nomad2k8s assumes 1000 MHz is one core,
  and writes no CPU limit, because Nomad's CPU is a share, not a cap.
- **Datacenters.** A job over `dc1` and `dc2` becomes a spread across zones. That assumes one
  cluster whose zones stand for the data centres; with a cluster per data centre, you deploy to
  each instead.
- **Constraints.** `${attr.kernel.name} = linux` is exactly `kubernetes.io/os: linux`. But
  `${node.class} = gpu` becomes a node label that someone has to put on the nodes.
- **Scaling.** A Nomad Autoscaler check on average CPU becomes an HPA at the same utilization,
  because the request nomad2k8s writes is Nomad's own allocation.

## What does not map, and what to do instead

This is the list I find most useful, because it is the work a migration really is:

- **A canary.** A Deployment has none. With `--canary rollout` the job becomes an Argo Rollout:
  the canaries' share of the count as a `setWeight` step, then a pause for the promotion, as in
  Nomad.
- **Vault templates.** consul-template has no Kubernetes equivalent. With `--secret-store`, a
  template that reads Vault KV becomes an ExternalSecret that renders the same file (an example
  below). Dynamic secrets (`database/creds/…`) still need a person: they are leases, not values.
- **Dynamic ports without `to`.** The task has no fixed port number, so none is written. Inventing
  one would be wrong in a way nobody would notice until it broke.
- **Host volumes.** A `hostPath` opens the node to the pod. That is a security decision, so it is
  reported, never written for you.
- **The data.** A CSI volume per allocation becomes a StatefulSet with a claim per pod, but the
  data in the Nomad volume is not moved. The report says it for every volume.

The Vault case, concretely. This template, rendered by Nomad into the task's environment:

{% raw %}
```text
{{ with secret "secret/data/shop/api" }}DB_PASSWORD={{ .Data.data.password }}{{ end }}
```
{% endraw %}

becomes an ExternalSecret that reads `password` from `shop/api` in the store and renders
{% raw %}`DB_PASSWORD={{ .password }}`{% endraw %} into a Secret, loaded into the container with
`envFrom`. Same variable, same value, no Vault token in the pod.

The one value nomad2k8s writes on its own is a claim's size: the schema requires one and the
job does not hold it. It writes a visible `1Gi` placeholder, reports it, and has a flag to set it.

## How I built it

The same habits as my other tools: tests first, golden files for a few realistic jobs (a web
service, a periodic batch job, a system job, a Postgres with a disk per instance), and every
generated manifest validated against the Kubernetes schemas with kubeconform in CI. Releases come
from one tag: binaries for three operating systems, a signed multi-arch image on GHCR, checksums
signed with cosign. And it can read every job of a running cluster through the Nomad API, with
one report for all of them.

## What I learned

Building a converter is a good way to learn both systems, because you cannot hand-wave a field.
Nomad and Kubernetes solve the same problems — scheduling, rolling updates, health, service
discovery — and most of the concepts map one to one. The differences are in the edges: who
restarts what, where a secret comes from, what a "data centre" is. Those edges are where a
migration takes its time, and where a tool should talk to you instead of guessing.

The code is on [GitHub](https://github.com/Allan-Nava/nomad2k8s), with the full mapping on
[the project's site](https://allan-nava.github.io/nomad2k8s/).
