return {
    -- The compiler here is MinGW gcc. Without these two settings clangd assumes MSVC and cannot
    -- find <stdio.h>: --query-driver covers projects with compile_commands.json, and
    -- fallbackFlags covers everything else.
    cmd = { "clangd", "--query-driver=" .. vim.fs.dirname(vim.fn.exepath("gcc")):gsub("\\", "/") .. "/*" },
    init_options = { fallbackFlags = { "--target=x86_64-w64-mingw32" } },
    filetypes = { "c", "cpp" },
    root_markers = { ".clangd", "compile_commands.json", "compile_flags.txt", ".git" },
}
