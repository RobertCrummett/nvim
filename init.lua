vim.opt.expandtab = true
vim.opt.shiftwidth = 4
vim.opt.tabstop = 4

vim.pack.add({
    "https://github.com/guns/vim-sexp",
    "https://github.com/tpope/vim-repeat",
    "https://github.com/nvim-treesitter/nvim-treesitter"
})

require('nvim-treesitter').install({ 'commonlisp' })

vim.keymap.set('n', '-', '<Plug>(nvim-dir-up)')

if vim.env.SSH_CONNECTION or vim.env.SSH_CLIENT then
    vim.opt.termguicolors = false
    vim.opt.guicursor = ''
end

-- vim.lsp.config['*'] = {
--     capabilities = { textDocument = { semanticTokens = { multilineTokenSupport = true } } },
--     root_markers = { '.git' },
-- }
--
-- local function on_jump(diagnostic, bufnr)
--     if not diagnostic then return end
--
--     vim.diagnostic.show(
--         diagnostic.namespace,
--         bufnr,
--         { diagnostic },
--         { virtual_lines = { current_line = true }, virtual_text = false }
--     )
-- end
--
-- vim.keymap.set('n', 'gK', function()
--     local new_config = not vim.diagnostic.config().virtual_lines
--     vim.diagnostic.config({ virtual_lines = new_config })
-- end, { desc = 'Toggle diagnostic virtual_lines' })
--
-- vim.diagnostic.config({ virtual_lines = false, jump = { on_jump = on_jump } })
--
-- vim.lsp.config['harper_ls'] = {
--     cmd = { 'harper-ls', '--stdio' },
--     filetypes = { 'markdown', 'tex', 'typst', 'gitcommit' },
--     root_markers = { '.harper-dictionary.txt' },
-- }
--
-- vim.lsp.config['typst_ls'] = {
--     cmd = { 'tinymist' },
--     filetypes = { 'typst' },
-- }
--
-- vim.lsp.enable('harper_ls')
-- vim.lsp.enable('typst_ls')
