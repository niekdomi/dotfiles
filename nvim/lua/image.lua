local M = {}

local group = vim.api.nvim_create_augroup("image", { clear = true })
local cell_ratio = 2 -- terminal cell height / width
local img ---@type integer? active image id
local buf ---@type integer? terminal buffer running yazi

local function png_size(data)
    if #data < 24 or data:sub(1, 8) ~= "\137PNG\r\n\26\n" then
        return
    end
    local b1, b2, b3, b4, b5, b6, b7, b8 = data:byte(17, 24)
    local w = ((b1 * 256 + b2) * 256 + b3) * 256 + b4
    local h = ((b5 * 256 + b6) * 256 + b7) * 256 + b8
    if w > 0 and h > 0 then
        return w, h
    end
end

local function fit(iw, ih, aw, ah)
    local scale = math.min(aw / iw, ah * cell_ratio / ih)
    return math.max(1, math.floor(iw * scale + 0.5)), math.max(1, math.floor(ih * scale / cell_ratio + 0.5))
end

local function border_offset(win)
    local border = vim.api.nvim_win_get_config(win).border
    if type(border) ~= "table" then
        return 0, 0
    end
    local function edge(i)
        local e = border[i]
        if type(e) == "table" then
            e = e[1]
        end
        return e and e ~= "" and 1 or 0
    end
    return edge(2), edge(8)
end

function M.clear()
    if img then
        vim.ui.img.del(img)
        img = nil
    end
end

function M.detach()
    buf = nil
    M.clear()
end

function M.attach(b)
    buf = b
    vim.api.nvim_create_autocmd("BufWinLeave", { group = group, buffer = b, once = true, callback = M.detach })
end

local function draw(raw)
    local win = buf and vim.fn.bufwinid(buf) or -1
    local ok, ev = pcall(vim.json.decode, raw)
    if win == -1 or not ok or type(ev) ~= "table" or not ev.url then
        return
    end
    if not (ev.w and ev.h and ev.w > 0 and ev.h > 0) then
        return M.clear()
    end

    local read_ok, data = pcall(vim.fn.readblob, ev.url)
    if not read_ok then
        return
    end

    local cols, rows = ev.w, ev.h
    local iw, ih = png_size(data)
    if iw then
        cols, rows = fit(iw, ih, ev.w, ev.h)
    end

    local pos = vim.fn.win_screenpos(win)
    local brow, bcol = border_offset(win)
    local old = img
    local set_ok, id = pcall(vim.ui.img.set, data, {
        row = pos[1] + brow + ev.y,
        col = pos[2] + bcol + ev.x,
        width = cols,
        height = rows,
        zindex = 200,
    })
    img = set_ok and id or nil
    if old then
        vim.ui.img.del(old)
    end
end

vim.api.nvim_create_autocmd("User", {
    group = group,
    pattern = "YaziDDSCustom",
    callback = function(args)
        if args.data.type == "nvim-image" then
            draw(args.data.raw_data)
        end
    end,
})

vim.api.nvim_create_autocmd("User", { group = group, pattern = "YaziDDSHover", callback = M.clear })
vim.api.nvim_create_autocmd({ "TabLeave", "VimResized" }, { group = group, callback = M.clear })

return M
