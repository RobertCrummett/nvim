-- MIT Scheme's language server, with scmutils: the native port's mechanics, as built in
-- ~/mit-scheme-windows. It reads the project's .scm files without running them.
return {
    cmd = { vim.fn.expand("~/mit-scheme-windows/build/msvc/bin/mechanics.exe"), "--lsp" },
    filetypes = { "scheme" },
    root_markers = { ".git" },
}
