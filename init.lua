vim.opt.expandtab = true
vim.opt.shiftwidth = 4
vim.opt.tabstop = 4

vim.pack.add({
    "https://github.com/guns/vim-sexp",
    "https://github.com/tpope/vim-repeat",
    "https://github.com/tpope/vim-fugitive",
    "https://github.com/jpalardy/vim-slime"
})
-- To remove a plugin, vim.pack.del({ "..." })

vim.g.slime_target = "wezterm"
vim.g.slime_default_config = { pane_direction = "right" }

vim.api.nvim_create_autocmd("FileType", {
    desc = "If vim-sexp is loaded, C-c C-c sends the whole top-level form (its aF), blank lines and all.",
    pattern = { "scheme", "lisp", "clojure" },
    callback = function()
        if vim.g.sexp_loaded then
            vim.keymap.set("n", "<C-c><C-c>", "<Plug>SlimeMotionSendaF", { buffer = true, remap = true })
        end
    end,
})

-- Parsers in stdpath("data")/site/parser, queries in site/queries/<lang>.
vim.treesitter.language.register("commonlisp", "lisp")

vim.api.nvim_create_autocmd("FileType", {
    desc = "Starts treesitter for filetypes with a parser installed; otherwise, silently skips.",
    callback = function() pcall(vim.treesitter.start) end,
})

vim.keymap.set('n', '-', '<Plug>(nvim-dir-up)')

if vim.env.SSH_CONNECTION or vim.env.SSH_CLIENT then
    vim.opt.termguicolors = false
    vim.opt.guicursor = ''
end

-- Diagonstics not visible in buffer; view on demand with
-- <C-w>d (float at cursor) or [d / ]d
vim.diagnostic.config({
    virtual_text = false,
    virtual_lines = false,
    signs = false,
    underline = false,
    update_in_insert = false,
})

vim.lsp.enable({ "tinymist", "cl-lsp", "clangd", "lua_ls" })
