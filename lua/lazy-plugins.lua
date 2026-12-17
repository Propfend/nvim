require('lazy').setup({
    'NMAC427/guess-indent.nvim',

    require('plugins.gitsigns'),

    require('plugins.whatsapp-nvim'),

    require('plugins.kitty-scrollback'),

    require('plugins.lincitation-nvim'),

    require('plugins.tiny-inline-diagnostic'),

    require('plugins.firenvim'),

    require('plugins.copilot-chat'),

    require('plugins.surround'),

    require('plugins.term-edit'),

    require('plugins.git-conflict'),

    require('plugins.smear-cursor'),

    require('plugins.nvim-fugitive'),

    require('plugins.markdown-preview'),

    require('plugins.gitsigns'),

    require('plugins.image'),

    require('plugins.img-clip'),

    require('plugins.telescope'),

    -- require 'plugins.copilot',

    require('plugins.lspconfig'),

    require('plugins.typescript-tools'),

    require('plugins.conform'),

    require('plugins.tokyonight'),

    require('plugins.local-highlight'),

    require('plugins.arduino-nvim'),

    require('plugins.nvim-web-devicons'),

    require('plugins.nvim-barbar'),

    require('plugins.snacks'),

    require('plugins.blink-cmp'),

    require('plugins.treesitter-context'),

    -- require 'plugins.mini',

    require('plugins.treesitter'),

    require('plugins.indent-line'),

    require('plugins.autopairs'),

    require('plugins.neo-tree'),
}, {
    ui = {
        icons = vim.g.have_nerd_font and {} or {
            cmd = '⌘',
            config = '🛠',
            event = '📅',
            ft = '📂',
            init = '⚙',
            keys = '🗝',
            plugin = '🔌',
            runtime = '💻',
            require = '🌙',
            source = '📄',
            start = '🚀',
            task = '📌',
            lazy = '💤 ',
        },
    },
})
