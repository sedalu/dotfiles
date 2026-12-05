-- Rex config, deployed to ~/.config/rex/init.lua.
-- Check it with `rex config check`; apply it with `rex config reload`.
-- Only key bindings live here:
-- font, theme, and the Option key are app settings, not init.lua keys.

-- Tabs, as in ghostty/config.
-- These four keys replace Rex defaults:
-- cmd+left and cmd+right sent line start and end to the shell,
-- and cmd+shift+left and cmd+shift+right split the pane left and right.
-- cmd+d and cmd+shift+d still split right and down.
rex.bind("cmd+left", "client.tab.previous")
rex.bind("cmd+right", "client.tab.next")
rex.bind("cmd+shift+left", "client.tab.move.backward")
rex.bind("cmd+shift+right", "client.tab.move.forward")
