
-- gitsigns-svncommand/init.lua

local M = {}

-- 2개의 리비전 비교 시 생성되는 diff 창/버퍼의 ID를 저장하는 변수
local diff_win_id = nil
local diff_buf_nr = nil

-- GitDiff 명령의 토글 로직을 처리하는 함수
local function toggle_svn_style_diff(args_str)
  vim.schedule(function()
    -- 케이스 1: 2개 리비전 비교 창이 열려있다면 닫고, 관련 버퍼도 삭제합니다.
    if diff_win_id and vim.api.nvim_win_is_valid(diff_win_id) then
      -- 창을 닫기 전에 버퍼 번호를 가져옵니다.
      local bufnr_to_delete = vim.api.nvim_win_get_buf(diff_win_id)
      vim.api.nvim_win_close(diff_win_id, true)

      if bufnr_to_delete and vim.api.nvim_buf_is_valid(bufnr_to_delete) then
        -- 'nofile' 버퍼가 다른 창에 열려있지 않다고 가정하고 강제 삭제합니다.
        vim.api.nvim_buf_delete(bufnr_to_delete, { force = true })
      end

      diff_win_id = nil
      diff_buf_nr = nil -- 전역 변수 초기화
      print('GitDiff: Diff view closed')
      return
    end

    -- 케이스 2: gitsigns의 diff 모드가 활성화되어 있고, 인자 없이 명령이 실행된 경우 diff를 끕니다.
    -- 창과 버퍼도 함께 닫아 완전한 토글로 동작하도록 합니다.
    if vim.o.diff and args_str == '' then
      local other_diff_wins = {}
      local current_win = vim.api.nvim_get_current_win()
      local windows = vim.api.nvim_tabpage_list_wins(0)

      -- 1. 닫아야 할 다른 diff 창들을 찾습니다.
      for _, win_id in ipairs(windows) do
        if win_id ~= current_win and vim.api.nvim_win_get_option(win_id, 'diff') then
          table.insert(other_diff_wins, win_id)
        end
      end

      -- 2. diff 모드를 끕니다.
      vim.cmd('diffoff!')

      -- 3. 찾았던 창과 관련 버퍼를 닫고 삭제합니다.
      for _, win_id in ipairs(other_diff_wins) do
        if vim.api.nvim_win_is_valid(win_id) then
          local buf_id = vim.api.nvim_win_get_buf(win_id)
          vim.api.nvim_win_close(win_id, true) -- 강제 종료
          -- gitsigns가 생성한 버퍼는 보통 'nofile' 타입입니다.
          if vim.api.nvim_buf_is_valid(buf_id) and vim.bo[buf_id].buftype == 'nofile' then
            vim.api.nvim_buf_delete(buf_id, { force = true })
          end
        end
      end

      print('GitDiff: Diff mode turned off')
      return
    end

    -- 새로운 diff를 열기 전에, 기존에 열려있는 gitsigns diff가 있다면 먼저 닫아줍니다.
    -- 이를 통해 diff 창이 중복으로 열리는 것을 방지합니다.
    if vim.o.diff then
      vim.cmd('diffoff!')
    end

    local revisions = vim.split(args_str, '%s+')
    local num_revisions = #revisions

    if num_revisions == 0 then
      require('gitsigns').diffthis('~')
      print('GitDiff: Showing changes from HEAD')
    elseif num_revisions == 1 then
      require('gitsigns').diffthis(revisions[1])
      print('GitDiff: Showing changes from ' .. revisions[1])
    elseif num_revisions == 2 then
      local rev1 = revisions[1]
      local rev2 = revisions[2]
      local file_path = vim.fn.expand('%:p')
      if vim.fn.has('win32') == 1 then
        file_path = file_path:gsub('\\', '/')
      end
      local file_dir = vim.fn.expand('%:p:h')

      local git_root_list = vim.fn.systemlist({ 'git', '-C', file_dir, 'rev-parse', '--show-toplevel' })
      if vim.v.shell_error ~= 0 or #git_root_list == 0 then
        print('GitDiff ERROR: Could not find Git root for the current file.')
        return
      end
      local git_root = git_root_list[1]
      if vim.fn.has('win32') == 1 then
        git_root = git_root:gsub('\\', '/')
      end

      if not file_path:find(git_root, 1, true) then
        print('GitDiff ERROR: The current file is not inside the detected Git repository.')
        return
      end

      local relative_path = file_path:sub(#git_root + 2)
      local cmd_diff = { 'git', 'diff', rev1, rev2, '--', relative_path }
      local output = vim.fn.systemlist(cmd_diff)

      if vim.v.shell_error ~= 0 then
        print('GitDiff ERROR: Git diff failed. Invalid revisions or file path.')
        return
      end

      -- diff 출력을 위한 새 창을 엽니다 (세로 분할).
      vim.cmd('vnew')
      local new_win_id = vim.api.nvim_get_current_win()
      local new_bufnr = vim.api.nvim_get_current_buf()

      -- 나중에 창과 버퍼를 닫을 수 있도록 ID를 저장합니다.
      diff_win_id = new_win_id
      diff_buf_nr = new_bufnr

      vim.api.nvim_buf_set_lines(new_bufnr, 0, -1, false, output)
      vim.bo[new_bufnr].filetype = 'diff'
      vim.bo[new_bufnr].buftype = 'nofile'
      vim.bo[new_bufnr].swapfile = false
      vim.bo[new_bufnr].modifiable = false -- diff 버퍼를 읽기 전용으로 설정
      print('GitDiff: Diff between ' .. rev1 .. ' and ' .. rev2)
    else
      print('GitDiff WARN: Invalid arguments. Use 0, 1, or 2 revisions.')
    end
  end)
end

function M.setup(_)
  vim.api.nvim_create_user_command(
    'GitDiff',
    function(cmd_opts)
      toggle_svn_style_diff(cmd_opts.args)
    end,
    { nargs = '*', desc = 'Toggle SVN-style diff for the current file' }
  )
end

return M

