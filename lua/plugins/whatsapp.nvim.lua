return {
    'dwmkerr/whatsapp.nvim',
    build = 'make build',
    config = function()
        vim.opt.rtp:append(vim.fn.stdpath('data') .. '/lazy/whatsapp.nvim/dist')
        require('whatsapp').setup()
    end,
}
