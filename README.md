# Spellweaver

An Elixir-wrapped spell checker for code.

This library takes Bun as a runtime, downloads cspell and uses it to check the
spelling in your Elixir code. Intended for CI usage.

## Installation

Install using igniter to also get offered a default `.cspell.json` config:

```sh
mix archive.install hex igniter_new
mix igniter.install spellweaver
```

Or manually by adding `spellweaver` to your list of dependencies in `mix.exs`:

```elixir
def deps do
  [
    {:spellweaver, "~> 0.1.0", runtime: false}
  ]
end
```

## Usage

Run the spell checker:

```sh
mix spellweaver.check
```

### Pinning cspell Version

For CI environments, you can pin a specific cspell version using the `--cspell-version` flag:

```sh
mix spellweaver.check --cspell-version 9.4.0
```

This ensures consistent spell checking across builds and prevents breaking changes from new cspell releases.

Example CI configuration (GitHub Actions):

```yaml
- name: Run spell checker
  run: mix spellweaver.check --cspell-version 9.4.0
```

### Caching cspell and its dictionaries

cspell and its dictionary packages are downloaded on the first run and stored
in `priv/bun` inside the spellweaver dependency, so in a project using
spellweaver that is `deps/spellweaver/priv/bun`. Later runs reuse that install
without touching the network as long as the requested cspell version matches
the installed one.

In CI, cache that directory to avoid downloading on every build:

```yaml
- name: Cache cspell
  uses: actions/cache@v4
  with:
    path: deps/spellweaver/priv/bun
    key: cspell-${{ runner.os }}-9.4.0
```

If you already cache all of `deps`, this is covered. A version given as a tag
or range, such as `latest`, is always resolved again by Bun.
