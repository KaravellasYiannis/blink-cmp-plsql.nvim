local source = {}

local kinds = require('blink.cmp.types').CompletionItemKind
local PlainText = vim.lsp.protocol.InsertTextFormat.PlainText

local kind_map = {
  Keyword = kinds.Keyword,
  Function = kinds.Function,
  Operator = kinds.Operator,
  Constant = kinds.Constant,
  Struct = kinds.Struct,
}

local function build_filetype_lookup(filetypes)
  local lookup = {}
  for _, filetype in ipairs(filetypes) do
    lookup[filetype] = true
  end
  return lookup
end

local function build_items(kind_lists, range)
  local items = {}
  local idx = 1

  local order = { 'Function', 'Struct', 'Constant', 'Operator', 'Keyword' }

  for _, kind_name in ipairs(order) do
    local words = kind_lists[kind_name] or {}
    local kind = kind_map[kind_name]

    for _, word in ipairs(words) do
      local item = {
        label = word,
        kind = kind,
        insertTextFormat = PlainText,
      }

      if range then
        item.textEdit = {
          newText = word,
          range = {
            start = { line = range.start.line, character = range.start.character },
            ['end'] = { line = range['end'].line, character = range['end'].character },
          },
        }
      else
        item.insertText = word
      end

      items[idx] = item
      idx = idx + 1
    end
  end

  return items
end

function source.new(opts, config)
  local self = setmetatable({}, { __index = source })

  opts = vim.tbl_deep_extend('keep', opts or {}, {
    filetypes = { 'plsql', 'sql' },
    keywords = nil,
    additional_keywords = nil,
    kind_additions = nil,
    kind_overrides = nil,
  })

  if opts.filetypes ~= nil then vim.validate('blink-cmp-plsql.opts.filetypes', opts.filetypes, { 'table' }) end
  if opts.keywords ~= nil then vim.validate('blink-cmp-plsql.opts.keywords', opts.keywords, { 'table' }) end
  if opts.additional_keywords ~= nil then
    vim.validate('blink-cmp-plsql.opts.additional_keywords', opts.additional_keywords, { 'table' })
  end
  if opts.kind_additions ~= nil then
    vim.validate('blink-cmp-plsql.opts.kind_additions', opts.kind_additions, { 'table' })
  end
  if opts.kind_overrides ~= nil then
    vim.validate('blink-cmp-plsql.opts.kind_overrides', opts.kind_overrides, { 'table' })
  end

  self.filetype_lookup = build_filetype_lookup(opts.filetypes or {})
  self.opts = opts
  self.config = config
  self.kind_lists = require('blink-cmp-plsql.kinds.common').get(opts)

  return self
end

function source:enabled()
  if not self.filetype_lookup or vim.tbl_isempty(self.filetype_lookup) then return true end
  return self.filetype_lookup[vim.bo.filetype] == true
end

function source:get_completions(context, callback)
  local range = nil

  if context and context.bounds and context.cursor then
    local start_col = (context.bounds.start_col or 1) - 1
    local length = context.bounds.length or 0
    local line = (context.cursor[1] or 1) - 1
    range = {
      start = { line = line, character = start_col },
      ['end'] = { line = line, character = start_col + length },
    }
  end

  local items = build_items(self.kind_lists, range)
  callback({ items = items, is_incomplete_forward = false, is_incomplete_backward = false })
end

return source
