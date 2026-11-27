return {
  {
    "nvim-orgmode/orgmode",
    event = "VeryLazy",
    ft = { "org" },
    dependencies = {
      "akinsho/org-bullets.nvim",
    },
    config = function()
      local orgmode = require("orgmode")

      orgmode.setup({
        org_agenda_files = "~/Documents/notes/orgfiles/**/*",
        org_default_notes_file = "~/Documents/notes/orgfiles/refile.org",
        org_log_done = "time",
      })

      require("org-bullets").setup()

      -- Define custom highlight groups once
      local function define_org_groups()
        vim.api.nvim_set_hl(0, "OrgCustomTodo", { fg = "#fab387", bold = true })
        vim.api.nvim_set_hl(0, "OrgCustomDone", { fg = "#a6e3a1", bold = true })
        vim.api.nvim_set_hl(0, "OrgDoneLine", { strikethrough = true, fg = "#6c7086" })
      end
      define_org_groups()
      vim.api.nvim_create_autocmd("ColorScheme", { callback = define_org_groups })

      -- Highlight every custom keyword + strike through completed heading text
      local function apply_todo_highlights(bufnr)
        for _, m in ipairs(vim.fn.getmatches()) do
          if m.group == "OrgCustomTodo" or m.group == "OrgCustomDone" or m.group == "OrgDoneLine" then
            pcall(vim.fn.matchdelete, m.id)
          end
        end

        -- Always strike through text after built-in DONE (priority 5 keeps DONE keyword green)
        vim.fn.matchadd("OrgDoneLine", [[^\*\+\s\+DONE\>\s*\zs.*$]], 5)

        local lines = vim.api.nvim_buf_get_lines(bufnr, 0, 15, false)
        for _, line in ipairs(lines) do
          local raw = line:match("^#%+[Tt][Oo][Dd][Oo]:%s*(.+)$")
          if raw then
            local before_pipe, after_pipe = raw:match("^(.-)%s*|%s*(.*)$")
            if not before_pipe then
              before_pipe, after_pipe = raw, ""
            end

            for word in before_pipe:gmatch("%S+") do
              if word ~= "TODO" then
                vim.fn.matchadd("OrgCustomTodo", [[^\*\+\s\+\zs]] .. vim.fn.escape(word, [[\.*$^~[]]) .. [[\ze\>]], 10)
              end
            end

            for word in after_pipe:gmatch("%S+") do
              if word ~= "DONE" then
                local esc = vim.fn.escape(word, [[\.*$^~[]])
                vim.fn.matchadd("OrgCustomDone", [[^\*\+\s\+\zs]] .. esc .. [[\ze\>]], 10)
                vim.fn.matchadd("OrgDoneLine", [[^\*\+\s\+]] .. esc .. [[\>\s*\zs.*$]], 5)
              end
            end
          end
        end
      end

      vim.api.nvim_create_autocmd("FileType", {
        pattern = "org",
        callback = function(ev)
          local bufnr = ev.buf
          apply_todo_highlights(bufnr)

          vim.api.nvim_create_autocmd({ "BufEnter", "BufWritePost" }, {
            buffer = bufnr,
            callback = function()
              apply_todo_highlights(bufnr)
            end,
          })

          local opts = { buffer = bufnr, silent = true }
          vim.keymap.set("n", "<Leader>os", function()
            orgmode.action("org_mappings.todo_next_state")
          end, vim.tbl_extend("force", opts, { desc = "org next todo state" }))

          vim.keymap.set("n", "<Leader>oS", function()
            orgmode.action("org_mappings.todo_prev_state")
          end, vim.tbl_extend("force", opts, { desc = "org prev todo state" }))

          vim.keymap.set("n", "<Leader>o#", function()
            orgmode.action("org_mappings.update_statistics_cookie")
          end, vim.tbl_extend("force", opts, { desc = "org update statistics cookie" }))

          vim.keymap.set("n", "<Leader>oc", function()
            orgmode.action("org_mappings.toggle_checkbox")
          end, vim.tbl_extend("force", opts, { desc = "org toggle checkbox" }))

          -- Force noice.nvim / cmdline to display the agenda menu reliably every time
          vim.keymap.set("n", "<Leader>oa", function()
            vim.notify(
              "a: Agenda for current week or day\n"
                .. "t: List of all TODO entries\n"
                .. "m: Match a TAGS/PROP/TODO query\n"
                .. "M: Like m, but only TODO entries\n"
                .. "s: Search for keywords\n"
                .. "q: Quit",
              vim.log.levels.INFO,
              { title = "Org Agenda" }
            )
            vim.schedule(function()
              orgmode.action("agenda.prompt")
            end)
          end, vim.tbl_extend("force", opts, { desc = "org agenda" }))
        end,
      })
    end,
  },
}
