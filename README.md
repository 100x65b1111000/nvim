# Neovim Config

A fast, minimal, and heavily customized Neovim configuration focused on performance and clean ergonomics.

> ⚡ **Startup time:** ~20ms

<img width="1920" height="1080" alt="image" src="https://github.com/user-attachments/assets/3231a689-8020-4112-8402-c45dcc42c52e" />

> [!NOTE]
> Built around my daily workflow, with a modular Lua structure so individual parts (LSP servers, snippets, plugins, or the custom UI) are easy to tweak or extract.

## Table of Contents

* [Screenshots](#screenshots)
* [Prerequisites](#prerequisites)
* [Install](#install)
* [Highlights & Plugins](#highlights--plugins)
* [How-To Guides](#how-to-guides)
  * [Add Snippets](#add-snippets)
  * [Add an LSP Server](#add-an-lsp-server)
  * [Use `lua/ui` in Your Config](#use-luaui-in-your-config)
  * [Add Custom Statusline Modules](#add-custom-statusline-modules)
* [Keybindings](#keybindings)
* [Contributing](#contributing)

## Screenshots

<details>
    <summary><h3>Picker (click to expand)</h3></summary>
    <img width="1920" height="1080" alt="image" src="https://github.com/user-attachments/assets/c7e422c9-84af-46fa-b925-604a2dd2a53b" />
</details>
<details>
    <summary><h3>File Explorer (click to expand)</h3></summary>
    <img width="1920" height="1080" alt="image" src="https://github.com/user-attachments/assets/200577fd-fdbb-494d-a4c1-44bee36b1d07" />
</details>
<details>
    <summary><h3>Completions (click to expand)</h3></summary>
    <img width="1920" height="1080" alt="image" src="https://github.com/user-attachments/assets/4107f082-533a-4e47-876d-2f8c6967839f" />
</details>
<details>
    <summary><h3>Splits (click to expand)</h3></summary>
    <img width="1920" height="1080" alt="image" src="https://github.com/user-attachments/assets/a800fcfb-c145-4f98-a2ad-138e2c44928c" />
</details>
<details>
    <summary><h3>Which-Key (click to expand)</h3></summary>
    <img width="1920" height="1080" alt="image" src="https://github.com/user-attachments/assets/85565852-cff8-4ddf-9492-2e9d76467230" />
</details>
<details>
    <summary><h3>Diagnostics (click to expand)</h3></summary>
    <img width="1920" height="1080" alt="image" src="https://github.com/user-attachments/assets/00faa27d-6037-45fe-91dc-54b51c801051" />
</details>
<details>
    <summary><h3>Plugin Manager (click to expand)</h3></summary>
    <img width="1920" height="1080" alt="image" src="https://github.com/user-attachments/assets/ecfd9674-0a62-4cf4-a03d-46455761981b" />
</details>
<details>
    <summary><h3>Mason (click to expand)</h3></summary>
    <img width="1920" height="1080" alt="image" src="https://github.com/user-attachments/assets/7db2dfec-d207-4fbd-88d0-a12ab77c4bed" />
</details>

## Prerequisites

* **Neovim:** 0.11+ (built against 0.13-dev; required for `vim.lsp.config`, `:restart`, etc.).
* **Git:** for cloning the repository and plugin management.
* **Nerd Font:** required for icons in the custom UI (`VictorMono Nerd Font Propo` used here).
* **C Compiler (`gcc` or `clang`):** for `nvim-treesitter` parsers and native builds.
* **Ripgrep (`rg`):** fast grep backend.

## Install

Back up your existing Neovim config and data:

```bash
mv ~/.config/nvim ~/.config/nvim.bak
mv ~/.local/share/nvim ~/.local/share/nvim.bak
```

Clone this repository:

```bash
git clone https://github.com/100x65b1111000/nvim.git ~/.config/nvim
```

Launch Neovim and let `lazy.nvim` install all plugins:

```bash
nvim
```

## Highlights & Plugins

### Custom UI (`lua/ui`)

* **Statusline (~0.25ms):** Shows mode, buffer status, git branch & diff stats, diagnostics, an animated LSP loading spinner with ready indicator, and width-aware priority trimming so narrow splits never clip essential info.
  ![image](https://github.com/user-attachments/assets/4030f2b2-efea-44dc-bde8-60b319abece2)
* **Tabline (~0.20ms):** Single-key **jump mode** (`<leader>bj`), overflow indicators, duplicate filename disambiguation (showing parent folder), and clickable buffer/tabpage controls.
  ![image](https://github.com/user-attachments/assets/2d06e484-7659-4098-b6e5-7250a033a10d)
* **Statuscolumn (~0.03ms):** Combines git signs, diagnostics, line numbers, and clickable fold indicators.

### Core & Plugins

* **Plugin manager & Startup:** [lazy.nvim](https://github.com/folke/lazy.nvim), [dashboard.nvim](https://github.com/nvimdev/dashboard.nvim), [vim-startuptime](https://github.com/dstein64/vim-startuptime)
* **Colorschemes:** [kanagawa.nvim](https://github.com/rebelot/kanagawa.nvim), [tokyonight.nvim](https://github.com/folke/tokyonight.nvim)
* **Search & Navigation:** [fff.nvim](https://github.com/dmtrKovalenko/fff) (Rust-backed fuzzy finder & live/fuzzy grep), [mini.files](https://github.com/echasnovski/mini.files), [dropbar.nvim](https://github.com/bekaboo/dropbar.nvim), [which-key.nvim](https://github.com/folke/which-key.nvim)
* **LSP, Completion & Formatting:** Native `vim.lsp.config` + [mason.nvim](https://github.com/williamboman/mason.nvim), [fidget.nvim](https://github.com/j-hui/fidget.nvim), [blink.cmp](https://github.com/saghen/blink.cmp), [LuaSnip](https://github.com/L3MON4D3/LuaSnip), [conform.nvim](https://github.com/stevearc/conform.nvim), [nvim-treesitter](https://github.com/nvim-treesitter/nvim-treesitter), [lazydev.nvim](https://github.com/folke/lazydev.nvim)
* **Editing & Visuals:** [gitsigns.nvim](https://github.com/lewis6991/gitsigns.nvim), [markview.nvim](https://github.com/oxy2dev/markview.nvim), [helpview.nvim](https://github.com/oxy2dev/helpview.nvim), [nvim-highlight-colors](https://github.com/brenoprata10/nvim-highlight-colors), [mini.pairs](https://github.com/echasnovski/mini.pairs), [mini.icons](https://github.com/echasnovski/mini.icons), [showkeys](https://github.com/nvzone/showkeys)

## How-To Guides

### Add Snippets

Snippets live in `./lua/snippets/`. Add a `<filetype>.lua` file there using LuaSnip syntax and it will be loaded automatically.

### Add an LSP Server

Create a file under `./lua/config/lsp/servers/` (for example, `basedpyright.lua`):

```lua
vim.lsp.config("basedpyright", {
    cmd = { "basedpyright-langserver", "--stdio" },
    filetypes = { "python" },
    settings = {
        basedpyright = {
            analysis = {
                typecheckingmode = "standard",
                autoimportcompletions = true,
            },
        },
    },
})

vim.lsp.enable("basedpyright")
```

Shared capabilities and `on_attach` keybindings are attached automatically by `lua/config/lsp/`.

### Use `lua/ui` in Your Config

> [!NOTE]
> A Nerd Font is required for icons. [mini.icons](https://github.com/echasnovski/mini.nvim/blob/main/readmes/mini-icons.md) is optional—if loaded, filetype icons and colors are pulled from it automatically.

1. Copy `lua/ui` into your Neovim config (`~/.config/nvim/lua/ui`).
2. Call `setup()` from your config:

```lua
-- Enable all custom UI elements
require("ui").setup({ enabled = true })

-- Or disable individual elements
require("ui").setup({
    enabled = true,
    statusline = { enabled = false },
})
```

### Add Custom Statusline Modules

Define a function returning a module table with any of these fields:

* `string`: (required) text to display.
* `hl_group`: highlight group for `string`.
* `icon`: icon string.
* `icon_hl`: highlight group for `icon`.
* `reverse`: if `true`, renders `string` before `icon` (default `false`).
* `show_left_sep` / `show_right_sep`: toggle section separators.
* `left_sep_hl` / `right_sep_hl`: highlight groups for separators.
* `trim_priority`: higher numbers trim first when the window narrows (`0` never trims).

```lua
local function my_date_module()
    return {
        string = os.date("%y-%m-%d"),
        hl_group = "Comment",
        icon = " ",
        icon_hl = "Special",
    }
end

require("ui").setup({
    enabled = true,
    statusline = {
        enabled = true,
        left = {
            modules = { "mode", "buf-status", "bufinfo", my_date_module },
        },
    },
})
```

![image](https://github.com/user-attachments/assets/cb20e4b5-c8d9-47c2-8f69-1cc5ef9a0d81)

## Keybindings

<details>
    <summary><h3>Core Keybindings (click to expand)</h3></summary>
    <details>
        <summary>Normal Mode (click to expand)</summary>
        <table>
            <thead>
                <tr>
                    <th>Key</th>
                    <th>Description</th>
                </tr>
            </thead>
            <tbody>
                <tr><td><code>&lt;leader&gt;a</code></td><td>Select all</td></tr>
                <tr><td><code>&lt;leader&gt;ay</code></td><td>Select all and copy</td></tr>
                <tr><td><code>&lt;Esc&gt;</code></td><td>Clear search highlight</td></tr>
                <tr><td><code>;</code></td><td>Command mode (<code>:</code>)</td></tr>
                <tr><td><code>&lt;Tab&gt;</code> / <code>&lt;S-Tab&gt;</code></td><td>Next / previous tab</td></tr>
                <tr><td><code>&lt;leader&gt;bh</code> / <code>&lt;leader&gt;bl</code></td><td>Previous / next buffer</td></tr>
                <tr><td><code>&lt;leader&gt;bj</code></td><td>Toggle tabline jump mode</td></tr>
                <tr><td><code>&lt;leader&gt;bd</code></td><td>Delete buffer</td></tr>
                <tr><td><code>&lt;leader&gt;bb</code></td><td>Switch with previous buffer</td></tr>
                <tr><td><code>&lt;leader&gt;bp</code></td><td>List buffers</td></tr>
                <tr><td><code>&lt;leader&gt;wh/j/k/l</code></td><td>Focus window (left/down/up/right)</td></tr>
                <tr><td><code>&lt;leader&gt;ws</code> / <code>&lt;leader&gt;wv</code></td><td>Split horizontal / vertical</td></tr>
                <tr><td><code>&lt;leader&gt;wq</code> / <code>&lt;leader&gt;wo</code></td><td>Quit window / close other windows</td></tr>
                <tr><td><code>&lt;leader&gt;wT</code> / <code>&lt;leader&gt;ww</code> / <code>&lt;leader&gt;wx</code></td><td>Break to tab / switch / swap window</td></tr>
                <tr><td><code>&lt;leader&gt;w+/-/_/&gt;/&lt;/|/=</code></td><td>Resize / equalize windows</td></tr>
                <tr><td><code>&lt;leader&gt;th</code> / <code>&lt;leader&gt;tv</code> / <code>&lt;leader&gt;tf</code></td><td>Open terminal (split / vsplit / float)</td></tr>
                <tr><td><code>&lt;leader&gt;hv</code> / <code>&lt;leader&gt;hh</code></td><td>Open help (vertical / horizontal split)</td></tr>
                <tr><td><code>&lt;C-j&gt;</code> / <code>&lt;C-k&gt;</code></td><td>Move current line down / up</td></tr>
                <tr><td><code>&lt;C-S-R&gt;</code></td><td>Restart Neovim</td></tr>
                <tr><td><code>&lt;leader&gt;L</code> / <code>&lt;leader&gt;M</code></td><td>Open Lazy / Mason</td></tr>
                <tr><td><code>&lt;leader&gt;;</code></td><td>Pick symbols from winbar (dropbar)</td></tr>
            </tbody>
        </table>
    </details>
    <details>
        <summary>Visual &amp; Insert Mode (click to expand)</summary>
        <table>
            <thead>
                <tr>
                    <th>Mode</th>
                    <th>Key</th>
                    <th>Description</th>
                </tr>
            </thead>
            <tbody>
                <tr><td>Visual</td><td><code>&lt;C-j&gt;</code> / <code>&lt;C-k&gt;</code></td><td>Move selected lines down / up</td></tr>
                <tr><td>Visual</td><td><code>/</code> / <code>?</code></td><td>Search forward / backward within selection</td></tr>
                <tr><td>Insert</td><td><code>&lt;C-j&gt;</code> / <code>&lt;C-k&gt;</code></td><td>Move current line down / up</td></tr>
                <tr><td>Insert</td><td><code>&lt;C-d&gt;</code></td><td>Delete previous word</td></tr>
                <tr><td>Terminal</td><td><code>&lt;Esc&gt;</code></td><td>Exit terminal mode</td></tr>
            </tbody>
        </table>
    </details>
</details>

<details>
    <summary><h3>Fuzzy Finder: `fff.nvim` (click to expand)</h3></summary>
    <table>
        <thead>
            <tr>
                <th>Key</th>
                <th>Description</th>
            </tr>
        </thead>
        <tbody>
            <tr><td><code>&lt;leader&gt;ff</code></td><td>Find files</td></tr>
            <tr><td><code>&lt;leader&gt;fg</code></td><td>Live grep</td></tr>
            <tr><td><code>&lt;leader&gt;fz</code></td><td>Live fuzzy grep</td></tr>
            <tr><td><code>&lt;leader&gt;fw</code></td><td>Search word / selection under cursor (normal, visual)</td></tr>
        </tbody>
    </table>
</details>

<details>
    <summary><h3>File Explorer: `mini.files` (click to expand)</h3></summary>
    <table>
        <thead>
            <tr>
                <th>Key</th>
                <th>Description</th>
            </tr>
        </thead>
        <tbody>
            <tr><td><code>&lt;leader&gt;e</code></td><td>Toggle explorer</td></tr>
            <tr><td><code>g.</code></td><td>Toggle hidden files (in explorer)</td></tr>
            <tr><td><code>g/</code></td><td>Set cwd (in explorer)</td></tr>
            <tr><td><code>go</code></td><td>Open in OS (in explorer)</td></tr>
            <tr><td><code>gy</code></td><td>Yank path (in explorer)</td></tr>
        </tbody>
    </table>
</details>

<details>
    <summary><h3>LSP Keybindings (buffer-local, click to expand)</h3></summary>
    <table>
        <thead>
            <tr>
                <th>Key</th>
                <th>Description</th>
            </tr>
        </thead>
        <tbody>
            <tr><td><code>&lt;leader&gt;ld</code> / <code>&lt;leader&gt;lD</code></td><td>Jump to definition / type definition</td></tr>
            <tr><td><code>&lt;leader&gt;ll</code></td><td>Jump to declaration</td></tr>
            <tr><td><code>&lt;leader&gt;li</code></td><td>Show implementations</td></tr>
            <tr><td><code>&lt;leader&gt;lh</code> / <code>&lt;leader&gt;ls</code></td><td>Hover info / signature help</td></tr>
            <tr><td><code>&lt;leader&gt;lc</code></td><td>Code actions</td></tr>
            <tr><td><code>&lt;leader&gt;lF</code></td><td>Format buffer / selection</td></tr>
            <tr><td><code>&lt;leader&gt;lf</code></td><td>Show floating diagnostics</td></tr>
            <tr><td><code>&lt;leader&gt;lI</code></td><td>Toggle inlay hints</td></tr>
            <tr><td><code>&lt;leader&gt;lr</code> / <code>&lt;leader&gt;lR</code></td><td>Rename symbol / restart LSP client</td></tr>
        </tbody>
    </table>
</details>

## Contributing

<<<<<<< HEAD
Contributions are highly welcome! whether it's reporting a bug, suggesting an enhancement, or submitting a pull request.

*   **Reporting issues:** if you encounter any bugs or have suggestions for improvements, feel free to open an issue. Provide as much detail as possible, including steps to reproduce, your neovim version, and any relevant error messages.
*   **Pull requests:**
    *   For small fixes or enhancements, feel free to submit a pr directly.
    *   For more significant changes, it's a good idea to open an issue first to discuss the proposed changes and ensure they align with the project's direction.
    *   Please try to follow the existing coding style and provide a clear description of your changes in the pr.
=======
Issues and pull requests are welcome. Please include your Neovim version and steps to reproduce when reporting bugs.
>>>>>>> fb31c91 (Update README)
