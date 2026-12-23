local ns = vim.api.nvim_create_namespace("whitespace")
local block = vim.keycode("<C-v>")
---@class SelectionInfo
---@field mode string
---@field top integer
---@field bot integer
---@field first integer
---@field last integer
---@field left integer
---@field right number

local sel ---@type SelectionInfo?

-- catppuccin's `Whitespace` fg equals the `Visual` bg, so it can't be used here
vim.api.nvim_set_hl(0, "SelectionWhitespace", { link = "NonText", default = true })

---@return SelectionInfo?
local function get_selection()
    local mode = vim.fn.mode()
    if mode ~= "v" and mode ~= "V" and mode ~= block then
        return
    end

    local a, b = vim.fn.getpos("v"), vim.fn.getpos(".")
    local va = vim.fn.virtcol(vim.list_slice(a, 2), true) --[[@as [integer, integer] ]]
    local vb = vim.fn.virtcol(vim.list_slice(b, 2), true) --[[@as [integer, integer] ]]
    if a[2] > b[2] or (a[2] == b[2] and a[3] > b[3]) then
        a, b = b, a
    end

    return {
        mode = mode,
        top = a[2],
        bot = b[2],
        first = a[3],
        last = b[3],
        left = math.min(va[1], vb[1]),
        right = vim.fn.winsaveview().curswant >= vim.v.maxcol and math.huge or math.max(va[2], vb[2]),
    }
end

vim.api.nvim_set_decoration_provider(ns, {
    on_win = function(_, win)
        sel = win == vim.api.nvim_get_current_win() and get_selection() or nil
        return sel ~= nil
    end,

    on_line = function(_, _, buf, row)
        local lnum = row + 1
        if not sel or lnum < sel.top or lnum > sel.bot then
            return
        end

        local line = vim.api.nvim_buf_get_lines(buf, row, row + 1, false)[1]
        if not line then
            return
        end
        local from = sel.mode == "v" and lnum == sel.top and sel.first or 1
        local to = sel.mode == "v" and lnum == sel.bot and sel.last or math.huge

        for col in line:gmatch("()[ \t]") do
            ---@cast col integer
            if col > to then
                break
            end

            local show = col >= from
            if show and sel.mode == block then
                local vcol = vim.fn.virtcol({ lnum, col }, true)
                if vcol[1] > sel.right then
                    break
                end
                show = vcol[2] >= sel.left
            end

            if show then
                vim.api.nvim_buf_set_extmark(buf, ns, row, col - 1, {
                    virt_text = { { line:byte(col) == 9 and "→" or "·", "SelectionWhitespace" } },
                    virt_text_pos = "overlay",
                    hl_mode = "combine",
                    ephemeral = true,
                })
            end
        end
    end,
})
