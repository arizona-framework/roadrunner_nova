# Contributing to roadrunner_nova

How to report a bug, request a feature and submit your changes is in the
[contributing guide of arizona-framework](https://github.com/arizona-framework/.github/blob/main/CONTRIBUTING.md).
This page has what is special here.

## Setup

See `.tool-versions` for the required Erlang/OTP and rebar3 versions
(install via [mise](https://mise.jdx.dev/) or
[asdf](https://asdf-vm.com/)).

```bash
git clone https://github.com/arizona-framework/roadrunner_nova.git
cd roadrunner_nova
make compile
```

## Workflow

One command covers day-to-day development:

- **`make test`** (or `make precommit`, or `rebar3 precommit`) — run
  before every commit and before pushing. Formats-check Erlang via
  `erlfmt`, compiles, runs xref + hank + dialyzer, runs the eunit +
  Common Test suites with cover, fails if line
  coverage drops below 100 %, and builds the docs. CI runs the same
  command.

`make help` lists every target. Common ones:

- `make compile` / `make doc` / `make fmt`
- `make eunit` / `make ct` / `make dialyzer` / `make xref` / `make hank` (individual stages)
- `make clean` / `make distclean`

You can also invoke `rebar3 <task>` directly (the Makefile is just a
thin wrapper over the same targets). See `rebar.config` for the full
alias list.
