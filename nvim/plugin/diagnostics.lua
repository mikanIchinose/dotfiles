-- trouble.nvim の代わり: 組み込みの quickfix に全バッファの diagnostics を出し、開いている間は自動で更新する
local title = "Diagnostics"

local function open_win()
  for _, w in ipairs(vim.fn.getwininfo()) do
    if w.quickfix == 1 and w.loclist == 0 and vim.fn.getqflist({ title = 0 }).title == title then
      return w.winid
    end
  end
end

vim.keymap.set("n", "<Leader>x", function()
  local win = open_win()
  if win then
    vim.api.nvim_win_close(win, false)
  else
    vim.diagnostic.setqflist({ title = title })
  end
end, { desc = "diagnostics 一覧を開閉" })

vim.api.nvim_create_autocmd("DiagnosticChanged", {
  group = vim.api.nvim_create_augroup("diagnostics_qf", {}),
  callback = function()
    if open_win() then
      vim.diagnostic.setqflist({ title = title, open = false })
    end
  end,
})
