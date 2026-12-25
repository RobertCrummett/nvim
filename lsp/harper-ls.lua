-- harper-ls saves ignored errors and file dictionaries under a file name that starts with the
-- drive ("C:%Users%..."), which Windows resolves against harper's working directory, whatever
-- fileDictPath/ignoredLintsPath say. Pin that directory so they persist and stay out of repos.
--
-- We can remove this setup if my pull-request is accepted by maintainers.
local state = vim.fn.stdpath("state") .. "/harper-ls"
vim.fn.mkdir(state, "p")

return {
    cmd = { "harper-ls", "--stdio" },
    cmd_cwd = state,
    get_language_id = function(_, ft)
        return ({ lisp = "clojure", scheme = "clojure" })[ft] or ft
    end,
    settings = { ["harper-ls"] = { dialect = "American" } },
}
