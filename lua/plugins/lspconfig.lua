-- LSP Plugins
return {
    {
        'folke/lazydev.nvim',
        ft = 'lua',
        opts = {
            library = {
                { path = '${3rd}/luv/library', words = { 'vim%.uv' } },
            },
        },
    },
    {
        'neovim/nvim-lspconfig',
        dependencies = {},
        config = function()
            vim.lsp.config('terraformls', {
                cmd = { 'terraform-ls', 'serve' },
                filetypes = { 'terraform', 'terraform-vars', 'tf' },
                root_dir = vim.fs.root(0, {
                    '.terraform',
                    '.git',
                    '*.tf',
                }),
            })

            vim.lsp.config('lincitation', {
                flags = {
                    debounce_text_changes = 200,
                },
            })
            vim.api.nvim_create_autocmd('LspAttach', {
                group = vim.api.nvim_create_augroup('kickstart-lsp-attach', { clear = true }),
                callback = function(event)
                    -- NOTE: Remember that Lua is a real programming language, and as such it is possible
                    -- to define small helper and utility functions so you don't have to repeat yourself.
                    --
                    -- In this case, we create a function that lets us more easily define mappings specific
                    -- for LSP related items. It sets the mode, buffer and description for us each time.
                    local map = function(keys, func, desc, mode)
                        mode = mode or 'n'
                        vim.keymap.set(mode, keys, func, { buffer = event.buf, desc = 'LSP: ' .. desc })
                    end

                    -- Rename the variable under your cursor.
                    --  Most Language Servers support renaming across files, etc.
                    map('grn', vim.lsp.buf.rename, '[R]e[n]ame')

                    -- Execute a code action, usually your cursor needs to be on top of an error
                    -- or a suggestion from your LSP for this to activate.
                    map('gra', vim.lsp.buf.code_action, '[G]oto Code [A]ction', { 'n', 'x' })

                    -- Find references for the word under your cursor.
                    map('grr', require('telescope.builtin').lsp_references, '[G]oto [R]eferences')

                    -- Jump to the implementation of the word under your cursor.
                    --  Useful when your language has ways of declaring types without an actual implementation.
                    map('gri', require('telescope.builtin').lsp_implementations, '[G]oto [I]mplementation')

                    -- Jump to the definition of the word under your cursor.
                    --  This is where a variable was first declared, or where a function is defined, etc.
                    --  To jump back, press <C-t>.
                    map('grd', require('telescope.builtin').lsp_definitions, '[G]oto [D]efinition')

                    -- WARN: This is not Goto Definition, this is Goto Declaration.
                    --  For example, in C this would take you to the header.
                    map('grD', vim.lsp.buf.declaration, '[G]oto [D]eclaration')

                    -- Fuzzy find all the symbols in your current document.
                    --  Symbols are things like variables, functions, types, etc.
                    map('gO', require('telescope.builtin').lsp_document_symbols, 'Open Document Symbols')

                    -- Fuzzy find all the symbols in your current workspace.
                    --  Similar to document symbols, except searches over your entire project.
                    map('gW', require('telescope.builtin').lsp_dynamic_workspace_symbols, 'Open Workspace Symbols')

                    -- Jump to the type of the word under your cursor.
                    --  Useful when you're not sure what type a variable is and you want to see
                    --  the definition of its *type*, not where it was *defined*.
                    map('grt', require('telescope.builtin').lsp_type_definitions, '[G]oto [T]ype Definition')

                    -- This function resolves a difference between neovim nightly (version 0.11) and stable (version 0.10)
                    ---@param client vim.lsp.Client
                    ---@param method vim.lsp.protocol.Method
                    ---@param bufnr? integer some lsp support methods only in specific files
                    ---@return boolean
                    local function client_supports_method(client, method, bufnr)
                        if vim.fn.has('nvim-0.11') == 1 then
                            return client:supports_method(method, bufnr)
                        else
                            return client.supports_method(method, { bufnr = bufnr })
                        end
                    end

                    local client = vim.lsp.get_client_by_id(event.data.client_id)

                    -- The following two autocommands are used to highlight references of the
                    -- word under your cursor when your cursor rests there for a little while.
                    --    See `:help CursorHold` for information about when this is executed
                    --
                    -- When you move your cursor, the highlights will be cleared (the second autocommand).
                    local highlight_augroup = vim.api.nvim_create_augroup('kickstart-lsp-highlight', { clear = false })
                    if client and client_supports_method(client, vim.lsp.protocol.Methods.textDocument_documentHighlight, event.buf) then
                        vim.api.nvim_create_autocmd({ 'CursorHold', 'CursorHoldI' }, {
                            buffer = event.buf,
                            group = highlight_augroup,
                            callback = vim.lsp.buf.document_highlight,
                        })

                        vim.api.nvim_create_autocmd({ 'CursorMoved', 'CursorMovedI' }, {
                            buffer = event.buf,
                            group = highlight_augroup,
                            callback = vim.lsp.buf.clear_references,
                        })

                        vim.api.nvim_create_autocmd('LspDetach', {
                            group = vim.api.nvim_create_augroup('kickstart-lsp-detach', { clear = true }),
                            callback = function(event2)
                                vim.lsp.buf.clear_references()
                                vim.api.nvim_clear_autocmds({ group = 'kickstart-lsp-highlight', buffer = event2.buf })
                            end,
                        })
                    else
                        vim.api.nvim_create_autocmd({ 'CursorHold', 'CursorHoldI' }, {
                            buffer = event.buf,
                            group = highlight_augroup,
                            callback = function()
                                vim.lsp.buf.clear_references()
                                local word = vim.fn.expand('<cword>')
                                if word ~= '' then
                                    vim.fn.matchadd('LspReferenceText', '\\V\\<' .. vim.fn.escape(word, '\\') .. '\\>', 10, -1)
                                end
                            end,
                        })

                        vim.api.nvim_create_autocmd({ 'CursorMoved', 'CursorMovedI' }, {
                            buffer = event.buf,
                            group = highlight_augroup,
                            callback = function()
                                vim.fn.clearmatches()
                            end,
                        })
                    end

                    -- The following code creates a keymap to toggle inlay hints in your
                    -- code, if the language server you are using supports them
                    --
                    -- This may be unwanted, since they displace some of your code
                    if client and client_supports_method(client, vim.lsp.protocol.Methods.textDocument_inlayHint, event.buf) then
                        vim.lsp.inlay_hint.enable(true, { bufnr = event.buf })

                        map('<leader>th', function()
                            vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled({ bufnr = event.buf }))
                        end, '[T]oggle Inlay [H]ints')

                        vim.keymap.set('i', '<leader><Tab>', function()
                            local cursor = vim.api.nvim_win_get_cursor(0)
                            local line = cursor[1] - 1
                            local col = cursor[2]
                            local bufnr = vim.api.nvim_get_current_buf()
                            local nearest_hint = nil
                            local nearest_dist = math.huge

                            for _, hint_entry in
                                ipairs(vim.lsp.inlay_hint.get({
                                    bufnr = bufnr,
                                    range = {
                                        start = { line = line, character = 0 },
                                        ['end'] = { line = line, character = 65535 },
                                    },
                                }))
                            do
                                local inlay = hint_entry.inlay_hint
                                if inlay and inlay.position then
                                    local dist = math.abs(inlay.position.character - col)
                                    if dist < nearest_dist then
                                        nearest_hint = inlay
                                        nearest_dist = dist
                                    end
                                end
                            end

                            if not nearest_hint then
                                return
                            end

                            local label = nearest_hint.label
                            if type(label) == 'table' then
                                label = table.concat(vim.tbl_map(function(part)
                                    return part.value
                                end, label))
                            end
                            label = label:gsub('^:%s*', '')

                            local pos = vim.api.nvim_win_get_cursor(0)
                            local row = pos[1] - 1
                            local insert_col = pos[2]
                            vim.api.nvim_buf_set_text(bufnr, row, insert_col, row, insert_col, { label })
                            vim.api.nvim_win_set_cursor(0, { pos[1], insert_col + #label })
                        end, { buffer = event.buf, desc = 'LSP: Accept nearest inlay hint' })
                    end
                end,
            })

            vim.api.nvim_create_autocmd('LspAttach', {
                callback = function(event)
                    local client = vim.lsp.get_client_by_id(event.data.client_id)
                    if not client or client.name ~= 'cssls' then
                        return
                    end

                    vim.keymap.set('n', 'gd', function()
                        local line = vim.api.nvim_get_current_line()
                        local import_path = line:match('@import%s+[\'"]([^\'"]+)[\'"]')
                            or line:match('@import%s+url%("([^"]+)"%)')
                            or line:match("@import%s+url%('([^']+)'%)")
                            or line:match('@import%s+url%(([^)]+)%)')

                        if import_path then
                            local dir = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(0), ':h')
                            local target = vim.fn.resolve(dir .. '/' .. import_path)
                            if vim.fn.filereadable(target) == 1 then
                                vim.cmd('edit ' .. vim.fn.fnameescape(target))
                            else
                                vim.notify('Import not found: ' .. import_path, vim.log.levels.WARN)
                            end
                            return
                        end

                        require('telescope.builtin').grep_string()
                    end, { buffer = event.buf, silent = true })
                end,
            })

            vim.filetype.add({ extension = { p4 = 'p4' } })

            vim.lsp.enable('ast_grep')
            -- Diagnostic Config
            -- See :help vim.diagnostic.Opts
            vim.diagnostic.config({
                severity_sort = true,
                float = { border = 'rounded', source = 'if_many' },
                underline = { severity = vim.diagnostic.severity.ERROR },
                signs = vim.g.have_nerd_font and {
                    text = {
                        [vim.diagnostic.severity.ERROR] = '󰅚 ',
                        [vim.diagnostic.severity.WARN] = '󰀪 ',
                        [vim.diagnostic.severity.INFO] = '󰋽 ',
                        [vim.diagnostic.severity.HINT] = '󰌶 ',
                    },
                } or {},
                virtual_text = {
                    source = 'if_many',
                    spacing = 2,
                    format = function(diagnostic)
                        local diagnostic_message = {
                            [vim.diagnostic.severity.ERROR] = diagnostic.message,
                            [vim.diagnostic.severity.WARN] = diagnostic.message,
                            [vim.diagnostic.severity.INFO] = diagnostic.message,
                            [vim.diagnostic.severity.HINT] = diagnostic.message,
                        }
                        return diagnostic_message[diagnostic.severity]
                    end,
                },
            })

            -- LSP servers and clients are able to communicate to each other what features they support.
            --  By default, Neovim doesn't support everything that is in the LSP specification.
            --  When you add blink.cmp, luasnip, etc. Neovim now has *more* capabilities.
            --  So, we create new capabilities with blink.cmp, and then broadcast that to the servers.
            local capabilities = require('blink.cmp').get_lsp_capabilities()

            -- Enable the following language servers
            --  Feel free to add/remove any LSPs that you want here. They will automatically be installed.
            --
            --  Add any additional override configuration in the following tables. Available keys are:
            --  - cmd (table): Override the default command used to start the server
            --  - filetypes (table): Override the default list of associated filetypes for the server
            --  - capabilities (table): Override fields in capabilities. Can be used to disable certain LSP features.
            --  - settings (table): Override the default settings passed when initializing the server.
            --        For example, to see the options for `lua_ls`, you could go to: https://luals.github.io/wiki/settings/
            local servers = {
                -- clangd = {},
                pyright = {},

                gopls = {
                    cmd = { 'gopls' },
                    filetypes = { 'go', 'gomod', 'gowork', 'gotmpl' },
                    root_markers = { 'go.work', 'go.mod', '.git' },
                },

                rust_analyzer = {
                    settings = {
                        ['rust-analyzer'] = {
                            cargo = {
                                allFeatures = true,
                            },
                            check = {
                                command = 'clippy',
                            },
                            checkOnSave = true,
                            diagnostics = {
                                enable = true,
                                experimental = {
                                    enable = true,
                                },
                            },
                            hover = {
                                show = {
                                    enumVariants = 30,
                                    fields = 30,
                                    traitAssocItems = vim.NIL,
                                },
                            },
                            inlayHints = {
                                bindingModeHints = { enable = false },
                                chainingHints = { enable = true },
                                closingBraceHints = { enable = true, minLines = 25 },
                                closureReturnTypeHints = { enable = 'never' },
                                lifetimeElisionHints = { enable = 'never', useParameterNames = false },
                                parameterHints = { enable = true },
                                reborrowHints = { enable = 'never' },
                                renderColons = true,
                                typeHints = {
                                    enable = true,
                                    hideNamedConstructor = false,
                                    hideClosureInitialization = false,
                                },
                            },
                        },
                    },
                },

                nixd = {
                    cmd = { 'nixd' },
                    filetypes = { 'nix' },
                    root_markers = { 'flake.nix', '.git' },
                    settings = {
                        nixd = {
                            nixpkgs = {
                                expr = '(builtins.getFlake (toString ./.)).inputs.nixpkgs.legacyPackages.x86_64-linux',
                            },
                            formatting = {
                                command = { 'alejandra' },
                            },
                            options = {
                                nixos = {
                                    expr = '(builtins.getFlake (toString ./.)).nixosConfigurations.ryoza.options',
                                },
                                home_manager = {
                                    expr = '(builtins.getFlake (toString ./.)).nixosConfigurations.ryoza.options.home-manager.users.type.functor.wrapped',
                                },
                            },
                        },
                    },
                },
                lincitation = {
                    cmd = {
                        '/home/ryoza/programming/lincitation/target/debug/lincitation',
                        '--inference-server-address',
                        '127.0.0.1:8080',
                        '--model',
                        'command-a-03-2025',
                    },
                    filetypes = { 'markdown', 'text', 'rust', 'p4' },
                    root_markers = { 'Cargo.toml', '.git' },
                },
                p4analyzer = {
                    cmd = { vim.fn.expand('~/.local/state/p4analyzer/bin/p4analyzer') },
                    filetypes = { 'p4' },
                    root_markers = { '.git' },
                },
                cssls = {
                    flags = {
                        debounce_text_changes = 150,
                    },
                    on_init = function(client)
                        client.server_capabilities.textDocumentSync = vim.lsp.protocol.TextDocumentSyncKind.Full
                    end,
                },
                html = {},
                yamlls = {},
                jsonls = {},
                vimls = {},

                arduino_language_server = {
                    cmd = {
                        'arduino-language-server',
                        '-clangd',
                        'clangd',
                        '-cli',
                        'arduino-cli',
                        '-cli-config',
                        vim.fn.expand('~/.arduino15/arduino-cli.yaml'),
                        '-fqbn',
                        'arduino:avr:uno',
                    },
                    filetypes = { 'arduino' },
                },

                lua_ls = {
                    -- cmd = { ... },
                    -- filetypes = { ... },
                    -- capabilities = {},
                    settings = {
                        Lua = {
                            completion = {
                                callSnippet = 'Replace',
                            },
                            -- You can toggle below to ignore Lua_LS's noisy `missing-fields` warnings
                            -- diagnostics = { disable = { 'missing-fields' } },
                        },
                    },
                },
            }

            -- Ensure the servers and tools above are installed
            --
            -- To check the current status of installed tools and/or manually install
            -- other tools, you can run
            --    :Mason
            --
            -- You can press `g?` for help in this menu.
            --
            -- `mason` had to be setup earlier: to configure its options see the
            -- `dependencies` table for `nvim-lspconfig` above.
            --
            -- You can add other tools here that you want Mason to install
            -- for you, so that they are available from within Neovim.
            for server_name, server_config in pairs(servers) do
                server_config.capabilities = vim.tbl_deep_extend('force', {}, capabilities, server_config.capabilities or {})
                vim.lsp.config(server_name, server_config)
                vim.lsp.enable(server_name)
            end
        end,
    },
}
