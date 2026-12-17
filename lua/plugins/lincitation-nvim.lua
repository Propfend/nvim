return {
    'lincitation/lincitation-nvim',
    main = 'lincitation',
    opts = {
        cmd = {
            'lincitation',
            '--inference-server-address',
            'https://api.anthropic.com/v1',
            '--model',
            'claude-haiku-4-5',
            '--temperature',
            '0.8',
        },
        filetypes = { 'markdown', 'text' },
        root_markers = { '.git' },
    },
}
