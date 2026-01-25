# blink-cmp-plsql

Simple PL/SQL keyword completion source for blink.cmp, powered by `plsqlLexer.g4`.

## Install

Use your plugin manager to add this repo, then configure blink.cmp:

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
          -- keywords = { 'BEGIN', 'END', 'SELECT' },
          -- additional_keywords = { 'PIPELINED' },
        },
      },
    },
  },
})
```

## Options

- `filetypes`: list of filetypes to enable (default `{ 'plsql', 'sql' }`).
- `keywords`: replace the full keyword list (skips `plsqlLexer.g4`).
- `additional_keywords`: append extra keywords.
- `kind_additions`: add keywords to specific kinds.
- `kind_overrides`: map specific keywords to a kind name.

### Kind names

This source uses these `blink.cmp.types` kinds:

- `Function`
- `Struct` (data types)
- `Constant`
- `Operator`
- `Keyword`

Example overrides:

```lua
kind_additions = {
  Function = { 'DBMS_OUTPUT' },
  Struct = { 'JSON' },
},
kind_overrides = {
  SELECT = 'Keyword',
  TRUE = 'Constant',
}
```
