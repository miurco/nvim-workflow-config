local h = require('diff.spec.harness')
require('jar')

vim.fn.mkdir('lib/pkg', 'p')
vim.fn.writefile({ 'package pkg;', '', '/** A thing. */', 'public class Thing {}' }, 'lib/pkg/Thing.java')
vim.fn.system('cd lib && zip -q ../lib.jar pkg/Thing.java')
local thing = 'jar://' .. vim.fn.getcwd() .. '/lib.jar!/pkg/Thing.java'

local opened = {}
local function server()
	return {
		request = function(method, _, callback)
			local answers = {
				initialize = { capabilities = { textDocumentSync = { openClose = true, change = 1 }, definitionProvider = true } },
				['textDocument/definition'] = { uri = thing, range = { start = { line = 3, character = 13 }, ['end'] = { line = 3, character = 18 } } },
			}
			callback(nil, answers[method])
			return true, 1
		end,
		notify = function(method, params)
			if method == 'textDocument/didOpen' then table.insert(opened, params.textDocument.uri) end
			return true
		end,
		is_closing = function() return false end,
		terminate = function() end,
	}
end

vim.fn.writefile({ 'no server here' }, 'plain.txt')
h.open('plain.txt')
vim.cmd.split('f.txt')
local client = vim.lsp.start({ name = 'fake', cmd = server, root_dir = vim.fn.getcwd() })
h.wait(300)
vim.lsp.buf.definition()
h.wait(500)

h.check('a definition inside a jar opens the source at the symbol',
	{ vim.api.nvim_buf_get_lines(0, 0, -1, false), vim.api.nvim_win_get_cursor(0), vim.bo.filetype },
	{ { 'package pkg;', '', '/** A thing. */', 'public class Thing {}' }, { 4, 13 }, 'java' })

h.check('the source is read only and never written', { vim.bo.modifiable, vim.bo.buftype }, { false, 'nofile' })

h.check('the server that named the jar follows into it',
	{ vim.lsp.buf_is_attached(0, client), vim.tbl_contains(opened, thing) }, { true, true })

vim.cmd.bwipeout()
vim.cmd.buffer('f.txt')
vim.cmd.edit(vim.fn.fnameescape(thing))
h.check('opened by its name, it shows the same source and the server of the buffer just left follows',
	{ vim.api.nvim_buf_line_count(0), vim.lsp.buf_is_attached(0, client) }, { 4, true })

vim.cmd.edit(vim.fn.fnameescape('jar://' .. vim.fn.getcwd() .. '/lib.jar!/pkg/Missing.java'))
h.check('an entry the jar does not hold says so', { h.lines(), h.last_message() }, { '', 'not in the jar: pkg/Missing.java' })

h.finish()
