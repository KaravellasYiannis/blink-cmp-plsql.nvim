# blink-cmp-plsql

PL/SQL and SQL keyword completion source for blink.cmp. It provides a curated keyword list and assigns sensible completion kinds (Function, Struct, Constant, Operator, Keyword), with options to add or override entries.

## Install

Use your plugin manager to add [`KaravellasYiannis/blink-cmp-plsql.nvim`](https://github.com/KaravellasYiannis/blink-cmp-plsql.nvim), then enable it in blink.cmp. The key piece is adding a `plsql` provider and including it in `sources.default`.

```lua
require('blink.cmp').setup({
  sources = {
    default = { 'lsp', 'buffer', 'snippets', 'path', 'plsql' },
    providers = {
      plsql = {
        name = 'PLSQL',
        module = 'blink-cmp-plsql',
        opts = {
          -- Optional overrides
          -- filetypes = { 'plsql', 'sql' },
          -- kind_additions = { Function = { 'DBMS_OUTPUT' } },
          -- kind_overrides = { TRUE = 'Constant' },
        },
      },
    },
  },
})
```

## Enablement checklist

- Add `plsql` to `sources.default`.
- Add the provider under `sources.providers` with `module = 'blink-cmp-plsql'`.
- Ensure your buffers have `filetype=plsql` or `filetype=sql` (or set `opts.filetypes`).

## Options

- `filetypes`: list of filetypes to enable (default `{ 'plsql', 'sql' }`). If empty or not set, it is enabled for all filetypes.
- `kind_additions`: add keywords to specific kinds.
- `kind_overrides`: map specific keywords to a kind name.

### Kind names

This source uses these `blink.cmp.types` kinds:

- `Function`
- `Struct` (data types)
- `Constant`
- `Operator`
- `Keyword`

### Examples

Add new items to specific kinds:

```lua
opts = {
  kind_additions = {
    Function = { 'DBMS_OUTPUT' },
    Struct = { 'JSON', 'XMLTYPE' },
    Constant = { 'TRUE', 'FALSE' },
  },
}
```

Override kind classification for specific words:

```lua
opts = {
  kind_overrides = {
    SELECT = 'Keyword',
    TRUE = 'Constant',
  },
}
```
