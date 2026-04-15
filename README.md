# zsh-hash-suggest

**`#`** on an **empty** zsh line: plain-language in, shell commands out. **Anthropic** or **OpenAI** over **curl** + **jq** — no fzf. Same itch as [Warp](https://www.warp.dev/)'s `#` flow, for a normal terminal.

![Empty prompt with `#` query and numbered shell suggestions](assets/screenshot.png)

## Get it running

### 1. Load the plugin (pick one)

**[Zinit](https://github.com/zdharma-continuum/zinit)** — in `.zshrc`:

```zsh
zinit light MrTin/zsh-hash-suggest
```

**[Oh My Zsh](https://github.com/ohmyzsh/ohmyzsh)** — clone into custom plugins; the folder name must match what you put in `plugins=(...)`.

```zsh
git clone https://github.com/MrTin/zsh-hash-suggest \
  "${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/plugins/zsh-hash-suggest"
# in ~/.zshrc: plugins=(... zsh-hash-suggest)
```

**[zplug](https://github.com/zplug/zplug)** — in `.zshrc` before `zplug load` (run `zplug install` the first time):

```zsh
zplug "MrTin/zsh-hash-suggest", from:github, as:plugin
```

**[Antidote](https://github.com/mattmc3/antidote)** — add one line to your bundle file (often `~/.zsh_plugins.txt`):

```text
MrTin/zsh-hash-suggest
```

**[Sheldon](https://github.com/rossmacarthur/sheldon)** — in `~/.config/sheldon/plugins.toml` (then `sheldon lock` if you use lockfiles):

```toml
[plugins.zsh-hash-suggest]
github = "MrTin/zsh-hash-suggest"
```

**Manual** — clone the repo, then `source /path/to/zsh-hash-suggest/zsh-hash-suggest.plugin.zsh` from `.zshrc`.

### 2. API key

Set this in `.zshrc` *before* the plugin loads (provider defaults to `anthropic`):

```zsh
export HASH_SUGGEST_API_KEY="sk-..."
# export HASH_SUGGEST_PROVIDER=openai
```

### 3. Installer

Once per machine (checks **jq** / **curl**, records setup, prints every **`HASH_SUGGEST_*`** knob — re-run anytime). If you loaded manually, run `hash-suggest-install` from **that clone's** `bin/`.

```zsh
hash-suggest-install
```

### 4. Check

```zsh
hash-suggest-doctor
```

You need **jq**, **curl**, and a key from [Anthropic](https://console.anthropic.com/) and/or [OpenAI](https://platform.openai.com/) depending on `HASH_SUGGEST_PROVIDER`.

## Usage

1. Leave the line **empty**, press **`#`**.
2. Type a request (e.g. `undo last git commit`), **Enter** to fetch suggestions.
3. Use **↑** / **↓** or digits **1–n** to choose (**0** picks the **10th** row when there are 10); **Enter** inserts the line. **Esc** cancels the menu. **Backspace** on an empty query cancels the whole flow.

| Action | Result |
|--------|--------|
| `#` on an **empty** line | Inline query; **Enter** calls the API and opens the picker |
| `#` when the buffer already has text | Inserts a literal `#` |
| In the picker | **↑** / **↓** move; **Enter** picks the highlighted row; **1–n** jump to a row (**0** → row 10 when there are 10); type or **Backspace** to edit the query and search again |
| **Esc** in the menu | Cancel without changing the buffer |

For other workflows, [fzf](https://github.com/junegunn/fzf) is still a solid general picker; this plugin does not depend on it.

## Configuration

Minimum: **`HASH_SUGGEST_API_KEY`**. Optional: **`HASH_SUGGEST_PROVIDER`** (`anthropic` \| `openai`), **`HASH_SUGGEST_MODEL`**, **`HASH_SUGGEST_TOTAL`** (how many command lines to ask for; default **5**; only **1–10** are used — lower/higher values are adjusted to **1** or **10**), debug and UI toggles — see the output of **`hash-suggest-install`** for the authoritative list and defaults.

**`hash-suggest-doctor`** prints *resolved* values (and flags missing deps or keys).

## Debugging

- Set **`HASH_SUGGEST_DEBUG=1`** in the shell where you use `#` to append a readable timeline (widget, fetch, menu keys) plus **`hash-suggest-query`** stderr blocks to a file (default: `$XDG_STATE_HOME/zsh-hash-suggest/debug.log`, usually `~/.local/state/...`). ZLE owns the TTY; logging to a file avoids garbling the prompt. **`HASH_SUGGEST_DEBUG_TRACE=1`** adds very noisy lines (bare `Esc` noise in the query field, every menu redraw).
- In another terminal: **`hash-suggest-logs`** (or `tail -f` on that path).
- From a normal prompt, **`HASH_SUGGEST_DEBUG=1 hash-suggest-query "your question"`** prints HTTP/debug on stderr without the widget.
- Log size is capped by default (trim keeps the last chunk of lines). Tunables are listed in **`hash-suggest-install`** output (`HASH_SUGGEST_DEBUG_LOG_*`).

## Repository layout

- **`zsh-hash-suggest.plugin.zsh`** — entrypoint (sources `lib/hash-suggest.*.zsh`).
- **`lib/`** — widget, TTY, fetch, debug, etc.
- **`bin/hash-suggest-query`** — LLM HTTP client.
- **`bin/hash-suggest-{install,doctor,logs}`** — setup, diagnostics, log tail; they **`source lib/hash-suggest-cli-common.sh`** for shared defaults and the env cheat sheet.

## How it works

- **`#`** is a ZLE widget: only an **empty** buffer runs it; otherwise you get a literal `#`.
- Suggestions come from **`bin/hash-suggest-query`** (bash subprocess, **curl** + **jq**). **Stdout** is one command per line. The same query string reuses the last successful reply **in memory** (no second API call until the query changes).
- The numbered picker draws on **`/dev/tty`**, not `fzf` / not a nested full-screen TUI.

## Development

Clone and load from disk:

```zsh
git clone https://github.com/MrTin/zsh-hash-suggest ~/.zsh/zsh-hash-suggest
source ~/.zsh/zsh-hash-suggest/zsh-hash-suggest.plugin.zsh
```

Reload after edits:

```zsh
source ~/.zsh/zsh-hash-suggest/zsh-hash-suggest.plugin.zsh
```

**Gotcha:** avoid `emulate -L zsh` in helpers that assign **globals** the widget reads later (locals shadow them). Use explicit `local` only for temporaries.
