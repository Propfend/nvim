local image_formats = { 'png', 'jpg', 'jpeg', 'gif', 'webp', 'avif', 'svg', 'bmp' }
local video_formats = { 'mp4', 'webm', 'mov', 'mkv', 'avi' }
local document_formats = { 'pdf' }
local source_formats = {
    'rs',
    'lua',
    'js',
    'jsx',
    'ts',
    'tsx',
    'json',
    'toml',
    'yaml',
    'yml',
    'md',
    'txt',
    'nix',
    'tf',
    'p4',
    'ino',
    'c',
    'h',
    'cpp',
    'go',
    'py',
    'sh',
    'css',
    'html',
    'rhai',
    'vim',
}

local function has_format(formats, file_path)
    local extension = file_path:match('%.(%w+)$')

    return extension ~= nil and vim.list_contains(formats, extension:lower())
end

local function read_source_file(file_path)
    local absolute_file_path = vim.fs.joinpath(vim.fn.expand('%:p:h'), file_path)

    if not has_format(source_formats, file_path) or vim.fn.filereadable(absolute_file_path) == 0 then
        return nil
    end

    return table.concat(vim.fn.readfile(absolute_file_path), '\n')
end

local function markdown_destination(file_path)
    if file_path:find(' ', 1, true) then
        return ('<%s>'):format(file_path)
    end

    return file_path
end

local function markdown_template(context)
    local source_content = read_source_file(context.file_path)

    if source_content then
        return ('```%s\n%s\n```'):format(vim.filetype.match({ filename = context.file_path }) or '', source_content)
    end

    if has_format(video_formats, context.file_path) then
        return ('<video src="%s" controls></video>'):format(context.file_path)
    end

    if has_format(image_formats, context.file_path) then
        return ('![%s](%s)'):format(context.cursor, markdown_destination(context.file_path))
    end

    return ('[%s](%s)'):format(context.file_name, markdown_destination(context.file_path))
end

local function plain_template(context)
    return read_source_file(context.file_path) or context.file_path
end

local function neo_tree_target_directory()
    local state = require('neo-tree.sources.manager').get_state_for_window()
    local node = state and state.tree:get_node()

    if not node then
        return vim.fn.getcwd()
    end

    if node.type == 'directory' then
        return node.path
    end

    return vim.fs.dirname(node.path)
end

local function neo_tree_template(context)
    local source_path = vim.fs.abspath(context.file_path)
    local destination_path = vim.fs.joinpath(neo_tree_target_directory(), context.file_name)

    if source_path ~= destination_path then
        local copied, copy_error = vim.uv.fs_copyfile(source_path, destination_path, { excl = true, ficlone = false, ficlone_force = false })

        if not copied then
            vim.notify('img-clip: ' .. copy_error, vim.log.levels.ERROR)

            return ''
        end
    end

    vim.schedule(function()
        require('neo-tree.sources.manager').refresh('filesystem')
    end)

    return ''
end

return {
    'HakonHarnes/img-clip.nvim',
    event = 'VeryLazy',
    opts = {
        default = {
            formats = vim.iter({ image_formats, video_formats, document_formats, source_formats }):flatten():totable(),
            template = plain_template,
            drag_and_drop = {
                enabled = function()
                    return vim.bo.modifiable or vim.bo.filetype == 'neo-tree'
                end,
                insert_mode = true,
            },
        },
        filetypes = {
            markdown = {
                url_encode_path = false,
                template = markdown_template,
            },
            ['neo-tree'] = {
                dir_path = neo_tree_target_directory,
                template = neo_tree_template,
            },
        },
    },
}
