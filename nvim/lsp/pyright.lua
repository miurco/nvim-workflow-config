return {
  cmd = { 'pyright-langserver', '--stdio' },
  root_markers = {
    'pyproject.toml',
    'pyrightconfig.json',
    'setup.py',
    'requirements.txt',
    '.git',
  },
  filetypes = { 'python' },
}
