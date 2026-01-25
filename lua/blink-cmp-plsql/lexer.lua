local lexer = {}

local cached_keywords = nil

local function find_lexer_path()
  local matches = vim.api.nvim_get_runtime_file('plsqlLexer.g4', false)
  if matches and #matches > 0 then return matches[1] end
  return nil
end

local function normalize_word(word)
  if type(word) ~= 'string' then return nil end
  local trimmed = word:gsub('^%s+', ''):gsub('%s+$', '')
  if trimmed == '' then return nil end
  return trimmed
end

function lexer.get_keywords()
  if cached_keywords then return cached_keywords end

  local path = find_lexer_path()
  if not path then
    cached_keywords = {}
    return cached_keywords
  end

  local lines = vim.fn.readfile(path)
  local seen = {}
  local keywords = {}

  for _, line in ipairs(lines) do
    local word = normalize_word(line)
    if word and not seen[word] then
      seen[word] = true
      table.insert(keywords, word)
    end
  end

  cached_keywords = keywords
  return cached_keywords
end

return lexer
