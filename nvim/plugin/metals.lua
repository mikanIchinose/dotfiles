-- metals 独自の依頼を nvim の vim.ui で受ける（nvim-metals の必要な部分だけ）

-- vim.ui.* の答えを待つ。LSP の依頼への返事はその場で返す必要があるので、非同期の UI でも待ってから返す
local function ask(fn, ...)
  local done, answer = false, nil
  local args = { ... }
  table.insert(args, function(v) done, answer = true, v end)
  fn(unpack(args))
  vim.wait(10 * 60 * 1000, function() return done end)
  return answer
end

vim.lsp.config("metals", {
  filetypes = { "scala", "sbt" },
  -- metals 1.6.9 はビルドの読み込み後に色付けの更新を頼むところで例外を出し、build-import がエラーになる
  capabilities = { workspace = { semanticTokens = { refreshSupport = false } } },
  init_options = {
    inputBoxProvider = true, -- ないと new-scala-file が名前を聞けずに止まる
    quickPickProvider = true, -- ないと候補の説明が出ない選択肢（showMessageRequest）になる
    executeClientCommandProvider = true,
  },
  handlers = {
    ["metals/inputBox"] = function(_, p)
      local v = ask(vim.ui.input, { prompt = p.prompt .. ": ", default = p.value })
      return v and { value = v } or { cancelled = true }
    end,
    ["metals/quickPick"] = function(_, p)
      local item = ask(vim.ui.select, p.items, {
        prompt = p.placeHolder,
        format_item = function(i) return i.description and (i.label .. "  " .. i.description) or i.label end,
      })
      return item and { itemId = item.id } or { cancelled = true }
    end,
    ["metals/executeClientCommand"] = function(_, p, ctx)
      if p.command == "metals-goto-location" then
        local enc = vim.lsp.get_client_by_id(ctx.client_id).offset_encoding
        vim.lsp.util.show_document(p.arguments[1], enc, { focus = true })
      else
        -- ponytail: 定義へ移動以外（doctor の表示、テスト一覧の更新など）は通知だけ。使うものが出たら足す
        vim.notify("metals: unhandled client command " .. p.command, vim.log.levels.DEBUG)
      end
    end,
  },
})
