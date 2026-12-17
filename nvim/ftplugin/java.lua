local file = vim.api.nvim_buf_get_name(0)
local root = file:match("^(.*)/src/main/") or file:match("^(.*)/src/test/") or vim.fs.root(0, { ".git" })
if not root then
  return
end

local candidates = {
  vim.fn.expand("~/.local/jdk-25/bin/java"),
  "/opt/homebrew/opt/openjdk/libexec/openjdk.jdk/Contents/Home/bin/java",
}
if vim.env.JDTLS_JAVA then
  table.insert(candidates, 1, vim.env.JDTLS_JAVA)
end

local java
for _, candidate in ipairs(candidates) do
  if vim.fn.executable(candidate) == 1 then
    java = candidate
    break
  end
end
if not java then
  return
end

local jdtls = vim.fn.expand("~/.local/bin/jdtls")
if vim.fn.executable(jdtls) == 0 then
  jdtls = "jdtls"
end

local data = vim.fn.stdpath("cache") .. "/jdtls/" .. vim.fn.sha256(root):sub(1, 12)

local source_paths = {}
for _, p in ipairs({ "src/main/java", "src/test/java", "src/integration/java", "src/testFixtures/java" }) do
  if vim.uv.fs_stat(root .. "/" .. p) then
    table.insert(source_paths, p)
  end
end

local settings = {
  java = {
    project = { sourcePaths = source_paths },
    import = { gradle = { enabled = false }, maven = { enabled = false } },
    autobuild = { enabled = false },
  },
}

require("jdtls").start_or_attach({
  name = "jdtls",
  cmd = { jdtls, "--java-executable", java, "--jvm-arg=-Xmx2g", "-data", data },
  root_dir = root,
  init_options = { settings = settings },
  settings = settings,
})
