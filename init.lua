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
vim.g["conjure#filetypes"] = { "lisp", "scheme" } -- Clojure stays with vim-slime.
vim.g["conjure#client#scheme#stdio#command"] =
    vim.fn.expand("~/mit-scheme-windows/build/msvc/bin/mechanics.exe")

-- Conjure with MIT Scheme on Windows, from ~/mit-scheme-windows/src/package-README.txt: waits for
-- Scheme to start, finds replies however they are split, loads files (\ef), and interrupts (\ei)
-- without ending Scheme.
package.preload["conjure.remote.stdio"] = function(name)
  package.preload[name], package.loaded[name] = nil, nil
  local stdio = require(name)
  local start = stdio.start
  local prompt = "\n%d+ [%]e][=r]r?o?r?> "
  -- The replies in TEXT, each ended by a prompt, and what follows the last.
  local function replies(text)
    local found, from = {}, 2
    text = "\n" .. text
    while true do
      local a, b = text:find(prompt, from - 1)
      if not a then return found, text:sub(from) end
      table.insert(found, text:sub(from, a - 1))
      from = b + 1
    end
  end
  -- How Conjure shows a reply: its last line can be the value.
  local function lines_of(text, fresh)
    if fresh then text = text:gsub("^%s+", "") end
    text = text:gsub("%s+$", "")
    if text == "" then return {} end
    local lines = vim.split(text, "\n", {plain = true})
    for i, line in ipairs(lines) do
      lines[i] = i == #lines and line:match("^;Value: (.*)")
                 or "; (out) " .. line
    end
    return lines
  end
  stdio.start = function(opts)
    local cmd = type(opts.cmd) == "table" and opts.cmd[1] or opts.cmd or ""
    if not (cmd:find("mit%-scheme") or cmd:find("mechanics")) then
      return start(opts)
    end
    local repl, held, fresh, log = nil, "", true, require("conjure.log")
    local function next_eval()     -- as the transport does at a prompt it saw
      repl.current = table.remove(repl.queue, 1)
      if repl.current then repl["immediate-send"](repl.current.code) end
    end
    opts["await-initial-prompt?"] = true
    -- Between evaluations, a line goes out as soon as it cannot be the
    -- value or a prompt; the rest when the prompt has come.
    opts["on-stray-output"] = function(msg)
      local found
      found, held = replies(held .. (msg.out or msg.err or ""))
      for _, reply in ipairs(found) do
        log.append(lines_of(reply, fresh))
        fresh = true
      end
      if #found > 0 and held == "" and not msg["done?"] and repl.current
         and not repl.current.cb then
        next_eval()
      end
      local partial = held:match("[^\n]*$")
      local complete = held:sub(1, #held - #partial)
      local cut = #complete
      if not partial:find("%S")
         or partial:find("^%d+ ?[%]e]?[=r]?r?o?r?>?$") then
        local last = complete:match("()[^\n]*%S[^\n]*\n%s*$")
        cut = not last and 0
              or complete:find("^;Value: ", last) and last - 1
              or complete:find("\n", last)
      end
      local out = held:sub(1, cut)
      if fresh then out = out:gsub("^%s+", "") end
      if out ~= "" then
        local lines = vim.split(out:sub(1, -2), "\n", {plain = true})
        log.append(vim.tbl_map(function(l) return "; (out) " .. l end, lines))
        fresh = false
      end
      held = held:sub(cut + 1)
    end
    repl = start(opts)
    if not repl then return repl end
    -- An evaluation's reply ends at a prompt, wherever the reads split it.
    local send = repl.send
    repl.send = function(code, cb, o)
      if not (o and o["batch?"]) then return send(code, cb, o) end
      local msgs, text = {}, ""
      return send(code, function(msg)
        table.insert(msgs, msg)
        text = text .. (msg.out or msg.err or "")
        if msg["done?"] or text:find("[%]e][=r]r?o?r?> $") then
          cb(msgs)
          if not msg["done?"] then next_eval() end
        end
      end, {})
    end
    local client = package.loaded["conjure.client.scheme.stdio"]
    if client and not client.mit then
      client.mit = true
      client["format-msg"] = function(msg)
        local found, rest = replies(msg.out or "")
        table.insert(found, rest)
        local lines = {}
        for _, reply in ipairs(found) do
          vim.list_extend(lines, lines_of(reply, true))
        end
        return lines
      end
      client["eval-file"] = function(o)
        local path = o["file-path"]:gsub('[\\"]', "\\%0")
        local code = '(load "' .. path .. '")'
        client["eval-str"](vim.tbl_extend("force", o, {code = code}))
      end
    end
    if vim.fn.has("win32") == 1 then
      repl["send-signal"] = function() repl["immediate-send"]("\3\n") end
    end
    return repl
  end
  return stdio
end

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
    desc = "C-c C-c evaluates the whole top-level form: Common Lisp and Scheme through Conjure;"
        .. " Clojure by sending vim-sexp's aF, blank lines and all, to the vim-slime pane.",
    pattern = { "scheme", "lisp", "clojure" },
    callback = function(ev)
        if ev.match == "lisp" or ev.match == "scheme" then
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

-- Language servers are off, but for mechanics (Scheme): treesitter does the colours. The configs in
-- lsp/ stay; start one for the session with :lsp enable clangd (or lua_ls, tinymist, etc).
vim.lsp.config['*'] = {
    capabilities = {
        textDocument = {
             semanticTokens = { multilineTokenSupport = true }
        }
    },
    root_markers = { '.git' },
}
vim.lsp.enable("mechanics")
vim.diagnostic.config({ virtual_lines = true })
