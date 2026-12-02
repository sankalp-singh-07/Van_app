# 1. Record architecture decisions

- **Status:** Accepted
- **Date:** 2026-08-08

## Context

This repository started as a design prototype: a single 1,146-line widget
holding ten screens, no routing, no persistence, no network. It is being taken
to production across a long sequence of phases (`prompts.md`, P1–P34), and
several of those phases make choices that are expensive to reverse — state
management, local database, sync semantics, encryption.

A decision made in phase 2 will be questioned in phase 20 by someone who was
not in the room, quite possibly the same person who made it. Without a record,
the options that were rejected get re-litigated, or worse, silently reversed
because the reason for the original choice is invisible in the code.

## Decision

We record architecturally significant decisions as ADRs in `docs/adr/`,
numbered sequentially, in the format described by Michael Nygard.

A decision is architecturally significant if reversing it would touch many
files, change a public contract, or alter what the product guarantees. Adding a
dependency to solve a local problem is not significant. Choosing the state
management library is.

Each record states the context, the decision, the consequences — including the
bad ones — and what was rejected and why. **Recording what we deliberately did
not build is as important as recording what we did.** The most expensive
mistakes on this repo will be things added speculatively, not things omitted.

ADRs are immutable once accepted. A decision that changes gets a new ADR that
supersedes the old one, and the old one is marked Superseded with a link. We do
not edit history to make past reasoning look better than it was.

## Consequences

- Every significant choice costs an extra file. This is the point; if writing
  the justification is hard, the decision probably needs more thought.
- New contributors can read `docs/adr/` in order and understand how the system
  came to look the way it does.
- Reversing a decision requires explicitly superseding it, which makes silent
  drift visible in review.
