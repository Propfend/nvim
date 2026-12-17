return {
    { -- Autocompletion
        'saghen/blink.cmp',
        event = 'VimEnter',
        version = '1.*',
        dependencies = {
            -- Snippet Engine
            {
                'L3MON4D3/LuaSnip',
                version = '2.*',
                build = (function()
                    if vim.fn.has('win32') == 1 or vim.fn.executable('make') == 0 then
                        return
                    end
                    return 'make install_jsregexp'
                end)(),
                dependencies = {
                    {
                        'rafamadriz/friendly-snippets',
                        config = function()
                            require('luasnip.loaders.from_vscode').lazy_load()
                        end,
                    },
                },
                config = function()
                    local ls = require('luasnip')
                    local t = ls.text_node
                    local i = ls.insert_node

                    ls.add_snippets('html', {
                        ls.snippet('!', {
                            t({ '<!DOCTYPE html>', '<html lang="' }),
                            i(1, 'en'),
                            t({
                                '">',
                                '<head>',
                                '\t<meta charset="UTF-8" />',
                                '\t<meta name="viewport" content="width=device-width, initial-scale=1.0" />',
                                '\t<title>',
                            }),
                            i(2, 'Document'),
                            t({ '</title>', '</head>', '<body>', '\t' }),
                            i(3),
                            t({ '', '</body>', '</html>' }),
                        }),
                    })
                end,
            },
            'folke/lazydev.nvim',
        },
        --- @module 'blink.cmp'
        --- @type blink.cmp.Config
        opts = {
            keymap = {
                -- 'default' (recommended) for mappings similar to built-in completions
                --   <c-y> to accept ([y]es) the completion.
                --    This will auto-import if your LSP supports it.
                --    This will expand snippets if the LSP sent a snippet.
                -- 'super-tab' for tab to accept
                -- 'enter' for enter to accept
                -- 'none' for no mappings
                --
                -- For an understanding of why the 'default' preset is recommended,
                -- you will need to read `:help ins-completion`
                --
                -- No, but seriously. Please read `:help ins-completion`, it is really good!
                --
                -- All presets have the following mappings:
                -- <tab>/<s-tab>: move to right/left of your snippet expansion
                -- <c-space>: Open menu or open docs if already open
                -- <c-n>/<c-p> or <up>/<down>: Select next/previous item
                --
                -- See :h blink-cmp-config-keymap for defining your own keymap
                preset = 'default',
                ['<Tab>'] = {
                    function(cmp)
                        if cmp.is_visible() then
                            return cmp.accept()
                        end

                        if vim.fn['copilot#GetDisplayedSuggestion']().text ~= '' then
                            vim.api.nvim_feedkeys(vim.fn['copilot#Accept'](''), 'i', true)

                            return true
                        end
                    end,
                    'snippet_forward',
                    'fallback',
                },
            },

            appearance = {
                nerd_font_variant = 'mono',
            },

            completion = {
                documentation = { auto_show = false, auto_show_delay_ms = 500 },
            },

            sources = {
                default = { 'lsp', 'path', 'snippets', 'lazydev' },
                per_filetype = {
                    css = { 'lsp', 'path' },
                },
                providers = {
                    lazydev = { module = 'lazydev.integrations.blink', score_offset = 100 },
                },
            },

            snippets = { preset = 'luasnip' },

            -- Blink.cmp includes an optional, recommended rust fuzzy matcher,
            -- which automatically downloads a prebuilt binary when enabled.
            --
            -- By default, we use the Lua implementation instead, but you may enable
            -- the rust implementation via `'prefer_rust_with_warning'`
            --
            -- See :h blink-cmp-config-fuzzy for more information
            fuzzy = { implementation = 'lua' },

            -- Shows a signature help window while you type arguments for a function
            signature = { enabled = true },
        },
    },
}
-- vim: ts=2 sts=2 sw=2 et
