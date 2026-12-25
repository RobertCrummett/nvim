vim.opt.expandtab = true
vim.opt.shiftwidth = 4
vim.opt.tabstop = 4

vim.pack.add({
    "https://github.com/guns/vim-sexp",
    "https://github.com/tpope/vim-repeat",
    "https://github.com/tpope/vim-fugitive",
    "https://github.com/jpalardy/vim-slime",
    "https://github.com/Olical/conjure"
})
-- To remove a plugin, vim.pack.del({ "..." })

vim.g.slime_target = "wezterm"
vim.g.slime_default_config = { pane_direction = "right" }
vim.g["conjure#filetypes"] = { "lisp" } -- Scheme and Clojure stay with vim-slime.

vim.api.nvim_create_user_command("Swank", function()
    local buf, ready = vim.api.nvim_get_current_buf(), vim.fn.tempname()
    local cmd = { "ros", "run", "--eval", "(ql:quickload :swank :silent t)", "--eval",
        '(progn (uiop:symbol-call :swank :create-server :dont-close t) (close (open "'
            .. ready:gsub("\\", "/") .. '" :direction :output)))' }
    if vim.env.WEZTERM_PANE then -- A pane to the right, where vim-slime sends too; focus stays here.
        vim.system(vim.list_extend({ "wezterm", "cli", "split-pane", "--right", "--cwd", vim.fn.getcwd(), "--" }, cmd),
            {}, vim.schedule_wrap(function() vim.system({ "wezterm", "cli", "activate-pane" }) end))
    else
        vim.cmd("botright vnew")
        vim.fn.jobstart(cmd, { term = true })
        vim.cmd("wincmd p")
    end
    local tries = 480 -- 2 minutes: the first run downloads and compiles Swank.
    local function connect()
        if vim.uv.fs_stat(ready) then
            os.remove(ready)
            if vim.api.nvim_buf_is_valid(buf) then
                vim.api.nvim_buf_call(buf, function() vim.cmd("ConjureConnect") end)
            end
        elseif tries > 0 then
            tries = tries - 1
            vim.defer_fn(connect, 250)
        end
    end
    connect()
end, { desc = "Start an SBCL REPL with a Swank server on port 4005, and connect Conjure to it" })

vim.api.nvim_create_autocmd("FileType", {
    desc = "C-c C-c evaluates the whole top-level form: Common Lisp through Conjure; Scheme and"
        .. " Clojure by sending vim-sexp's aF, blank lines and all, to the vim-slime pane.",
    pattern = { "scheme", "lisp", "clojure" },
    callback = function(ev)
        if ev.match == "lisp" then
            vim.keymap.set("n", "<C-c><C-c>", "<Cmd>ConjureEvalRootForm<CR>", { buffer = true })
        elseif vim.g.sexp_loaded then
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

-- Language servers are off: treesitter does the colours. The configs in lsp/ stay; start one for
-- the session with :lsp enable clangd (or lua_ls, tinymist, etc).
vim.lsp.config['*'] = {
    capabilities = {
        textDocument = {
             semanticTokens = { multilineTokenSupport = true }
        }
    },
    root_markers = { '.git' },
}
vim.diagnostic.config({ virtual_lines = true })

-- Scheme's is on wherever the native port is built: it colours nothing. K describes a name,
-- Ctrl-] goes to its definition, grr lists its references.
if vim.fn.executable(vim.lsp.config.mechanics.cmd[1]) == 1 then
    vim.lsp.enable("mechanics")
end
