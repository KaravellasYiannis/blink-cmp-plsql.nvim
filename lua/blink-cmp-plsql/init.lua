local source = {}

local kinds = require('blink.cmp.types').CompletionItemKind
local PlainText = vim.lsp.protocol.InsertTextFormat.PlainText

local kind_map = {
  Keyword = kinds.Keyword,
  Function = kinds.Function,
  Operator = kinds.Operator,
  Constant = kinds.Constant,
  Struct = kinds.Struct,
  Event = kinds.Event,
}

local cached_kind_lists = nil

local base_keywords = require('blink-cmp-plsql.kinds.keyword')
local base_functions = require('blink-cmp-plsql.kinds.function')
local base_structs = require('blink-cmp-plsql.kinds.struct')
local base_operators = require('blink-cmp-plsql.kinds.operator')
local base_constants = require('blink-cmp-plsql.kinds.constant')
local base_events = require('blink-cmp-plsql.kinds.event')

local function normalize_list(list)
  local out = {}
  local seen = {}

  for _, item in ipairs(list) do
    if type(item) == 'string' then
      local trimmed = item:gsub('^%s+', ''):gsub('%s+$', '')
      if trimmed ~= '' and not seen[trimmed] then
        seen[trimmed] = true
        table.insert(out, trimmed)
      end
    end
  end

  return out
end

local function merge_additions(all, additions)
  if type(additions) ~= 'table' then return all end

  local seen = {}
  for _, word in ipairs(all) do
    seen[word] = true
  end

  for _, word in ipairs(additions) do
    if not seen[word] then
      seen[word] = true
      table.insert(all, word)
    end
  end

  return all
end

local function to_set(list)
  local set = {}
  for _, value in ipairs(list) do
    set[value] = true
  end
  return set
end

local function copy_list(list)
  local out = {}
  for idx, value in ipairs(list) do
    out[idx] = value
  end
  return out
end

local function build_sets(kind_additions)
  local functions = copy_list(base_functions)
  local types = copy_list(base_structs)
  local operators = copy_list(base_operators)
  local constants = copy_list(base_constants)
  local events = copy_list(base_events)

  if type(kind_additions) == 'table' then
    functions = merge_additions(functions, normalize_list(kind_additions.Function or {}))
    types = merge_additions(types, normalize_list(kind_additions.Struct or {}))
    operators = merge_additions(operators, normalize_list(kind_additions.Operator or {}))
    constants = merge_additions(constants, normalize_list(kind_additions.Constant or {}))
    events = merge_additions(events, normalize_list(kind_additions.Event or {}))
  end

  return {
    Function = to_set(functions),
    Struct = to_set(types),
    Operator = to_set(operators),
    Constant = to_set(constants),
    Event = to_set(events),
  }
end

local function build_lists(opts)
  local all = {}
  local function append_list(list)
    for _, value in ipairs(list) do
      table.insert(all, value)
    end
  end

  append_list(base_keywords)
  append_list(base_functions)
  append_list(base_structs)
  append_list(base_operators)
  append_list(base_constants)
  append_list(base_events)

  local sets = build_sets(type(opts) == 'table' and opts.kind_additions or nil)
  local overrides = type(opts) == 'table' and opts.kind_overrides or nil

  local lists = {
    Keyword = {},
    Function = {},
    Operator = {},
    Constant = {},
    Struct = {},
    Event = {},
  }

  local seen = {}
  for _, word in ipairs(all) do
    if not seen[word] then
      seen[word] = true
      local kind = nil

      if overrides and overrides[word] then
        kind = overrides[word]
      elseif sets.Constant[word] then
        kind = 'Constant'
      elseif sets.Operator[word] then
        kind = 'Operator'
      elseif sets.Event[word] then
        kind = 'Event'
      elseif sets.Struct[word] then
        kind = 'Struct'
      elseif sets.Function[word] then
        kind = 'Function'
      else
        kind = 'Keyword'
      end

      if lists[kind] then
        table.insert(lists[kind], word)
      else
        table.insert(lists.Keyword, word)
      end
    end
  end

  return lists
end

local function get_kind_lists(opts)
  if opts == nil then
    if not cached_kind_lists then cached_kind_lists = build_lists(nil) end
    return cached_kind_lists
  end

  return build_lists(opts)
end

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

  local order = { 'Constant', 'Struct', 'Operator', 'Event', 'Function', 'Keyword' }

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
    kind_additions = nil,
    kind_overrides = nil,
  })

  if opts.filetypes ~= nil then vim.validate('blink-cmp-plsql.opts.filetypes', opts.filetypes, { 'table' }) end
  if opts.kind_additions ~= nil then
    vim.validate('blink-cmp-plsql.opts.kind_additions', opts.kind_additions, { 'table' })
  end
  if opts.kind_overrides ~= nil then
    vim.validate('blink-cmp-plsql.opts.kind_overrides', opts.kind_overrides, { 'table' })
  end

  self.filetype_lookup = build_filetype_lookup(opts.filetypes or {})
  self.opts = opts
  self.config = config
  self.kind_lists = get_kind_lists(opts)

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
