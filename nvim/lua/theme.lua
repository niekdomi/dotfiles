local function get_os_appearance()
    local uname = vim.uv.os_uname()
    local os = uname and uname.sysname

    if os == "Linux" then
        local handle =
            io.popen("gsettings get org.gnome.desktop.interface color-scheme 2>/dev/null")
        if not handle then
            return "dark"
        end
        local result = handle:read("*a") or ""
        handle:close()
        return result:find("dark") and "dark" or "light"
    end

    return "dark" -- fallback
end

vim.o.background = get_os_appearance()
