-- Editor-only workaround for LuaLS 3.18's first-literal overload selection.
-- Normalize key/creator types in the analyzed copy, preserving string checks.
-- The generated creator selector keeps unknown creators on the generic path.
-- Files on disk and Rex's runtime never see this transformation. See docs/design.md.

local function long_finish(text, pos)
  local equals = text:match("^%[(=*)%[", pos)
  if not equals then return nil end
  local _, finish = text:find("]" .. equals .. "]", pos + #equals + 2, true)
  return finish or #text
end

local function tokens(text)
  local out, pos = {}, 1
  if text:sub(1, 2) == "#!" then
    pos = (text:find("\n", 1, true) or #text) + 1
  end
  while pos <= #text do
    local char, finish = text:sub(pos, pos), pos
    if char:match("%s") then
      pos = pos + 1
    elseif text:sub(pos, pos + 1) == "--" then
      finish = long_finish(text, pos + 2)
      pos = finish and finish + 1 or (text:find("\n", pos, true) or #text) + 1
    else
      if char == '"' or char == "'" then
        finish = pos + 1
        while finish <= #text do
          local c = text:sub(finish, finish)
          if c == "\\" then finish = finish + 2
          elseif c == char then break
          else finish = finish + 1 end
        end
      elseif char == "[" then
        finish = long_finish(text, pos) or pos
      elseif char:match("[%a_]") then
        local _, last = text:find("^[%a_][%w_]*", pos)
        finish = last or pos
      end
      out[#out + 1] = { value = text:sub(pos, finish), start = pos, finish = finish }
      pos = finish + 1
    end
  end
  return out
end

function OnSetText(_, text)
  if text:match("^%s*%-%-%-@meta") then return nil end
  local ts, diffs, remotes = tokens(text), {}, {}
  local needs_string, needs_creator = false, false
  local function value(index) return ts[index] and ts[index].value end
  for i = 1, #ts do
    -- Recognize local r = rex.server(...), including later r.block.call(...).
    if value(i) == "=" and value(i + 1) == "rex" and value(i + 2) == "."
      and value(i + 3) == "server" and value(i + 4) == "(" then
      local name = value(i - 1)
      if name and name:match("^[%a_][%w_]*$") then remotes[name] = true end
    end
    local bind = value(i) == "rex" and value(i + 1) == "." and value(i + 2) == "bind"
      and value(i + 3) == "("
    local block = (value(i) == "rex" or remotes[value(i)]) and value(i + 1) == "."
      and value(i + 2) == "block" and value(i + 3) == "."
      and value(i + 4) == "call" and value(i + 5) == "("
    local first = bind and i + 4 or block and i + 6
    -- Also recognize rex.server(...).block.call(...) without a local variable.
    if not first and value(i) == "rex" and value(i + 1) == "."
      and value(i + 2) == "server" and value(i + 3) == "(" then
      local level = 1
      for j = i + 4, #ts do
        if value(j) == "(" then level = level + 1
        elseif value(j) == ")" then level = level - 1 end
        if level == 0 then
          if value(j + 1) == "." and value(j + 2) == "block"
            and value(j + 3) == "." and value(j + 4) == "call" and value(j + 5) == "(" then
            first, block = j + 6, true
          end
          break
        end
      end
    end
    if first and ts[first] then
      local depth = 0
      for j = first, #ts do
        local v = value(j)
        if depth == 0 and (v == ")" or v == "function") then break end
        if depth == 0 and v == "," then
          if j > first then
            if block then needs_creator = true else needs_string = true end
            diffs[#diffs + 1] = { start = ts[first].start, finish = ts[first].start - 1,
              text = block and "__rex_luals_creator.select(" or "__rex_luals_string(" }
            diffs[#diffs + 1] = { start = ts[j - 1].finish + 1, finish = ts[j - 1].finish,
              text = ")" }
          end
          break
        elseif v == "(" or v == "{" or v == "[" then depth = depth + 1
        elseif v == ")" or v == "}" or v == "]" then depth = depth - 1 end
      end
    end
  end
  if #diffs == 0 then return nil end
  local start = text:sub(1, 2) == "#!" and (text:find("\n", 1, true) or #text) + 1 or 1
  local helpers = ""
  if needs_string then helpers = helpers
    .. "---@param value string\n---@return string\nlocal function __rex_luals_string(value) return value end\n" end
  if needs_creator then helpers = helpers
    .. "---@type Rex.Internal.CreatorSelector\nlocal __rex_luals_creator\n" end
  diffs[#diffs + 1] = { start = start, finish = start - 1, text = helpers }
  return diffs
end
