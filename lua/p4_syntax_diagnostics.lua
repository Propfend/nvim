local namespace = vim.api.nvim_create_namespace('p4_syntax_diagnostics')

local function describe_syntax_error(node)
    if node:missing() then
        return 'Missing ' .. node:type()
    end

    return 'Syntax error'
end

local function collect_syntax_errors(node, diagnostics)
    if node:type() == 'ERROR' or node:missing() then
        local start_row, start_col, end_row, end_col = node:range()
        table.insert(diagnostics, {
            lnum = start_row,
            col = start_col,
            end_lnum = end_row,
            end_col = end_col,
            severity = vim.diagnostic.severity.ERROR,
            source = 'tree-sitter-p4',
            message = describe_syntax_error(node),
        })

        return
    end

    for child in node:iter_children() do
        collect_syntax_errors(child, diagnostics)
    end
end

local function publish_syntax_errors(buffer)
    local parser = vim.treesitter.get_parser(buffer, 'p4', { error = false })
    if not parser then
        return
    end

    local diagnostics = {}
    collect_syntax_errors(parser:parse()[1]:root(), diagnostics)
    vim.diagnostic.set(namespace, buffer, diagnostics)
end

vim.api.nvim_create_autocmd('FileType', {
    pattern = 'p4',
    callback = function(args)
        publish_syntax_errors(args.buf)

        vim.api.nvim_create_autocmd({ 'TextChanged', 'InsertLeave' }, {
            buffer = args.buf,
            callback = function()
                publish_syntax_errors(args.buf)
            end,
        })
    end,
})
