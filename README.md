# gitsigns-svncommand.nvim

This plugin extends the `gitsigns.nvim` plugin to enable legacy svncommand.vim style diff commands in Neovim. This allows for more intuitive comparisons with specific revisions, much like SVN, in a Git environment.

## Key Features

This plugin provides the global user command `:GitDiff`.

- **`:GitDiff`**: Compares the changes in the current buffer with the `HEAD` revision (using the `diffthis('~')` function of `gitsigns`).
- **`:GitDiff <revision>`**: Compares the changes in the current buffer with the specified `<revision>`.
- **`:GitDiff <rev1> <rev2>`**: Displays the differences between the two revisions `<rev1>` and `<rev2>` for the current file in a new window.

## Requirements

- Neovim (v0.7 or later recommended)
- [lewis6991/gitsigns.nvim](https://github.com/lewis6991/gitsigns.nvim)
- `git` command line tool

## installation

If you use [lazy.nvim](https://github.com/folke/lazy.nvim):

```lua
{
	'fuyu510/gitsigns-svncommand.nvim',
	event = { 'BufReadPre', 'BufNewFile' },
	dependencies = { 'lewis6991/gitsigns.nvim' },
	opts = {},
}
```

## How to use

After installing the plugin, you can use the `:GitDiff` command by calling the `setup_command()` function as shown in the setup example above.

- Check current changes:
  ```vim
  :GitDiff
  ```
- Compare with a specific commit:
  ```vim
  :GitDiff HEAD~3
  ```
- Compare files between two commits:
  ```vim
  :GitDiff a1b2c3d 4e5f6a7
  ```

## License

MIT
