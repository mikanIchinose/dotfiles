-- gitsigns.nvim の最低限版: git の index と比べた変更行を signcolumn に出すだけ
local ns = vim.api.nvim_create_namespace("mini_gitsigns")
local base = {} ---@type table<integer, string> bufnr -> index 上の内容

local function render(buf)
  if not vim.api.nvim_buf_is_valid(buf) then return end
  vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  if not base[buf] then return end
  local cur = table.concat(vim.api.nvim_buf_get_lines(buf, 0, -1, false), "\n") .. "\n"
  local function sign(row, text, hl)
    vim.api.nvim_buf_set_extmark(buf, ns, row, 0, { sign_text = text, sign_hl_group = hl, priority = 6 })
  end
  for _, h in ipairs(vim.text.diff(base[buf], cur, { result_type = "indices" })) do
    local _, ca, sb, cb = unpack(h)
    if cb == 0 then
      sign(math.max(sb - 1, 0), sb == 0 and "‾" or "_", "Removed")
    else
      for row = sb - 1, sb + cb - 2 do
        sign(row, "┃", ca == 0 and "Added" or "Changed")
      end
    end
  end
end

local function refresh(buf)
  local path = vim.api.nvim_buf_get_name(buf)
  if vim.bo[buf].buftype ~= "" or path == "" or not vim.uv.fs_stat(path) then return end
  vim.system({ "git", "show", ":./" .. vim.fs.basename(path) }, { cwd = vim.fs.dirname(path), text = true }, function(r)
    vim.schedule(function()
      base[buf] = r.code == 0 and r.stdout or nil -- 管理外・未追跡のファイルは sign なし
      render(buf)
    end)
  end)
end

local group = vim.api.nvim_create_augroup("mini_gitsigns", {})
vim.api.nvim_create_autocmd({ "BufReadPost", "BufWritePost", "BufEnter", "FocusGained" }, {
  group = group,
  callback = function(ev) refresh(ev.buf) end,
})
-- ponytail: 入力ごとに全体を diff している。巨大ファイルで重くなったら debounce を入れる
vim.api.nvim_create_autocmd({ "TextChanged", "TextChangedI" }, {
  group = group,
  callback = function(ev) render(ev.buf) end,
})
vim.api.nvim_create_autocmd("BufWipeout", {
  group = group,
  callback = function(ev) base[ev.buf] = nil end,
})
