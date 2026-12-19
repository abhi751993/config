vim.g.mapleader = ","

local o = vim.o
o.hidden = true
o.undofile = true
o.number = true
o.relativenumber = true
o.path = o.path .. "**"
o.tabstop = 4
o.shiftwidth = 4
o.expandtab = true
o.colorcolumn = "120"
o.hlsearch = true
o.incsearch = true
o.showmatch = true
o.scrolloff = 5
o.cursorline = false
o.ignorecase = true
o.smartcase = true
o.wildignore = "*pyc"
o.swapfile = false
o.backup = false
o.writebackup = false
o.autoread = true
o.showcmd = true
o.showmode = true
o.termguicolors = true
o.signcolumn = "yes"
o.updatetime = 300
o.list = true
o.listchars = { tab = "  ", trail = "·" }

vim.api.nvim_create_autocmd({ "BufWinEnter", "OptionSet" }, {
  pattern = { "*", "shiftwidth" },
  callback = function()
    local sw = vim.fn.shiftwidth()
    if vim.bo.buftype == "" and sw > 1 then
      vim.opt_local.listchars:append({ leadmultispace = "▏" .. string.rep(" ", sw - 1) })
    end
  end,
})
o.fillchars = { eob = " " }
o.laststatus = 3

local modes = {
  n = { "NORMAL", "StatusModeN" }, i = { "INSERT", "StatusModeI" }, v = { "VISUAL", "StatusModeV" },
  V = { "V-LINE", "StatusModeV" }, ["\22"] = { "V-BLOCK", "StatusModeV" }, c = { "COMMAND", "StatusModeC" },
  R = { "REPLACE", "StatusModeC" }, t = { "TERMINAL", "StatusModeN" },
}

local function set_status_highlights()
  local function fg(group)
    return vim.api.nvim_get_hl(0, { name = group, link = false }).fg
  end
  local bar = vim.api.nvim_get_hl(0, { name = "StatusLine", link = false }).bg
  local base = vim.api.nvim_get_hl(0, { name = "Normal", link = false }).bg
  for name, group in pairs({ StatusModeN = "Function", StatusModeI = "String", StatusModeV = "Keyword", StatusModeC = "Constant" }) do
    vim.api.nvim_set_hl(0, name, { fg = base, bg = fg(group), bold = true })
  end
  vim.api.nvim_set_hl(0, "StatusBranch", { fg = fg("Keyword"), bg = bar })
  vim.api.nvim_set_hl(0, "StatusLsp", { fg = fg("String"), bg = bar })
  vim.api.nvim_set_hl(0, "StatusDim", { fg = fg("Comment"), bg = bar })
end

function _G.StatusLine()
  local m = modes[vim.fn.mode()] or modes.n
  local branch = vim.b.git_branch and ("  " .. vim.b.git_branch) or ""
  local lsp = #vim.lsp.get_clients({ bufnr = 0 }) > 0 and "  ● LSP" or ""
  return table.concat({
    "%#", m[2], "# ", m[1], " %#StatusLine# %<%f%m%r",
    "%#StatusBranch#", branch, "%#StatusLsp#", lsp,
    "%#StatusLine#%=%#StatusDim#%y  %#StatusLine# %l:%c  %p%% ",
  })
end

o.statusline = "%!v:lua.StatusLine()"

vim.api.nvim_create_autocmd({ "BufEnter", "FocusGained" }, {
  callback = function(ev)
    local dir = vim.fn.expand("%:p:h")
    if dir == "" or vim.bo[ev.buf].buftype ~= "" then
      return
    end
    vim.system({ "git", "-C", dir, "rev-parse", "--abbrev-ref", "HEAD" }, { text = true }, function(res)
      vim.schedule(function()
        if vim.api.nvim_buf_is_valid(ev.buf) then
          vim.b[ev.buf].git_branch = res.code == 0 and vim.trim(res.stdout) or nil
          vim.cmd.redrawstatus()
        end
      end)
    end)
  end,
})

vim.cmd.iabbrev("syso System.out.println")

vim.diagnostic.enable(false)

local map = vim.keymap.set

map("n", "<C-l>", "<cmd>nohlsearch<CR>", { silent = true })

for _, key in ipairs({ "<Up>", "<Down>", "<Left>", "<Right>" }) do
  map({ "n", "v", "o" }, key, "<nop>")
end

map("n", "-", "ddp")
map("n", "_", "kddpk")
map("n", "<F5>", function()
  local search = vim.fn.getreg("/")
  vim.cmd([[silent! %s/\s\+$//e]])
  vim.fn.setreg("/", search)
  vim.cmd.nohlsearch()
end, { silent = true })

map("n", "<leader>n", "<cmd>cnext<CR>")
map("n", "<leader>p", "<cmd>cprevious<CR>")
map("n", "<leader>q", "<cmd>cclose<CR>")
map("n", "<leader>ev", "<cmd>vsplit $MYVIMRC<CR>")
map("n", "<leader>sv", "<cmd>source $MYVIMRC<CR>")
map("n", "<leader>a", "i<CR><Esc>3w")
map("n", "gn", "<cmd>bnext<CR>")
map("n", "gp", "<cmd>bprevious<CR>")
map("n", "gd", "<cmd>bdelete<CR>")

map("n", "<leader>yd", vim.lsp.buf.definition)
map("n", "<leader>yr", function() require("fzf-lua").lsp_references({ jump1 = true }) end)

vim.api.nvim_create_autocmd("FileType", {
  pattern = "python",
  callback = function(ev)
    map("n", "<F9>", function()
      vim.cmd("!python3 " .. vim.fn.shellescape(vim.fn.expand("%")))
    end, { buffer = ev.buf })
  end,
})

vim.api.nvim_create_autocmd("FileType", {
  pattern = "javascript",
  callback = function()
    vim.opt_local.shiftwidth = 2
    vim.opt_local.softtabstop = 2
    vim.opt_local.expandtab = true
  end,
})

vim.api.nvim_create_user_command("Tabcloseright", function(opts)
  local cur = vim.fn.tabpagenr()
  while cur < vim.fn.tabpagenr("$") do
    vim.cmd((cur + 1) .. "tabclose" .. (opts.bang and "!" or ""))
  end
end, { bang = true })

vim.api.nvim_create_user_command("Tabcloseleft", function(opts)
  while vim.fn.tabpagenr() > 1 do
    vim.cmd("1tabclose" .. (opts.bang and "!" or ""))
  end
end, { bang = true })

local function open_in_browser(first_line, last_line)
  local file = vim.fn.expand("%:p")
  local dir = vim.fn.expand("%:p:h")
  local function git(args)
    local res = vim.system(vim.list_extend({ "git", "-C", dir }, args), { text = true }):wait()
    return res.code == 0 and vim.trim(res.stdout) or nil
  end
  local root, branch, remote = git({ "rev-parse", "--show-toplevel" }), git({ "rev-parse", "--abbrev-ref", "HEAD" }), git({ "remote", "get-url", "origin" })
  if not (root and branch and remote) then
    vim.notify("Not in a git repo with an origin remote", vim.log.levels.ERROR)
    return
  end
  local host, repo = remote:match("^[%w_.-]+@([^:]+):(.+)$")
  if not host then
    host, repo = remote:match("^%w+://[^/]*@?([^/]+)/(.+)$")
  end
  if not host then
    vim.notify("Unrecognized remote: " .. remote, vim.log.levels.ERROR)
    return
  end
  repo = repo:gsub("%.git$", "")
  local path = file:sub(#root + 2)
  local url = ("https://%s/%s/blob/%s/%s#L%d"):format(host, repo, branch, path, first_line)
  if last_line ~= first_line then
    url = url .. "-L" .. last_line
  end
  vim.ui.open(url)
end

map("n", "<leader>og", function()
  local line = vim.fn.line(".")
  open_in_browser(line, line)
end, { silent = true })

map("x", "<leader>og", function()
  local a, b = vim.fn.line("v"), vim.fn.line(".")
  open_in_browser(math.min(a, b), math.max(a, b))
end, { silent = true })

vim.api.nvim_create_autocmd("PackChanged", {
  callback = function(ev)
    local name, kind = ev.data.spec.name, ev.data.kind
    if kind ~= "install" and kind ~= "update" then
      return
    end
    if name == "nvim-treesitter" then
      vim.cmd("packadd nvim-treesitter")
      vim.cmd("TSUpdate")
    end
  end,
})

vim.pack.add({
  "https://github.com/ibhagwan/fzf-lua",
  "https://github.com/mfussenegger/nvim-jdtls",
  { src = "https://github.com/nvim-treesitter/nvim-treesitter", version = "main" },
  "https://github.com/sainnhe/everforest",
}, { confirm = false })

vim.g.everforest_background = "medium"
vim.g.everforest_better_performance = 1
vim.cmd.colorscheme("everforest")
set_status_highlights()
vim.api.nvim_create_autocmd("ColorScheme", { callback = set_status_highlights })

local scan_excludes = {
  ".git", "node_modules", "Library", ".Trash", ".cache", ".npm", ".gradle", ".m2", ".cargo", ".rustup",
  ".nvm", ".docker", ".local/share", "<repo_path>", "<repo_path>", "<repo_path>",
  "venv", ".venv", "site-packages", "Applications", ".yarn", ".vim/plugged", ".codex/.tmp", ".chrome-claude",
}

local function read_sync_paths(root)
  local fh = io.open(root .. "/<sync_config_file>.yml")
  if not fh then
    return {}
  end
  local paths, section = {}, nil
  for line in fh:lines() do
    local s = line:gsub("%s+#.*$", "")
    if s:match("%S") and not s:match("^%s*#") then
      local top = s:match("^(%w+):%s*$")
      if top then
        section = top
      elseif section == "projects" then
        local name = s:match("^%s*%-%s*name:%s*(%S+)")
        if name then
          table.insert(paths, name)
        end
      elseif section == "directoriesOrFiles" then
        local name = s:match("^%s*%-%s*(%S+)")
        if name then
          table.insert(paths, name)
        end
      end
    end
  end
  fh:close()
  return paths
end

local fzf = require("fzf-lua")
fzf.setup({ keymap = { builtin = { ["<C-f>"] = "preview-page-down", ["<C-b>"] = "preview-page-up" } }, winopts ={ width = 0.95, preview = { layout = "horizontal", horizontal = "right:40%" } }, files ={ git_icons = false, file_icons = false } })

local hide_tests = false
local test_filter = [[grep -v -E '/src/(test|integrationTest|testFixtures)/|(Test|Tests|IT)\.(java|kt)$|(^|/)test_[^/]*\.py$|_test\.py$']]

local function find_files(cmd, cwd, query)
  local base = cmd
  if vim.uv.fs_stat(cwd .. "/<sync_config_file>.yml") then
    base = "(" .. cmd .. "; echo <sync_config_file>.yml)"
  end
  local full = hide_tests and ("( " .. base .. " ) | " .. test_filter) or base
  fzf.files({
    cmd = full, cwd = cwd, query = query, multiprocess = false, hidden = false, follow = false, no_ignore = false,
    prompt = hide_tests and "Files (no tests)> " or "Files> ",
    actions = {
      ["enter"] = fzf.actions.file_tabedit,
      ["ctrl-o"] = function(_, o)
        hide_tests = not hide_tests
        vim.schedule(function() find_files(cmd, cwd, o.last_query) end)
      end,
    },
  })
end

local function find_in_cwd()
  local globs = {}
  for _, g in ipairs(scan_excludes) do
    table.insert(globs, "--glob " .. vim.fn.shellescape("!" .. g))
  end
  find_files("rg --files --hidden --no-messages " .. table.concat(globs, " "), vim.fn.getcwd())
end

local function project_root(root)
  local f = vim.api.nvim_buf_get_name(0)
  return f:match("^(.*)/src/main/") or f:match("^(.*)/src/test/") or root
end

map("n", "<leader>t", function()
  local root = vim.fs.root(0, ".git")
  if not root then
    find_in_cwd()
    return
  end
  local paths = read_sync_paths(root)
  if #paths == 0 then
    find_files("git ls-files --exclude-standard --cached", project_root(root))
    return
  end
  local quoted = vim.tbl_map(vim.fn.shellescape, paths)
  find_files("git ls-files --exclude-standard --cached -- " .. table.concat(quoted, " "), root)
end)

map("n", "<leader>T", function()
  local root = vim.fs.root(0, ".git")
  if not root then
    find_in_cwd()
    return
  end
  find_files("git ls-files --exclude-standard --cached", root)
end)
map("n", "<leader>b", fzf.buffers)
map("n", "<leader>j", fzf.jumps)

require("nvim-treesitter").install({
  "java", "kotlin", "starlark", "python", "bash", "json", "yaml", "thrift", "proto", "sql",
})

vim.api.nvim_create_autocmd("FileType", {
  pattern = { "java", "kotlin", "bzl", "starlark", "python", "sh", "json", "yaml", "thrift", "proto", "sql" },
  callback = function()
    pcall(vim.treesitter.start)
  end,
})

vim.filetype.add({
  filename = { ["BUILD.bazel"] = "bzl", ["BUILD"] = "bzl", ["WORKSPACE"] = "bzl", ["MODULE.bazel"] = "bzl" },
  extension = { bzl = "bzl", bazel = "bzl" },
})

local function thrift_name_under_cursor()
  local line = vim.api.nvim_get_current_line()
  local col = vim.api.nvim_win_get_cursor(0)[2] + 1
  local s, e = col, col
  while s > 1 and line:sub(s - 1, s - 1):match("[%w_]") do s = s - 1 end
  while e <= #line and line:sub(e, e):match("[%w_]") do e = e + 1 end
  local word = line:sub(s, e - 1)
  if word == "" then return nil end
  if word == "Builder" or word == "builder" or word == "newBuilder" or word == "toBuilder" then
    return line:sub(1, s - 1):match("([%w_]+)%.$")
  end
  return word
end

local function thrift_namespace(path)
  local fh = io.open(path)
  if not fh then return nil end
  for _ = 1, 40 do
    local l = fh:read("*l")
    if not l then break end
    local ns = l:match("^namespace%s+java%s+(%S+)")
    if ns then fh:close() return ns end
  end
  fh:close()
end

local function jump_to(path, lnum, name)
  vim.cmd("normal! m'")
  vim.cmd("edit " .. vim.fn.fnameescape(path))
  local text = vim.api.nvim_buf_get_lines(0, lnum - 1, lnum, false)[1] or ""
  vim.api.nvim_win_set_cursor(0, { lnum, math.max((text:find(name, 1, true) or 1) - 1, 0) })
  vim.cmd("normal! zz")
end

local thrift_kinds = "struct|enum|union|exception|service|typedef|senum"

local function parse_hits(out)
  local hits = {}
  for l in (out or ""):gmatch("[^\n]+") do
    local path, lnum, text = l:match("^(.-):(%d+):(.*)$")
    if path then table.insert(hits, { path = path, lnum = tonumber(lnum), text = text }) end
  end
  return hits
end

local function present_hits(root, hits, name, import_pkg)
  if #hits > 1 and import_pkg then
    local narrowed = vim.tbl_filter(function(h)
      return thrift_namespace(root .. "/" .. h.path) == import_pkg
    end, hits)
    if #narrowed > 0 then hits = narrowed end
  end
  if #hits == 1 then
    jump_to(root .. "/" .. hits[1].path, hits[1].lnum, name)
    return
  end
  local entries = vim.tbl_map(function(h)
    return h.path .. ":" .. h.lnum .. ":1:" .. h.text
  end, hits)
  local fzf = require("fzf-lua")
  fzf.fzf_exec(entries, {
    cwd = root,
    actions = fzf.defaults.actions.files,
    previewer = "builtin",
    prompt = "Definition> ",
  })
end

local function search(cmd, root, on_hits, on_none)
  vim.system(cmd, { cwd = root, text = true }, vim.schedule_wrap(function(res)
    local hits = parse_hits(res.stdout)
    if #hits > 0 then on_hits(hits) else on_none() end
  end))
end

local function function_pattern(name)
  return "^\\s*(?!return\\b|new\\b|throw\\b|else\\b|yield\\b)[\\w@][\\w.<>\\[\\],?@ ]*\\s+" .. name .. "\\s*\\("
    .. "|\\bfun\\s+(?:<[^>]+>\\s+)?(?:[\\w.<>?]+\\.)?" .. name .. "\\s*\\("
    .. "|\\bdef\\s+" .. name .. "\\s*\\("
end

local function goto_definition()
  local name = thrift_name_under_cursor()
  if not name then
    vim.notify("No identifier under cursor")
    return
  end
  local names = { name }
  local base = name:match("^(.+)Builder$")
  if base then table.insert(names, base) end
  local root = vim.fs.root(0, ".git") or vim.fn.getcwd()
  local import_pkg
  for _, l in ipairs(vim.api.nvim_buf_get_lines(0, 0, 200, false)) do
    for _, n in ipairs(names) do
      import_pkg = import_pkg or l:match("^import%s+([%w_.]+)%." .. n .. ";?%s*$")
    end
  end
  local show = function(hits) present_hits(root, hits, name, import_pkg) end

  local function struct_search(on_none)
    if vim.bo.filetype == "thrift" then
      for i, l in ipairs(vim.api.nvim_buf_get_lines(0, 0, -1, false)) do
        local kind, def = l:match("^%s*(%a+)%s+([%w_]+)")
        if kind and thrift_kinds:find("%f[%a]" .. kind .. "%f[%A]") and vim.tbl_contains(names, def) then
          vim.cmd("normal! m'")
          vim.api.nvim_win_set_cursor(0, { i, (l:find(name, 1, true) or 1) - 1 })
          return
        end
      end
    end
    local pattern = "^\\s*(" .. thrift_kinds .. ")\\s+(" .. table.concat(names, "|") .. ")\\b"
    search({ "git", "grep", "-n", "-P", pattern, "--", "*.thrift" }, root, show, on_none)
  end

  local function function_search(on_none)
    local pattern = function_pattern(name)
    local file = vim.api.nvim_buf_get_name(0)
    if file ~= "" then
      local r = vim.system({ "rg", "-n", "--no-heading", "-P", pattern, "--", file }, { text = true }):wait()
      local l = (r.stdout or ""):match("^(%d+):")
      if l then
        vim.cmd("normal! m'")
        local text = vim.api.nvim_buf_get_lines(0, tonumber(l) - 1, tonumber(l), false)[1] or ""
        vim.api.nvim_win_set_cursor(0, { tonumber(l), math.max((text:find(name, 1, true) or 1) - 1, 0) })
        vim.cmd("normal! zz")
        return
      end
    end
    local paths = read_sync_paths(root)
    if #paths == 0 then paths = { project_root(root):sub(#root + 2) } end
    if paths[1] == "" then paths = { "." } end
    local cmd = { "rg", "-n", "--no-heading", "-P", "-g", "*.{java,kt,py,thrift}", pattern, "--" }
    vim.list_extend(cmd, paths)
    search(cmd, root, show, function()
      search({ "git", "grep", "-n", "-P", pattern, "--", "*.thrift" }, root, show, on_none)
    end)
  end

  local function not_found()
    vim.notify("No definition found for " .. name, vim.log.levels.WARN)
  end
  vim.notify("Searching definitions for " .. name .. "…")
  if name:match("^%u") then
    struct_search(function() function_search(not_found) end)
  else
    function_search(function() struct_search(not_found) end)
  end
end

map("n", "<leader>d", goto_definition)

local test_globs = {
  "**/src/test/**", "**/src/integrationTest/**", "**/src/testFixtures/**",
  "**/*Test.java", "**/*Tests.java", "**/*IT.java", "**/*Test.kt", "**/*Tests.kt", "**/*IT.kt",
  "**/test_*.py", "**/*_test.py",
}

local function grep_rg_opts()
  local o = require("fzf-lua.config").globals.grep.rg_opts
  if not hide_tests then return o end
  local extra = {}
  for _, g in ipairs(test_globs) do
    table.insert(extra, "--glob " .. vim.fn.shellescape("!" .. g))
  end
  return (o:gsub(" %-e$", "")) .. " " .. table.concat(extra, " ") .. " -e"
end

local function grep_prompt(base)
  return hide_tests and (base .. " (no tests)> ") or (base .. "> ")
end

local function live_grep_scoped(cwd, paths, query)
  require("fzf-lua").live_grep({
    cwd = cwd, search_paths = paths, search = query,
    rg_opts = grep_rg_opts(), prompt = grep_prompt("Rg"),
    actions = {
      ["ctrl-o"] = function(_, o)
        hide_tests = not hide_tests
        vim.schedule(function() live_grep_scoped(cwd, paths, o.last_query) end)
      end,
    },
  })
end

local function grep_whole_repo(root, search, query)
  require("fzf-lua").grep({
    cwd = root, search = search, query = query,
    rg_opts = grep_rg_opts(), prompt = grep_prompt("Grep"),
    actions = {
      ["ctrl-o"] = function(_, o)
        hide_tests = not hide_tests
        vim.schedule(function() grep_whole_repo(root, search, o.last_query) end)
      end,
    },
  })
end

map("n", "<leader>f", function()
  local root = vim.fs.root(0, ".git")
  if not root then
    live_grep_scoped(vim.fn.getcwd(), nil)
    return
  end
  local paths = read_sync_paths(root)
  if #paths == 0 then
    paths = { project_root(root):sub(#root + 2) }
    if paths[1] == "" then paths = nil end
  end
  live_grep_scoped(root, paths)
end)

map("n", "<leader>F", function()
  local root = vim.fs.root(0, ".git") or vim.fn.getcwd()
  vim.ui.input({ prompt = "Grep whole repo: " }, function(q)
    if q and q ~= "" then
      vim.notify("Searching whole repo…")
      grep_whole_repo(root, q)
    end
  end)
end)
