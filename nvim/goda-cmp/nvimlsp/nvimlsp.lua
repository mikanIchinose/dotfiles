-- nvim 側の半分。nvim が起動済みの LSP クライアントに補完を頼み、結果を Go 側が取りに来るまで持っておく
local M = {}
local reqs = {} -- id -> { client, req, items, done, bufnr }
local last_id = 0

-- 補完を頼んで id を返す（頼めるクライアントがなければ -1）
function M.start(a)
  local client = vim.lsp.get_clients({ bufnr = a.bufnr, method = "textDocument/completion" })[1]
  if not client then return -1 end
  local enc = client.offset_encoding
  local ctx = { triggerKind = 1 }
  -- 単語を打っていない位置で、サーバーが指定した文字の直後なら、その文字で呼ばれたと伝える
  if not a.manual and a.ks == #a.input then
    local ch = a.input:sub(-1)
    if vim.tbl_contains(client.server_capabilities.completionProvider.triggerCharacters or {}, ch) then
      ctx = { triggerKind = 2, triggerCharacter = ch }
    end
  end
  last_id = last_id + 1
  local id = last_id
  reqs[id - 20] = nil -- ponytail: 直近 20 件だけ残す。確定が古い id を指したら追加の編集は諦める
  local r = { client = client, bufnr = a.bufnr }
  reqs[id] = r
  local params = {
    textDocument = { uri = vim.uri_from_bufnr(a.bufnr) },
    position = { line = a.lnum - 1, character = vim.str_utfindex(a.input, enc) },
    context = ctx,
  }
  local _, req = client:request("textDocument/completion", params, function(err, result)
    local items = (not err and result) and (result.items or result) or {}
    for _, it in ipairs(items) do
      -- 置き換えの開始位置をバイト単位にしておく（Go 側は文字コードの単位を知らない）
      local te = it.textEdit
      local range = te and (te.range or te.insert)
      if range and range.start.line == a.lnum - 1 then
        it._start = vim.str_byteindex(a.input, enc, range.start.character, false)
      end
    end
    r.items, r.done = items, true
  end, a.bufnr)
  r.req = req
  return id
end

-- 結果が届いていれば Go 側が使う欄だけ返す。まだなら nil
function M.poll(id)
  local r = reqs[id]
  if not r then return {} end
  if not r.done then return nil end
  return vim.tbl_map(function(it)
    return {
      label = it.label,
      insertText = it.insertText,
      newText = it.textEdit and it.textEdit.newText,
      start = it._start,
      format = it.insertTextFormat,
      kind = it.kind,
      detail = it.detail,
      labelDetail = it.labelDetails and it.labelDetails.detail,
      filterText = it.filterText,
      sortText = it.sortText,
    }
  end, r.items)
end

function M.cancel(id)
  local r = reqs[id]
  if r and not r.done and r.req then r.client:cancel_request(r.req) end
  reqs[id] = nil
end

-- 確定した候補の追加の編集（import の挿入など）を当てる
function M.done(a)
  local r = reqs[a.id]
  local it = r and r.items and r.items[a.idx]
  if not it then return end
  local edits = it.additionalTextEdits
  if not edits and (r.client.server_capabilities.completionProvider or {}).resolveProvider then
    local res = r.client:request_sync("completionItem/resolve", it, 1000, r.bufnr)
    edits = res and res.result and res.result.additionalTextEdits
  end
  if edits and #edits > 0 then
    vim.lsp.util.apply_text_edits(edits, r.bufnr, r.client.offset_encoding)
  end
end

return M
