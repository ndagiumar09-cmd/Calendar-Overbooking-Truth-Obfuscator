# Calendar-Overbooking-Truth-Obfuscator

This Clarinet project implements a tongue-in-cheek "calendar obfuscation" system on Stacks.
It provides smart contracts that help you plausibly explain away double bookings and
blur the sharp edges of your schedule.

> Disclaimer: This project is a playful demo of Clarity and should not be used to
> deceive people in real-world scheduling.

## High-level idea

The system models calendar events on-chain and gives you tools to:

- Record events with metadata about how "critical" or "flexible" they are.
- Retcon ("rewrite") the explanation for why an event was missed or double-booked.
- Publish fuzzy public signals that make it look like you were in **deep focus mode**
  even when your actual schedule was more relaxed.

There is **no cross-contract calling** and no trait usage; each contract is self-contained.

### Contracts

This project uses two contracts, each focused on a specific behavior:

1. `double-booking-retcon-engine`
   - Stores events and optional excuses for why an event could not be attended.
   - Allows the caller to attach or update an excuse string after the fact.
   - Tracks how many times an address has "retconned" events.

2. `focus-mode-alibi-beacon`
   - Lets users broadcast time-bounded "focus sessions" as alibis.
   - Stores a short reason for the session (e.g. "deep work", "strategy review").
   - Enables others to query whether an address claimed to be in focus mode
     at a particular block height.

Both contracts are intentionally simple and designed purely for demonstration.

## Data model

### double-booking-retcon-engine

- **Events** are stored in a map keyed by `(owner, event-id)`.
- Each event tracks:
  - `start-height` and `end-height` (inclusive) as `uint` block heights.
  - `title` and optional `details` as `string-utf8`.
  - `excuse` as an optional `string-utf8`, filled in when you decide to
    "rewrite" history.
- A separate map keeps a counter of how many excuses each principal has
  registered.

### focus-mode-alibi-beacon

- **Focus sessions** are stored in a map keyed by `(owner, session-id)`.
- Each session tracks:
  - `start-height` and `end-height` as `uint` block heights.
  - `reason` as `string-utf8`.
  - `public` flag as `bool`, so users can keep some sessions private.

## Core workflows

### Recording and retconning an event

1. Call `create-event` with a unique `event-id`, title, and time window.
2. If you later need to justify why you missed or double-booked the event,
   call `attach-excuse` with an excuse string.
3. You (and others) can read back your events and excuses using read-only
   functions like `get-event` and `get-retcon-count`.

### Broadcasting a focus-mode alibi

1. Call `start-focus-session` with a new `session-id`, time window, and reason.
2. Optionally mark the session as private; public sessions are queryable by
   anyone via `get-session` and `was-in-focus-mode`.
3. Later, you or others can check whether you claimed to be in focus mode
   during a particular block height.

## Development notes

- The project was bootstrapped with `clarinet new calendar-overbooking-truth-obfuscator`.
- Custom contracts are created with `clarinet contract new double-booking-retcon-engine`
  and `clarinet contract new focus-mode-alibi-beacon`.
- Run `clarinet check` from the project root to validate Clarity syntax
  across all contracts.
- Tests can be run with `npm test` once Node dependencies are installed.

## Safety and limitations

- No cross-contract calls are used; each contract operates only on its own state.
- There is no on-chain enforcement that excuses are truthful; this is purely a
  demonstration of data modeling, not an accountability tool.
- Time is modeled using block heights, which are approximate and chain-specific.
