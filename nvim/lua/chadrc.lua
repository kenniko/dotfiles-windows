-- This file needs to have same structure as nvconfig.lua 
-- https://github.com/NvChad/ui/blob/v3.0/lua/nvconfig.lua
-- Please read that file to know all available options :( 

---@type ChadrcConfig
local M = {}

M.base46 = {
  theme = "gatekeeper",
  transparency = true,

  changed_themes = {
    gatekeeper = {
      base_30 = {
        white = "#eae0e1",
        red = "#e63946",
        baby_pink = "#ff758f",
        pink = "#ff4d6d",
        green = "#c94a5a",
        vibrant_green = "#e63946",
        nord_blue = "#e63946",
        blue = "#d95d69",
        yellow = "#f4978e",
        sun = "#f28482",
        purple = "#b5485d",
        dark_purple = "#8f2d3c",
        teal = "#d88c9a",
        cyan = "#f2b5b8",
        folder_bg = "#d95d69",
      },
    },
  },

  hl_override = {
    Normal = { fg = "#eae0e1", bg = "NONE" },
    NormalNC = { fg = "#cfc2c4", bg = "NONE" },
    NormalFloat = { fg = "#eae0e1", bg = "NONE" },
    SignColumn = { bg = "NONE" },
    EndOfBuffer = { bg = "NONE" },
    MsgArea = { fg = "#eae0e1", bg = "NONE" },
    FloatBorder = { fg = "#e63946", bg = "NONE" },
    WinSeparator = { fg = "#4a1920", bg = "NONE" },

    -- Editor & kursor
    LineNr = { fg = "#6e4b50", bg = "NONE" },
    CursorLine = { bg = "#2a1216" },
    CursorLineNr = { fg = "#e63946", bold = true, bg = "NONE" },
    Visual = { bg = "#4a1920" },

    -- Sintaksis kode (Crimson / Rose / Champagne)
    Comment = { fg = "#7a5459", italic = true },
    ["@comment"] = { fg = "#7a5459", italic = true },
    Keyword = { fg = "#e63946", bold = true },
    ["@keyword"] = { fg = "#e63946", bold = true },
    ["@keyword.function"] = { fg = "#e63946", bold = true },
    ["@keyword.return"] = { fg = "#e63946", bold = true },
    Conditional = { fg = "#e63946" },
    Repeat = { fg = "#e63946" },
    Function = { fg = "#ff758f" },
    ["@function"] = { fg = "#ff758f" },
    ["@function.call"] = { fg = "#ff758f" },
    String = { fg = "#f2b5b8" },
    ["@string"] = { fg = "#f2b5b8" },
    Identifier = { fg = "#eae0e1" },
    ["@variable"] = { fg = "#eae0e1" },
    ["@property"] = { fg = "#d88c9a" },
    Type = { fg = "#e5989b" },
    ["@type"] = { fg = "#e5989b" },
    Number = { fg = "#f4978e" },
    ["@number"] = { fg = "#f4978e" },
    Boolean = { fg = "#f4978e" },
    ["@boolean"] = { fg = "#f4978e" },
    Operator = { fg = "#d95d69" },
    Delimiter = { fg = "#9e767b" },

    -- Sidebar NvimTree & Telescope
    NvimTreeNormal = { fg = "#dfd0d2", bg = "NONE" },
    NvimTreeNormalNC = { fg = "#dfd0d2", bg = "NONE" },
    NvimTreeFolderIcon = { fg = "#d95d69" },
    NvimTreeFolderName = { fg = "#dfd0d2" },
    NvimTreeOpenedFolderName = { fg = "#ff758f", bold = true },
    TelescopeNormal = { fg = "#eae0e1", bg = "NONE" },
    TelescopeBorder = { fg = "#e63946", bg = "NONE" },
  },
}

return M