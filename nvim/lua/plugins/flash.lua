---@diagnostic disable-next-line: undefined-field (Flash.Commands type omits setup)
require("flash").setup({
    jump = { autojump = false },
    label = { uppercase = false },
    highlight = { backdrop = false },
    modes = { char = { enabled = false } },
    prompt = { enabled = false },
})

vim.api.nvim_set_hl(0, "FlashLabel", { fg = "#e24efc", bold = true })

---@diagnostic disable-next-line: undefined-field
vim.keymap.set({ "n", "x", "o" }, "s", function() require("flash").jump() end, { desc = "Flash" })

vim.keymap.set(
    { "n", "x", "o" },
    "S",
    function() require("flash").treesitter() end, ---@diagnostic disable-line: undefined-field
    { desc = "Flash Treesitter" }
)
