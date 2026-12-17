local distPath = vim.fn.stdpath('data') .. '/lazy/whatsapp.nvim/dist'

local whatsappFiletypes = { 'whatsapp', 'whatsapp-chats', 'whatsapp-compose' }

-- Same motion scheme as the global one in keymaps.lua: j/k/l/ç -> left/up/down/right.
local motionKeymaps = {
    ['j'] = '<Left>',
    ['k'] = '<Up>',
    ['l'] = '<Down>',
    ['<Char-231>'] = '<Right>',
}

local function applyMotionKeymaps(buffer)
    for lhs, rhs in pairs(motionKeymaps) do
        vim.keymap.set('n', lhs, rhs, {
            buffer = buffer,
            nowait = true,
            silent = true,
            desc = 'Motion ' .. rhs,
        })
    end
end

local function focusChatPane()
    local state = require('whatsapp.state')

    if state.win_valid('chat') then
        vim.api.nvim_set_current_win(state.wins.chat)
    end
end

-- The plugin opens a conversation with <CR>; feed that mapping so the archived
-- and filter behaviour it carries stays intact, then follow the conversation
-- into the chat pane. Rows without a jid only cycle the filter, so they keep
-- the cursor in the list.
local function openConversation()
    local onConversation = require('whatsapp.ui.list').jid_under_cursor() ~= nil

    vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes('<CR>', true, false, true), 'mx', false)

    if onConversation then
        vim.schedule(focusChatPane)
    end
end

local function applyOpenConversationKeymap(buffer)
    vim.keymap.set('n', 'n', openConversation, {
        buffer = buffer,
        nowait = true,
        silent = true,
        desc = 'Open conversation and focus it',
    })
end

local function applyKeymaps(buffer)
    if not vim.api.nvim_buf_is_valid(buffer) then
        return
    end

    applyMotionKeymaps(buffer)

    if vim.bo[buffer].filetype == 'whatsapp-chats' then
        applyOpenConversationKeymap(buffer)
    end
end

return {
    'dwmkerr/whatsapp.nvim',
    build = 'make build',
    config = function()
        vim.opt.rtp:append(distPath)
        require('whatsapp').setup()

        -- rtp is appended after Neovim has already sourced every plugin/ script,
        -- so the :WhatsApp command has to be registered explicitly.
        vim.cmd.source(distPath .. '/plugin/whatsapp.lua')

        -- The panes set their filetype before registering their own buffer-local
        -- keymaps, so overriding them has to wait until that has finished.
        vim.api.nvim_create_autocmd('FileType', {
            pattern = whatsappFiletypes,
            callback = function(event)
                vim.schedule(function()
                    applyKeymaps(event.buf)
                end)
            end,
        })
    end,
}
