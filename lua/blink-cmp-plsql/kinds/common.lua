local lexer = require('blink-cmp-plsql.lexer')

local common = {}

local cached = nil

local function to_set(list)
  local set = {}
  for _, value in ipairs(list) do
    set[value] = true
  end
  return set
end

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

local function build_sets(kind_additions)
  local functions = {
    'ABS',
    'ACOS',
    'ADD_MONTHS',
    'APPENDCHILDXML',
    'APPEND_VALUES',
    'ASCII',
    'ASCIISTR',
    'ASIN',
    'ATAN',
    'ATAN2',
    'AVG',
    'BFILENAME',
    'BIN_TO_NUM',
    'BITAND',
    'CUME_DIST',
    'CUME_DISTM',
    'CEIL',
    'CHR',
    'COALESCE',
    'COALESCE_SQ',
    'CONCAT',
    'CONVERT',
    'CORR',
    'CORR_K',
    'CORR_S',
    'COS',
    'COSH',
    'COUNT',
    'COVAR_POP',
    'COVAR_SAMP',
    'DECODE',
    'DENSE_RANK',
    'DENSE_RANKM',
    'DUMP',
    'EXISTSNODE',
    'EXP',
    'EXTRACT',
    'EXTRACTCLOBXML',
    'EXTRACTVALUE',
    'FLOOR',
    'FROM_TZ',
    'GREATEST',
    'HEXTORAW',
    'HEXTOREF',
    'INITCAP',
    'INSTR',
    'INSTR2',
    'INSTR4',
    'INSTRB',
    'INSTRC',
    'LAG',
    'LAG_DIFF',
    'LAG_DIFF_PERCENT',
    'LAST_DAY',
    'LAST_VALUE',
    'LEAD',
    'LEAST',
    'LENGTH',
    'LENGTH2',
    'LENGTH4',
    'LENGTHB',
    'LENGTHC',
    'LISTAGG',
    'LN',
    'LNNVL',
    'LOG',
    'LOWER',
    'LPAD',
    'LRTRIM',
    'LTRIM',
    'MAX',
    'MEDIAN',
    'MIN',
    'MOD',
    'MONTHS_BETWEEN',
    'NANVL',
    'NEW_TIME',
    'NEXT_DAY',
    'NLSSORT',
    'NTH_VALUE',
    'NTILE',
    'NVL',
    'NVL2',
    'POWER',
    'POWERMULTISET',
    'POWERMULTISET_BY_CARDINALITY',
    'RANDOM',
    'RANDOM_LOCAL',
    'RANK',
    'RANKM',
    'RATIO_TO_REPORT',
    'RAWTOHEX',
    'RAWTONHEX',
    'REGEXP_COUNT',
    'REGEXP_INSTR',
    'REGEXP_LIKE',
    'REGEXP_REPLACE',
    'REGEXP_SUBSTR',
    'REPLACE',
    'ROUND',
    'ROW_NUMBER',
    'ROWIDTOCHAR',
    'ROWIDTONCHAR',
    'RPAD',
    'RTRIM',
    'SIGN',
    'SIN',
    'SINH',
    'SOUNDEX',
    'SQRT',
    'STDDEV',
    'STDDEV_POP',
    'STDDEV_SAMP',
    'SUBSTR',
    'SUBSTR2',
    'SUBSTR4',
    'SUBSTRB',
    'SUBSTRC',
    'SUM',
    'SYS_CONNECT_BY_PATH',
    'SYS_CONTEXT',
    'SYS_GUID',
    'SYSDATE',
    'SYSTIMESTAMP',
    'TAN',
    'TANH',
    'TO_BINARY_DOUBLE',
    'TO_BINARY_FLOAT',
    'TO_BLOB',
    'TO_CLOB',
    'TO_DATE',
    'TO_DSINTERVAL',
    'TO_LOB',
    'TO_MULTI_BYTE',
    'TO_NCHAR',
    'TO_NCLOB',
    'TO_NUMBER',
    'TO_SINGLE_BYTE',
    'TO_TIME',
    'TO_TIME_TZ',
    'TO_TIMESTAMP',
    'TO_TIMESTAMP_TZ',
    'TO_YMINTERVAL',
    'TO_CHAR',
    'TRIM',
    'TRUNC',
    'UPPER',
    'VARIANCE',
    'VAR_POP',
    'VAR_SAMP',
    'WIDTH_BUCKET',
    'XMLAGG',
    'XMLATTRIBUTES',
    'XMLCAST',
    'XMLCDATA',
    'XMLCOLATTVAL',
    'XMLCOMMENT',
    'XMLCONCAT',
    'XMLDIFF',
    'XMLELEMENT',
    'XMLEXISTS',
    'XMLEXISTS2',
    'XMLFOREST',
    'XMLINDEX',
    'XMLISNODE',
    'XMLISVALID',
    'XMLNAMESPACES',
    'XMLPARSE',
    'XMLPATCH',
    'XMLPI',
    'XMLQUERY',
    'XMLQUERYVAL',
    'XMLROOT',
    'XMLSERIALIZE',
    'XMLTABLE',
    'XMLTRANSFORM',
    'XMLTRANSFORMBLOB',
  }

  local types = {
    'BFILE',
    'BINARY_DOUBLE',
    'BINARY_FLOAT',
    'BINARY_INTEGER',
    'BLOB',
    'BOOLEAN',
    'CHAR',
    'CHARACTER',
    'CLOB',
    'DATE',
    'DECIMAL',
    'DOUBLE',
    'FLOAT',
    'INT',
    'INTEGER',
    'INTERVAL',
    'LONG',
    'NATIONAL',
    'NCHAR',
    'NCLOB',
    'NUMBER',
    'NUMERIC',
    'NVARCHAR2',
    'PLS_INTEGER',
    'RAW',
    'REAL',
    'SIMPLE_INTEGER',
    'SMALLINT',
    'TIMESTAMP',
    'UROWID',
    'VARCHAR',
    'VARCHAR2',
    'VARRAY',
    'XMLTYPE',
  }

  local operators = {
    'AND',
    'ANY',
    'ALL',
    'BETWEEN',
    'EXISTS',
    'IN',
    'INTERSECT',
    'IS',
    'LIKE',
    'MINUS',
    'NOT',
    'OR',
    'SOME',
    'UNION',
  }

  local constants = {
    'TRUE',
    'FALSE',
    'NULL',
    'NULL_',
  }

  if type(kind_additions) == 'table' then
    functions = merge_additions(functions, normalize_list(kind_additions.Function or {}))
    types = merge_additions(types, normalize_list(kind_additions.Struct or {}))
    operators = merge_additions(operators, normalize_list(kind_additions.Operator or {}))
    constants = merge_additions(constants, normalize_list(kind_additions.Constant or {}))
  end

  return {
    Function = to_set(functions),
    Struct = to_set(types),
    Operator = to_set(operators),
    Constant = to_set(constants),
  }
end

local function build_lists(opts)
  local all = lexer.get_keywords()
  if type(opts) == 'table' then
    if opts.keywords ~= nil then all = normalize_list(opts.keywords) end
    if opts.additional_keywords ~= nil then all = merge_additions(all, normalize_list(opts.additional_keywords)) end
  end

  local sets = build_sets(type(opts) == 'table' and opts.kind_additions or nil)
  local overrides = type(opts) == 'table' and opts.kind_overrides or nil

  local lists = {
    Keyword = {},
    Function = {},
    Operator = {},
    Constant = {},
    Struct = {},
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

function common.get(opts)
  if opts == nil then
    if not cached then cached = build_lists(nil) end
    return cached
  end

  return build_lists(opts)
end

return common
