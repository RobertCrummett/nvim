-- The compiler to assume where there is no compile_commands.json: MSVC if Neovim was started from
-- a shell where Import-VSBuildEnv has run (vcvars sets this variable), otherwise MinGW gcc.
local msvc = { x86 = "i686-pc-windows-msvc", x64 = "x86_64-pc-windows-msvc" }
local target = msvc[vim.env.VSCMD_ARG_TGT_ARCH] or "x86_64-w64-mingw32"

return {
    -- --query-driver lets clangd ask gcc where its headers are, for projects that are built with it.
    cmd = { "clangd", "--query-driver=" .. vim.fs.dirname(vim.fn.exepath("gcc")):gsub("\\", "/") .. "/*" },
    init_options = { fallbackFlags = { "--target=" .. target } },
    filetypes = { "c", "cpp" },
    root_markers = { ".clangd", "compile_commands.json", "compile_flags.txt", ".git" },
}
