local is_win = vim.fn.has("win32") == 1

local venv = vim.fs.find(".venv", { upward = true, type = "directory", path = vim.fn.getcwd() })[1]
if venv then
    local bin = venv .. (is_win and "/Scripts" or "/bin")
    vim.env.VIRTUAL_ENV = venv
    vim.env.PATH = bin .. (is_win and ";" or ":") .. vim.env.PATH
    vim.g.python3_host_prog = bin .. (is_win and "/python.exe" or "/python")
end
