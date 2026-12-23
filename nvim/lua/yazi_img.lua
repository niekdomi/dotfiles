
local M = {}

local img --- @type integer? active image id
local buf --- @type integer? terminal buffer running yazi
local cell --- @type { w: integer, h: integer }? host terminal cell size in px

local function query_cell()
    pcall(vim.tty.request, "\027[16t", { timeout = 500 }, function(resp)
        local h, w = resp:match("^\027%[6;(%d+);(%d+)t$")
        local wn, hn = tonumber(w), tonumber(h)
        if wn and hn and wn > 0 and hn > 0 then
            cell = { w = math.floor(wn), h = math.floor(hn) }
            return true
        end
    end)
end

--- Image dimensions straight out of the PNG IHDR chunk.
--- @param data string
--- @return integer? w, integer? h
local function png_size(data)
    if data:sub(1, 8) ~= "\137PNG\r\n\26\n" or data:sub(13, 16) ~= "IHDR" then
        return nil, nil
    end
    local a, b, c, d, e, f, g, h = data:byte(17, 24)
    return a * 2 ^ 24 + b * 2 ^ 16 + c * 2 ^ 8 + d, e * 2 ^ 24 + f * 2 ^ 16 + g * 2 ^ 8 + h
end

--- Largest cell box inside {aw}x{ah} that preserves the image's aspect ratio.
--- @return integer cols, integer rows
local function fit(iw, ih, aw, ah)
    local cw = cell and cell.w or 1
    local ch = cell and cell.h or 2
    local scale = math.min(aw * cw / iw, ah * ch / ih)
    if cell then
        scale = math.min(scale, 1) -- never upscale past the image's real size
    end
    local cols = math.min(aw, math.max(1, math.floor(iw * scale / cw + 0.5)))
    local rows = math.min(ah, math.max(1, math.floor(ih * scale / ch + 0.5)))
    return cols, rows
end

--- @param win integer
--- @return integer row_off, integer col_off
local function border_offset(win)
    local b = vim.api.nvim_win_get_config(win).border
    if type(b) ~= "table" then
        return 0, 0 -- "none", or no border at all
    end
    local function edge(i)
        local e = b[i]
        if type(e) == "table" then
            e = e[1]
        end
        return (e ~= nil and e ~= "") and 1 or 0
    end
    return edge(2), edge(8) -- top edge, left edge
end

--- @param b integer terminal buffer, from yazi.nvim's `yazi_opened` hook
function M.attach(b)
    buf = b
    if not cell then
        query_cell()
    end
end

function M.clear()
    if img then
        pcall(vim.ui.img.del, img)
        img = nil
    end
end

function M.detach()
    buf = nil
    M.clear()
end

--- @param raw string json body of the DDS event
local function draw(raw)
    if not (buf and vim.api.nvim_buf_is_valid(buf)) then
        return
    end
    local win = vim.fn.bufwinid(buf)
    if win == -1 then
        return
    end

    local ok, ev = pcall(vim.json.decode, raw)
    if not ok or type(ev) ~= "table" or not ev.url then
        return
    end

    local read_ok, data = pcall(vim.fn.readblob, ev.url)
    if not read_ok then
        return
    end
    ---@cast data string

    if not ev.w or not ev.h or ev.w < 1 or ev.h < 1 then
        M.clear()
        return
    end

    local iw, ih = png_size(data)
    local cols, rows = ev.w, ev.h
    if iw and iw > 0 and ih > 0 then
        cols, rows = fit(iw, ih, ev.w, ev.h)
    end

    local pos = vim.fn.win_screenpos(win)
    local brow, bcol = border_offset(win)
    M.clear()
    local set_ok, id = pcall(vim.ui.img.set, data, {
        row = pos[1] + brow + ev.y,
        col = pos[2] + bcol + ev.x,
        width = cols,
        height = rows,
        zindex = 200,
    })
    img = set_ok and id or nil
end

local group = vim.api.nvim_create_augroup("yazi_img", { clear = true })

vim.api.nvim_create_autocmd("User", {
    group = group,
    pattern = "YaziDDSCustom",
    callback = function(args)
        local ev = args.data
        if type(ev) == "table" and ev.type == "nvim-image" then
            draw(ev.raw_data)
        end
    end,
})

vim.api.nvim_create_autocmd("User", {
    group = group,
    pattern = "YaziDDSHover",
    callback = M.clear,
})

vim.api.nvim_create_autocmd({ "WinClosed", "TabLeave", "VimLeavePre" }, {
    group = group,
    callback = M.clear,
})

vim.api.nvim_create_autocmd("VimResized", {
    group = group,
    callback = function()
        M.clear()
        query_cell()
    end,
})

return M
