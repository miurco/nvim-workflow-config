local h = require('diff.spec.harness')
require('jar')

local BYTECODE = '\202\254\186\190\0\0\0\65'
local DECOMPILED = { 'package pkg', '', 'class Compiled' }

vim.fn.mkdir('lib/pkg', 'p')
vim.fn.writefile({ 'package pkg;', '', '/** A thing. */', 'public class Thing {}' }, 'lib/pkg/Thing.java')
local class_file = assert(io.open('lib/pkg/Compiled.class', 'wb'))
class_file:write(BYTECODE)
class_file:close()
vim.fn.system('cd lib && zip -q ../lib.jar pkg/Thing.java pkg/Compiled.class')
local thing = 'jar://' .. vim.fn.getcwd() .. '/lib.jar!/pkg/Thing.java'
local compiled = 'jar://' .. vim.fn.getcwd() .. '/lib.jar!/pkg/Compiled.class'

local LINE_THAT_LEADS_TO_THE_CLASS = 1
local function definition(position)
	if position.line == LINE_THAT_LEADS_TO_THE_CLASS then
		return { uri = compiled, range = { start = { line = 2, character = 6 }, ['end'] = { line = 2, character = 14 } } }
	end
	return { uri = thing, range = { start = { line = 3, character = 13 }, ['end'] = { line = 3, character = 18 } } }
end

local opened = {}
local commands = {}
local function server()
	return {
		request = function(method, params, callback)
			if method == 'workspace/executeCommand' then table.insert(commands, params) end
			local answers = {
				initialize = { capabilities = {
					textDocumentSync = { openClose = true, change = 1 },
					definitionProvider = true,
					executeCommandProvider = { commands = { 'decompile' } },
				} },
				['textDocument/definition'] = method == 'textDocument/definition' and definition(params.position),
				['workspace/executeCommand'] = { code = table.concat(DECOMPILED, '\n') .. '\n', language = 'kotlin' },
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
h.check('an entry the jar does not hold says so', { h.lines(), h.last_message() }, { '', 'no source for pkg/Missing.java' })

vim.cmd.buffer('f.txt')
vim.api.nvim_win_set_cursor(0, { LINE_THAT_LEADS_TO_THE_CLASS + 1, 0 })
vim.lsp.buf.definition()
h.wait(500)

h.check('a definition inside a class file shows what the server decompiled, at the symbol',
	{ vim.api.nvim_buf_get_lines(0, 0, -1, false), vim.api.nvim_win_get_cursor(0), vim.bo.filetype },
	{ DECOMPILED, { 3, 6 }, 'kotlin' })

h.check('the server was asked to decompile that very address', commands, { { command = 'decompile', arguments = { compiled } } })

h.check('the server follows into the decompiled class', vim.lsp.buf_is_attached(0, client), true)

vim.cmd.bwipeout()
vim.cmd.buffer('plain.txt')
vim.cmd.edit(vim.fn.fnameescape(compiled))
h.check('a class file with no server to decompile it says so, and stays empty',
	{ h.lines(), h.last_message() }, { '', 'no source for pkg/Compiled.class' })

h.finish()
