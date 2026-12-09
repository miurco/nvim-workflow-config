return {
  cmd = { 'kotlin-lsp', '--stdio' },
  root_markers = { 
    'settings.gradle.kts',
    'settings.gradle',
    'build.gradle.kts',
    'build.gradle',
    '.git',
  },
  filetypes = { 'kotlin' },
  settings = {},
}
