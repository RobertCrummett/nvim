-- What makes it understand Neovim's own API is .luarc.json, next to init.lua.
return {
    cmd = { "lua-language-server" },
    filetypes = { "lua" },
    root_markers = { { ".luarc.json", ".luarc.jsonc" }, ".git" },
}
