local M = {}

-- diff 로직을 수행하는 함수. vim.schedule은 안전을 위해 그대로 둡니다.
local function svn_style_diff(args_str)
  vim.schedule(function()
    local revisions = vim.split(args_str, '%s+')
    local num_revisions = #revisions

    if num_revisions == 0 then
      require('gitsigns').diffthis('~')
    elseif num_revisions == 1 then
      require('gitsigns').diffthis(revisions[1])
    elseif num_revisions == 2 then
      local rev1 = revisions[1]
      local rev2 = revisions[2]
      local file_path = vim.fn.expand('%:p')
      local git_root = vim.fn.systemlist('git rev-parse --show-toplevel')[1]

      if git_root == nil or git_root == '' then
        vim.notify('Not a git repository', vim.log.levels.ERROR)
        return
      end

      local relative_path = file_path:sub(#git_root + 2)
      local cmd = { 'git', 'diff', rev1, rev2, '--', relative_path }
      local output = vim.fn.systemlist(cmd)

      if vim.v.shell_error ~= 0 then
        vim.notify('Git diff failed. Invalid revisions or file path.', vim.log.levels.ERROR)
        return
      end

      vim.cmd('new')
      vim.api.nvim_buf_set_lines(0, 0, -1, false, output)
      vim.api.nvim_buf_set_option(0, 'filetype', 'diff')
      vim.api.nvim_buf_set_option(0, 'buftype', 'nofile')
      vim.api.nvim_buf_set_option(0, 'swapfile', false)
      vim.notify('Diff between ' .. rev1 .. ' and ' .. rev2)
    else
      vim.notify('Invalid arguments. Use 0, 1, or 2 revisions.', vim.log.levels.WARN)
    end
  end)
end

--- ✨ 여기가 수정된 핵심 부분입니다 ✨ ---

-- :GitDiff 명령어를 생성하는 함수
function M.setup_command(bufnr)
  -- 구버전 API인 vim.cmd 대신 최신 API인 vim.api.nvim_create_user_command를 사용합니다.
  -- buffer 옵션을 제거하여 전역 명령어로 만듭니다. (구버전 호환)
  vim.api.nvim_create_user_command(
    'GitDiff',
    function(opts)
      -- opts.args는 명령어에 전달된 전체 문자열입니다.
      svn_style_diff(opts.args)
    end,
    {
      nargs = '*',
      desc = 'SVN-style diff for the current file',
    }
  )
end

-- internal_diff 함수는 더 이상 필요 없으므로 삭제합니다.

return M
