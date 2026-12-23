_G.list_installed_packages = function()
  return vim.iter(vim.pack.get())
      :map(function(p) return p.spec.name end)
      :totable()
end

_G.list_inactive_packages = function()
  return vim.iter(vim.pack.get())
      :filter(function(p) return not p.active end)
      :map(function(p) return p.spec.name end)
      :totable()
end

_G.delete_inactive_package = function()
  local to_del = _G.list_inactive_packages()
  vim.pack.del(to_del)
end

_G.todo_jump = function(dx)
  local matches = MiniHipatterns.get_matches(0, {
    'todo', 'fixme', 'hack', 'note',
  })
  local is_before = function(a, b)
    return a[1] < b[1] or (a[1] == b[1] and a[2] < b[2])
  end
  table.sort(matches, function(a, b)
    return is_before({ a.lnum, a.col }, { b.lnum, b.col })
  end)

  local cursor = vim.api.nvim_win_get_cursor(0)
  local iter = {
    state = { cursor[1], cursor[2] + 1, },
    start_edge = { 0, 0, },
    end_edge = { math.huge, math.huge, },
    next = function(s)
      for _, m in ipairs(matches) do
        local pos = { m.lnum, m.col, }
        if is_before(s, pos) then return pos end
      end
    end,
    prev = function(s)
      for i = #matches, 1, -1 do
        local pos = { matches[i].lnum, matches[i].col, }
        if is_before(pos, s) then return pos end
      end
    end,
  }

  local res = MiniBracketed.advance(iter, dx)
  if res == nil or res == iter.state then return end
  vim.cmd [[normal! m']]
  vim.api.nvim_win_set_cursor(0, { res[1], res[2] - 1, })
  vim.cmd [[normal! zv]]
end
