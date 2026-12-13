local M = {}
local uv = vim.uv
local directory = vim.fs.abspath(vim.env.GRAND_LINE_MANGA_DIR or "~/Pictures/Grand Line Manga")
local luffy = { character = "Monkey D. Luffy", crew = "Straw Hat Pirates", bounty = "3,000,000,000" }
local curated = {
  ["cover.png"] = {
    { title = "Dawn on the Grand Line", crop = "936x616+455+74" },
    vim.tbl_extend("force", luffy, { title = "The Captain at Sea", crop = "448x410+535+74", poster = true }),
    { title = "Going Merry", crop = "532x198+456+487" },
    { title = "Log Pose", crop = "390x198+994+487" },
  },
  ["editor.png"] = {
    vim.tbl_extend("force", luffy, { title = "Straw Hat Luffy", crop = "402x597+1085+93", portrait = true }),
  },
  -- project.png repeats the same portrait at a lower resolution.
  ["project.png"] = {},
}
-- Original fan illustrations bundled with the portable profile.
local bundled = {
  {
    title = "Dawn on the Grand Line",
    path = vim.fs.joinpath(vim.fn.stdpath("config"), "assets", "manga-cover.png"),
  },
  {
    title = "Going Merry",
    path = vim.fs.joinpath(vim.fn.stdpath("config"), "assets", "going-merry.png"),
  },
  {
    title = "Log Pose",
    path = vim.fs.joinpath(vim.fn.stdpath("config"), "assets", "log-pose.png"),
  },
  vim.tbl_extend("force", luffy, {
    title = "Straw Hat Luffy",
    path = vim.fs.joinpath(vim.fn.stdpath("config"), "assets", "manga-portrait.png"),
    portrait = true,
  }),
}

local function bundled_art()
  return vim.tbl_filter(function(item) return uv.fs_stat(item.path) ~= nil end, bundled)
end

-- Kitty Graphics Protocol row/column coordinates for Unicode placeholders.
local diacritics = {
  0x305, 0x30d, 0x30e, 0x310, 0x312, 0x33d, 0x33e, 0x33f,
  0x346, 0x34a, 0x34b, 0x34c, 0x350, 0x351, 0x352, 0x357,
  0x35b, 0x363, 0x364, 0x365, 0x366, 0x367, 0x368, 0x369,
  0x36a, 0x36b, 0x36c, 0x36d, 0x36e, 0x36f, 0x483, 0x484,
  0x485, 0x486, 0x487, 0x592, 0x593, 0x594, 0x597, 0x598,
  0x599, 0x59c, 0x59d, 0x59e, 0x59f, 0x5a0, 0x5a1, 0x5a8,
  0x5a9, 0x5ab, 0x5ac, 0x5af, 0x5c4, 0x610, 0x611, 0x612,
  0x613, 0x614, 0x615, 0x616, 0x617, 0x657, 0x658, 0x659,
}
local glyph = vim.fn.nr2char(0x10eeee)
local coordinates = vim.tbl_map(vim.fn.nr2char, diacritics)
local entries, uploaded = {}, {}
local selected

local function catalog_metadata()
  local path = vim.fn.stdpath("config") .. "/wanted.json"
  local file = uv.fs_open(path, "r", 0)
  if not file then return {} end
  local bytes = uv.fs_read(file, 64 * 1024, 0)
  uv.fs_close(file)
  local ok, metadata = pcall(vim.json.decode, bytes or "")
  if not ok or type(metadata) ~= "table" then return {} end
  return metadata
end

local function scan()
  local choices = {}
  local metadata = catalog_metadata()
  local convert = vim.fn.executable("magick") == 1
  local scan_dir = uv.fs_scandir(directory)
  if not scan_dir then return bundled_art() end
  while true do
    local name, kind = uv.fs_scandir_next(scan_dir)
    if not name then break end
    local extension = name:lower():match("%.([^%.]+)$")
    if kind == "file" and vim.tbl_contains({ "png", "jpg", "jpeg", "webp" }, extension) then
      local presets = convert and curated[name] or nil
      if presets == nil and (convert or extension == "png") then
        local info = type(metadata[name]) == "table" and metadata[name] or {}
        presets = { {
          title = type(info.title) == "string" and info.title or name,
          character = type(info.character) == "string" and info.character or nil,
          crew = type(info.crew) == "string" and info.crew or nil,
          bounty = type(info.bounty) == "string" and info.bounty or nil,
        } }
      end
      for _, preset in ipairs(presets or {}) do
        choices[#choices + 1] = vim.tbl_extend("force", preset, { path = directory .. "/" .. name })
      end
    end
  end
  if #choices == 0 then return bundled_art() end
  table.sort(choices, function(a, b) return a.title < b.title end)
  return choices
end

function M.choose(rotate)
  if not selected or rotate then
    local choices = vim.tbl_filter(function(item)
      return not item.poster and not item.portrait
        and (not rotate or not selected or item.path ~= selected.path or item.crop ~= selected.crop)
    end, scan())
    selected = choices[math.random(math.max(1, #choices))] or selected or M.catalog()[1]
  end
  return selected
end

function M.catalog()
  local choices = scan()
  table.sort(choices, function(a, b)
    if a.portrait ~= b.portrait then return a.portrait == true end
    if (a.character ~= nil) ~= (b.character ~= nil) then return a.character ~= nil end
    return a.title < b.title
  end)
  return choices
end

local function kitty()
  if not vim.api.nvim_ui_send or vim.env.TMUX or vim.env.STY or vim.env.SSH_CONNECTION then return false end
  if vim.env.GRAND_LINE_RENDER == "cells" or vim.env.GRAND_LINE_RENDER == "ascii" then return false end
  if vim.env.TERM ~= "xterm-kitty" or not vim.env.KITTY_WINDOW_ID then return false end
  for _, ui in ipairs(vim.api.nvim_list_uis()) do
    if ui.stdout_tty then return true end
  end
  return false
end

local function packet(settings, body)
  return pcall(vim.api.nvim_ui_send, "\27_G" .. settings .. ";" .. (body or "") .. "\27\\")
end

local function asset(item)
  local stat = uv.fs_stat(item.path)
  if not stat or stat.type ~= "file" then return end
  local key = vim.fn.sha256(table.concat({
    item.path, item.crop or "", stat.size, stat.mtime.sec, stat.mtime.nsec,
  }, "\n"))
  if entries[key] then return entries[key] end
  local entry = { placements = {}, cells = {} }
  entries[key] = entry
  if not item.crop and item.path:lower():sub(-4) == ".png" then
    entry.path = item.path
    return entry
  end
  if vim.fn.executable("magick") ~= 1 then return entry end
  local cache = vim.fn.stdpath("cache") .. "/grand-line"
  vim.fn.mkdir(cache, "p", 448)
  local output = cache .. "/" .. key .. ".png"
  if uv.fs_stat(output) then
    entry.path = output
    return entry
  end
  local temp = output .. "." .. vim.fn.getpid()
  local args = { "magick", item.path .. "[0]", "-auto-orient" }
  if item.crop then vim.list_extend(args, { "-crop", item.crop, "+repage" }) end
  vim.list_extend(args, { "-resize", "1500x1200>", "-strip", "PNG24:" .. temp })
  vim.system(args, { timeout = 4000 }, vim.schedule_wrap(function(result)
    if result.code == 0 and uv.fs_rename(temp, output) then entry.path = output end
    uv.fs_unlink(temp)
    vim.api.nvim_exec_autocmds("User", { pattern = "GrandLineArt" })
  end))
  return entry
end

local function kitty_rows(entry, width, height)
  local key = width .. ":" .. height
  local placement = entry.placements[key]
  if not placement then
    local id = 0x400000 + (vim.fn.getpid() % 16000) * 512 + #uploaded
    if not packet("a=t,t=f,f=100,q=2,i=" .. id, vim.base64.encode(entry.path)) then return end
    if not packet(("a=p,U=1,q=2,i=%d,p=1,c=%d,r=%d"):format(id, width, height)) then return end
    local group = "GrandManga" .. id
    local rows = {}
    for row = 1, height do
      local cells = {}
      for col = 1, width do cells[col] = glyph .. coordinates[row] .. coordinates[col] end
      rows[row] = { { table.concat(cells), group, width } }
    end
    placement = { id = id, group = group, rows = rows }
    entry.placements[key] = placement
    uploaded[#uploaded + 1] = id
  end
  vim.api.nvim_set_hl(0, placement.group, { fg = placement.id, bg = require("grandline.theme").palette.gallery })
  return placement.rows
end

local function rgb(data, index)
  local r, g, b = data:byte(index, index + 2)
  -- Quantize to reduce highlight definitions while keeping panel colors recognizable.
  local function channel(value) return math.min(255, math.floor((value + 8) / 16) * 16) end
  return channel(r) * 65536 + channel(g) * 256 + channel(b)
end

local function cell_rows(entry, width, height)
  if vim.fn.executable("magick") ~= 1 then return end
  local bg = require("grandline.theme").palette.gallery
  local size = ("%dx%d"):format(width, height * 2)
  local key = size .. bg
  local data = entry.cells[key]
  if data == nil then
    entry.cells[key] = false
    vim.system({
      "magick", entry.path .. "[0]", "-auto-orient", "-resize", size, "-background", bg,
      "-alpha", "remove", "-gravity", "center", "-extent", size, "-colorspace", "sRGB", "-depth", "8", "rgb:-",
    }, { timeout = 2500 }, vim.schedule_wrap(function(result)
      if result.code == 0 and #(result.stdout or "") == width * height * 6 then
        entry.cells[key] = result.stdout
        vim.api.nvim_exec_autocmds("User", { pattern = "GrandLineArt" })
      end
    end))
    return
  end
  if not data then return end
  local rows = {}
  local groups = {}
  for row = 1, height do
    rows[row] = {}
    local top = (row - 1) * width * 6
    for col = 1, width do
      local i = top + (col - 1) * 3 + 1
      local fg, background = rgb(data, i), rgb(data, i + width * 3)
      local group = ("GrandPixel%06x%06x"):format(fg, background)
      if not groups[group] then
        vim.api.nvim_set_hl(0, group, { fg = fg, bg = background })
        groups[group] = true
      end
      rows[row][col] = { "▀", group, 1 }
    end
  end
  return rows
end

local function dimensions(item)
  if not item then return end
  if item.crop then
    local x, y = item.crop:match("^(%d+)x(%d+)")
    return tonumber(x), tonumber(y)
  end
  local entry = asset(item)
  if not entry or not entry.path then return end
  if not entry.width then
    local f = io.open(entry.path, "rb")
    local bytes = f and f:read(24)
    if f then f:close() end
    if bytes and #bytes == 24 and bytes:sub(1, 8) == "\137PNG\r\n\26\n" then
      local function uint(i)
        local a, b, c, d = bytes:byte(i, i + 3)
        return a * 16777216 + b * 65536 + c * 256 + d
      end
      entry.width, entry.height = uint(17), uint(21)
    end
  end
  return entry.width, entry.height
end

function M.fit(item, width, height)
  width, height = math.min(width, #coordinates), math.min(height, #coordinates)
  local x, y = dimensions(item)
  local aspect = (x and y and y > 0) and x / y or 1.5
  local cell = tonumber(vim.env.GRAND_LINE_CELL_ASPECT) or 0.52
  cell = math.max(0.25, math.min(1, cell))
  width = math.max(1, math.min(width, math.floor(height * aspect / cell + 0.5)))
  height = math.max(1, math.min(height, math.floor(width * cell / aspect + 0.5)))
  return width, height
end

function M.render(item, width, height)
  if not item or vim.env.GRAND_LINE_RENDER == "ascii" then return end
  local entry = asset(item)
  if not entry or not entry.path then return end
  height = math.min(height, #diacritics)
  if kitty() then return kitty_rows(entry, width, height) end
  return cell_rows(entry, width, height)
end

function M.release()
  if kitty() then
    for _, id in ipairs(uploaded) do packet("a=d,d=I,q=2,i=" .. id) end
  end
  entries, uploaded = {}, {}
end

function M.backend()
  if vim.env.GRAND_LINE_RENDER == "ascii" then return "Jolly Roger" end
  if kitty() then return "Kitty Graphics" end
  if vim.fn.executable("magick") == 1 then return "ANSI half-blocks" end
  return "Jolly Roger"
end

return M
