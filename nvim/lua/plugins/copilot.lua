local M = {}
local numOfSuggestions

require("copilot").setup({
    panel = { enabled = false },
    filetypes = { ["*"] = true },
    suggestion = {
        auto_trigger = true,
        keymap = {
            accept = "<C-f>",
            accept_word = "<C- >",
            next = "<C-.>",
            prev = "<C-,>",
            dismiss = "<C-x>",
        },
        suggestion_notification = function(virt_text, virt_lines)
            local chunks = vim.list_extend(vim.deepcopy(virt_text), virt_lines[#virt_lines] or {})
            numOfSuggestions = nil

            for _, chunk in ipairs(chunks) do
                numOfSuggestions = numOfSuggestions or chunk[1]:match("^%((%d+/.+)%)$")
            end

            ---@diagnostic disable-next-line: undefined-field
            vim.schedule(require("lualine").refresh)
        end,
    },
})

function M.status()
    if vim.fn.mode():match("^[iR]") and require("copilot.suggestion").is_visible() then
        return "\u{f4b8} " .. (numOfSuggestions or "")
    end
    return ""
end

return M
