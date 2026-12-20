-- <leader>m / <leader>M: docs for the word under the cursor, opened in a split (q closes it).
--   ROS types (RecoveryStatus, TriggerAlert, Foo::Request) -> their .msg/.srv/.action file,
--     from the current repo (git-tracked, submodules included) or /opt/ros/<distro>/share
--   C++ std:: names (std::thread, std::string)          -> cppman page
--   C functions and system calls (printf, getenv, fork)  -> man page, section 3 then 2
-- K stays LSP hover; <leader>vm searches all man pages (telescope.lua).
-- cppman needs its source set once: `cppman -s cplusplus.com` (cppreference.com answers 403 to it).

local man_sections = { c = { "3", "2" }, cpp = { "3", "2" } }

-- The name under the cursor with its namespace, e.g. "std::thread" anywhere on `std::thread{`
local function qualified_cword()
  local line = vim.api.nvim_get_current_line()
  local col = vim.api.nvim_win_get_cursor(0)[2] + 1
  local s, e = col, col
  while s > 1 and line:sub(s - 1, s - 1):match("[%w_:]") do s = s - 1 end
  while e <= #line and line:sub(e, e):match("[%w_:]") do e = e + 1 end
  return (line:sub(s, e - 1):gsub("^:+", ""):gsub(":+$", ""))
end

-- Show `cppman <name>` in a split; false if cppman is missing or has no page
local function cppman_open(name)
  if vim.fn.executable("cppman") == 0 then return false end
  local width = math.max(60, vim.api.nvim_win_get_width(0) - 2)
  local res = vim.system({ "cppman", name }, { env = { COLUMNS = tostring(width) }, text = true }):wait()
  if res.code ~= 0 or res.stdout == "" then return false end
  vim.cmd("new")
  local buf = vim.api.nvim_get_current_buf()
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, vim.split(res.stdout, "\n", { trimempty = true }))
  vim.bo[buf].buftype, vim.bo[buf].bufhidden, vim.bo[buf].modifiable = "nofile", "wipe", false
  vim.bo[buf].filetype = "man"
  pcall(vim.api.nvim_buf_set_name, buf, "cppman://" .. name)
  vim.keymap.set("n", "q", "<cmd>close<CR>", { buffer = buf, nowait = true })
  return true
end

-- Does `man` have this page? (`man -w` only looks it up; :Man would print a red error)
local function has_man(section, word)
  local cmd = section and { "man", "-w", section, word } or { "man", "-w", word }
  return vim.system(cmd, { text = true }):wait().code == 0
end

-- ROS interfaces ------------------------------------------------------------

-- Outermost git repo above `dir` (submodules have their own .git, so take the last match)
local function outer_git_root(dir)
  local found = vim.fs.find(".git", { upward = true, path = dir, limit = math.huge })
  return #found > 0 and vim.fs.dirname(found[#found]) or nil
end

-- Type name -> list of .msg/.srv/.action paths, built once per repo per session
local ros_index = {}
local function interface_index(root)
  local key = root or ""
  if ros_index[key] then return ros_index[key] end
  local idx = {}
  local function add(path)
    local name = vim.fn.fnamemodify(path, ":t:r")
    idx[name] = idx[name] or {}
    table.insert(idx[name], path)
  end
  if root then
    -- only git-tracked files, so stray copies of old interface folders are skipped
    local res = vim.system({ "git", "-C", root, "ls-files", "--recurse-submodules",
      "*.msg", "*.srv", "*.action" }, { text = true }):wait()
    for _, rel in ipairs(vim.split(res.stdout or "", "\n", { trimempty = true })) do
      add(root .. "/" .. rel)
    end
  end
  local share = vim.env.ROS_DISTRO and ("/opt/ros/" .. vim.env.ROS_DISTRO .. "/share")
    or vim.fn.glob("/opt/ros/*/share", false, true)[1]
  if share then
    for _, kind in ipairs({ "msg", "srv", "action" }) do
      for _, p in ipairs(vim.fn.globpath(share, "*/" .. kind .. "/*." .. kind, false, true)) do add(p) end
    end
  end
  ros_index[key] = idx
  return idx
end

-- Read-only split; q closes it (only for buffers this opened, so q still records macros elsewhere)
local function view_split(path)
  local was_loaded = vim.fn.bufloaded(path) == 1
  vim.cmd("sview " .. vim.fn.fnameescape(path))
  if not was_loaded then
    vim.bo.bufhidden = "wipe"
    vim.keymap.set("n", "q", "<cmd>close<CR>", { buffer = true, nowait = true })
  end
end

-- Generated sub-types point back at their file: Foo::Request -> Foo.srv, Bar::Goal -> Bar.action
local ros_parts = { Request = true, Response = true, Goal = true, Result = true, Feedback = true }

-- Open the definition of the ROS type under the cursor; false if it isn't one
local function ros_interface_open(word)
  local qualified = qualified_cword()
  local parts = vim.split(qualified, "::", { plain = true })
  local name = word
  if ros_parts[word] then
    for i = #parts, 2, -1 do
      if parts[i] == word then name = parts[i - 1]; break end
    end
  end
  if not name:match("^%u") then return false end -- ROS type names are CamelCase
  local hits = interface_index(outer_git_root(vim.fn.expand("%:p:h")))[name]
  if not hits then return false end
  -- Narrow by the package written in the code: common_interfaces::msg::Foo or geometry_msgs/Pose
  local line = vim.api.nvim_get_current_line()
  local pkg = qualified:match("([%w_]+)::[%w_]+::" .. name) or line:match("([%w_]+)/" .. name .. "%f[^%w_]")
  if pkg and #hits > 1 then
    local narrowed = vim.tbl_filter(function(p) return p:find("/" .. pkg .. "/", 1, true) end, hits)
    if #narrowed > 0 then hits = narrowed end
  end
  if #hits == 1 then
    view_split(hits[1])
  else
    vim.ui.select(hits, { prompt = "Which " .. name .. "?",
      format_item = function(p) return vim.fn.fnamemodify(p, ":~:.") end },
      function(choice) if choice then view_split(choice) end end)
  end
  return true
end

-- The <leader>m lookup ------------------------------------------------------

local function docs_for_cword()
  local word = vim.fn.expand("<cword>")
  if word == "" then
    vim.notify("Docs: put the cursor on a word first", vim.log.levels.WARN)
    return
  end
  if ros_interface_open(word) then return end
  local cpp = vim.bo.filetype == "cpp"
  -- std::chrono::steady_clock::now -> try it, then std::chrono::steady_clock, ...
  local name = cpp and qualified_cword() or ""
  while name:match("^std::.") do
    if cppman_open(name) then return end
    name = name:match("^(.*)::[^:]*$") or ""
  end
  for _, section in ipairs(man_sections[vim.bo.filetype] or {}) do
    if has_man(section, word) and pcall(vim.cmd, "Man " .. section .. " " .. word) then return end
  end
  -- Unqualified C++ names (`thread` under `using namespace std`)
  if cpp and cppman_open(word) then return end
  if has_man(nil, word) and pcall(vim.cmd, "Man " .. word) then return end
  vim.notify("No docs found for " .. word, vim.log.levels.WARN)
end

-- Both cases work: <leader>m and <leader>M
vim.keymap.set("n", "<leader>m", docs_for_cword, { desc = "Docs for word under cursor" })
vim.keymap.set("n", "<leader>M", docs_for_cword, { desc = "Docs for word under cursor" })
