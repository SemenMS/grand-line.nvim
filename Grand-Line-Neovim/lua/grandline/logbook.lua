local M = {}
local uv = vim.uv
local state = vim.fn.stdpath("state") .. "/grand-line"

function M.recent(limit)
  local files = {}
  for _, file in ipairs(vim.v.oldfiles) do
    if vim.fn.filereadable(file) == 1 then
      files[#files + 1] = { label = vim.fn.fnamemodify(file, ":~:."), path = file }
      if limit and #files >= limit then break end
    end
  end
  return files
end

function M.root(path)
  return vim.fs.root(path, { ".git", "Cargo.toml", "package.json", "pyproject.toml", "go.mod", "Makefile" })
end

local function mark(path)
  if path == vim.fn.expand("~") or path == "/" then return end
  vim.fn.mkdir(state .. "/islands", "p", 448)
  local name = state .. "/islands/" .. vim.fn.sha256(path)
  local temp = name .. "." .. vim.fn.getpid() .. ".tmp"
  local fd = uv.fs_open(temp, "w", 384)
  if not fd then return end
  local count = uv.fs_write(fd, path, 0)
  uv.fs_close(fd)
  if count == #path then uv.fs_rename(temp, name) end
  uv.fs_unlink(temp)
end

function M.projects(limit)
  local entries, seen = {}, {}
  local function add(path)
    if path and not seen[path] and vim.fn.isdirectory(path) == 1 then
      seen[path] = true
      entries[#entries + 1] = { label = vim.fn.fnamemodify(path, ":~"), path = path }
    end
  end

  local marks = {}
  local dir = state .. "/islands"
  local scan = uv.fs_scandir(dir)
  if scan then
    while true do
      local item = uv.fs_scandir_next(scan)
      if not item then break end
      local file = dir .. "/" .. item
      local stat = uv.fs_stat(file)
      if #item == 64 and stat and stat.type == "file" then marks[#marks + 1] = { file, stat.mtime.sec, stat.mtime.nsec } end
    end
  end
  table.sort(marks, function(a, b)
    if a[2] ~= b[2] then return a[2] > b[2] end
    return a[3] > b[3]
  end)
  for _, item in ipairs(marks) do
    local file = io.open(item[1], "rb")
    if file then
      add(file:read("*a"))
      file:close()
    end
    if limit and #entries >= limit then return entries end
  end
  local cwd = vim.fn.getcwd()
  add(M.root(cwd) or (cwd ~= vim.fn.expand("~") and cwd or nil))
  if limit and #entries >= limit then return entries end
  for _, item in ipairs(M.recent(45)) do
    add(M.root(item.path))
    if limit and #entries >= limit then break end
  end
  return entries
end

function M.island(path)
  vim.api.nvim_set_current_dir(path)
  mark(path)
  require("grandline.picker").files(path)
end

local function session()
  return state .. "/sessions/" .. vim.fn.sha256(vim.fn.getcwd(-1, -1)) .. ".vim"
end

function M.save(quiet)
  local has_file = false
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    local b = vim.api.nvim_win_get_buf(win)
    if vim.bo[b].buftype == "" and vim.fn.filereadable(vim.api.nvim_buf_get_name(b)) == 1 then
      has_file = true
      break
    end
  end
  if not has_file then
    if not quiet then vim.notify("Eternal Pose · Open a file before saving the session") end
    return
  end
  local path = session()
  local temp = path .. "." .. vim.fn.getpid()
  local previous_session = vim.v.this_session
  local options = vim.o.sessionoptions
  vim.fn.mkdir(vim.fs.dirname(path), "p", 448)
  vim.o.sessionoptions = "buffers,curdir,folds,help,tabpages,winsize"
  local ok, err = pcall(vim.cmd.mksession, { args = { temp }, bang = true, mods = { silent = true } })
  vim.o.sessionoptions = options
  vim.v.this_session = previous_session
  if ok then ok, err = uv.fs_rename(temp, path) end
  uv.fs_unlink(temp)
  if not ok then
    vim.notify("Eternal Pose · " .. tostring(err), vim.log.levels.ERROR)
  elseif not quiet then
    vim.notify("Eternal Pose · Session saved")
  end
end

function M.restore()
  local path = session()
  if vim.fn.filereadable(path) == 0 then
    vim.notify("Eternal Pose · No saved session for " .. vim.fn.getcwd(-1, -1), vim.log.levels.WARN)
    return
  end
  for _, b in ipairs(vim.api.nvim_list_bufs()) do
    if vim.bo[b].modified then
      vim.notify("Eternal Pose · Save modified buffers before restoring", vim.log.levels.WARN)
      return
    end
  end
  vim.cmd.source({ args = { path } })
end

function M.setup(group)
  vim.api.nvim_create_autocmd("BufReadPost", {
    group = group,
    callback = function(ev)
      local path = M.root(ev.file)
      if path then mark(path) end
    end,
  })
  vim.api.nvim_create_autocmd("VimLeavePre", {
    group = group,
    callback = function()
      if #vim.api.nvim_list_uis() > 0 then M.save(true) end
    end,
  })
end

return M
