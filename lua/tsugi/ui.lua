local M = {}

local ns = vim.api.nvim_create_namespace "tsugi"
vim.api.nvim_set_hl(0, "TsugiGhost", { link = "Comment", default = true })

local function expand(s, buf)
  local ts = vim.bo[buf].tabstop
  return (s:gsub("\t", string.rep(" ", ts)))
end

---@param buf integer
---@param row integer 1-based
---@param col integer 0-based
---@param pieces string[] piece i is drawn i - 1 bytes after col, so each later one sits behind one more closer
function M.show(buf, row, col, pieces)
  vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  for i, piece in ipairs(pieces) do
    if piece ~= "" then
      local lines = vim.split(piece, "\n", { plain = true })
      local virt_lines = {}
      for l = 2, #lines do
        virt_lines[#virt_lines + 1] = { { expand(lines[l], buf), "TsugiGhost" } }
      end
      vim.api.nvim_buf_set_extmark(buf, ns, row - 1, col + i - 1, {
        virt_text = { { expand(lines[1], buf), "TsugiGhost" } },
        virt_text_pos = "inline",
        virt_lines = #virt_lines > 0 and virt_lines or nil,
        hl_mode = "combine",
      })
    end
  end
end

---@param buf? integer
function M.clear(buf)
  if buf and vim.api.nvim_buf_is_valid(buf) then
    vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
  end
end

M.ns = ns

return M
