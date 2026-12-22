local function augroup(name)
  return vim.api.nvim_create_augroup("user_" .. name, { clear = true })
end

-- Auto create dir when saving a file
vim.api.nvim_create_autocmd({ "BufWritePre" }, {
  group = augroup("auto_create_dir"),
  callback = function(event)
    if event.match:match("^%w%w+:[\\/][\\/]") then
      return
    end
    local file = vim.uv.fs_realpath(event.match) or event.match
    vim.fn.mkdir(vim.fn.fnamemodify(file, ":p:h"), "p")
  end,
})

-- File changed outside? Reload instead of silently going stale.
vim.api.nvim_create_autocmd({ "FocusGained", "TermClose", "TermLeave" }, {
  group = augroup("checktime"),
  callback = function()
    if vim.o.buftype ~= "nofile" then
      vim.cmd("checktime")
    end
  end,
})

-- Rebalance splits when the terminal is resized
vim.api.nvim_create_autocmd("VimResized", {
  group = augroup("resize_splits"),
  callback = function()
    local current_tab = vim.fn.tabpagenr()
    vim.cmd("tabdo wincmd =")
    vim.cmd("tabnext " .. current_tab)
  end,
})

-- Close help/list buffers with q
vim.api.nvim_create_autocmd("FileType", {
  group = augroup("close_with_q"),
  pattern = { "help", "qf", "man", "checkhealth", "dap-float", "nvim-undotree" },
  callback = function(event)
    vim.bo[event.buf].buflisted = false
    vim.keymap.set("n", "q", "<cmd>close<cr>", { buffer = event.buf, silent = true, desc = "Close" })
  end,
})

-- Wrap + spell in prose files
vim.api.nvim_create_autocmd("FileType", {
  group = augroup("wrap_spell"),
  pattern = { "gitcommit", "markdown", "text" },
  callback = function()
    vim.opt_local.wrap = true
    vim.opt_local.spell = true
  end,
})

-- No comment leader on o/O. The ftplugins add "o" back, so it is removed per buffer
-- (the FileType autocmds of the ftplugins run before this one).
vim.api.nvim_create_autocmd("FileType", {
  group = augroup("formatoptions"),
  callback = function()
    vim.opt_local.formatoptions:remove({ "o" })
  end,
})

vim.api.nvim_create_autocmd("FileType", {
  group = augroup("astro_keywords"),
  pattern = "astro",
  callback = function()
    vim.opt_local.iskeyword:remove("-")
  end,
})

-- Highlight yanked text
vim.api.nvim_create_autocmd("TextYankPost", {
  group = augroup("highlight_yank"),
  callback = function()
    vim.hl.on_yank()
  end,
})

-- Restore cursor to last known position when reopening a file
vim.api.nvim_create_autocmd("BufReadPost", {
  group = augroup("last_loc"),
  callback = function(event)
    local exclude = { "gitcommit" }
    local buf = event.buf
    if vim.tbl_contains(exclude, vim.bo[buf].filetype) or vim.b[buf].last_loc then
      return
    end
    vim.b[buf].last_loc = true
    local mark = vim.api.nvim_buf_get_mark(buf, '"')
    local lcount = vim.api.nvim_buf_line_count(buf)
    if mark[1] > 0 and mark[1] <= lcount then
      pcall(vim.api.nvim_win_set_cursor, 0, mark)
    end
  end,
})

-- Terminal: Esc leaves terminal mode; in lazygit it closes the window.
vim.api.nvim_create_autocmd("TermOpen", {
  group = augroup("term_esc"),
  callback = function(event)
    if vim.bo[event.buf].filetype == "lazygit" or vim.api.nvim_buf_get_name(event.buf):match("lazygit") then
      vim.keymap.set("t", "<Esc>", "<cmd>close<CR>", { buffer = event.buf, silent = true, desc = "Close lazygit" })
    else
      vim.keymap.set("t", "<Esc>", [[<C-\><C-n>]], { buffer = event.buf, desc = "Exit terminal mode" })
    end
  end,
})

-- LSP keymaps. Neovim 0.11+ already ships grr/gra/grn/gri/grt and K as
-- defaults; only what goes beyond that lives here. Do not map a bare `gr` -- that
-- is buffer-local and would make the global gr* defaults unreachable.
vim.api.nvim_create_autocmd("LspAttach", {
  group = augroup("lsp_attach"),
  callback = function(args)
    local map = function(mode, lhs, rhs, desc)
      vim.keymap.set(mode, lhs, rhs, { buffer = args.buf, silent = true, desc = desc })
    end

    map("n", "gd", vim.lsp.buf.definition, "Goto definition")
    map("n", "gD", vim.lsp.buf.declaration, "Goto declaration")
    map("n", "gI", vim.lsp.buf.implementation, "Goto implementation")
    map("n", "<leader>cr", vim.lsp.buf.rename, "Rename")
    map({ "n", "v" }, "<leader>ca", vim.lsp.buf.code_action, "Code action")
    map("n", "<leader>cd", vim.diagnostic.open_float, "Line diagnostics")
    map("n", "<leader>cD", vim.lsp.buf.type_definition, "Type definition")
    map("n", "<leader>cl", "<cmd>checkhealth vim.lsp<cr>", "LSP info")

    local client = vim.lsp.get_client_by_id(args.data.client_id)
    -- Do not also run ESLint fixes synchronously on every save:
    -- conform does the formatting; ESLint fixes stay available manually through
    -- code actions and so never block a `:wq`.
    -- Inlay hints (types/parameter names in the code) on by default; <leader>uh toggles for all buffers (vim.g.inlay_hints).
    -- Exception: buffers with Blockman on (it does not get along with inlay hints, see ui.lua).
    if client and client:supports_method("textDocument/inlayHint") and vim.g.inlay_hints ~= false and not vim.b[args.buf].block_on then
      vim.lsp.inlay_hint.enable(true, { bufnr = args.buf })
    end
    if client and client:supports_method("textDocument/documentHighlight") then
      local group = vim.api.nvim_create_augroup("user_lsp_highlight_" .. args.buf, { clear = true })
      vim.api.nvim_create_autocmd({ "CursorHold", "CursorHoldI" }, {
        group = group,
        buffer = args.buf,
        callback = vim.lsp.buf.document_highlight,
      })
      vim.api.nvim_create_autocmd({ "CursorMoved", "CursorMovedI" }, {
        group = group,
        buffer = args.buf,
        callback = vim.lsp.buf.clear_references,
      })
      vim.api.nvim_create_autocmd("LspDetach", {
        group = augroup("lsp_detach_" .. args.buf),
        buffer = args.buf,
        callback = function()
          vim.lsp.buf.clear_references()
          pcall(vim.api.nvim_del_augroup_by_name, "user_lsp_highlight_" .. args.buf)
        end,
      })
    end
  end,
})

-- Caps Lock acts as Escape only while Neovim has the focus: Hyprland's keyboard
-- option is switched on focus changes, everywhere else the key stays Caps Lock.
if vim.env.HYPRLAND_INSTANCE_SIGNATURE and vim.fn.executable("hyprctl") == 1 then
  local focused = false

  local function set_caps(option, wait)
    local lua = ('hl.config({ input = { kb_options = "%s" } })'):format(option)
    local ok, job = pcall(vim.system, { "hyprctl", "eval", lua }, { text = true })
    if ok and wait then
      job:wait(500)
    end
  end

  local function caps_escape_after(ms)
    vim.defer_fn(function()
      if focused then
        set_caps("caps:escape")
      end
    end, ms)
  end

  vim.api.nvim_create_autocmd({ "VimEnter", "FocusGained", "VimResume" }, {
    group = augroup("caps_escape_on"),
    callback = function()
      if #vim.api.nvim_list_uis() == 0 then
        return
      end
      focused = true
      -- Wait a moment, so another Neovim that just lost the focus resets the option first.
      caps_escape_after(80)
    end,
  })

  -- Saving a Hyprland file makes Hyprland reload its config, and that drops the option.
  vim.api.nvim_create_autocmd("BufWritePost", {
    group = augroup("caps_escape_reload"),
    pattern = "*/hypr/*.lua",
    callback = function()
      caps_escape_after(500)
    end,
  })

  vim.api.nvim_create_autocmd({ "FocusLost", "VimSuspend", "VimLeavePre" }, {
    group = augroup("caps_escape_off"),
    callback = function(event)
      if focused then
        focused = false
        set_caps("", event.event ~= "FocusLost")
      end
    end,
  })
end
