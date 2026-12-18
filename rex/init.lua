-- Migrated from ~/.tmux.conf. The tmux prefix is ctrl+b.

-- Press the prefix twice to send ctrl+b to the program in the pane.
rex.bind("ctrl+b>ctrl+b", "pane.send_key", { key = "ctrl+b" })

-- Splits
rex.bind("ctrl+b>shift+\\", "pane.split", { direction = "right" })
rex.bind("ctrl+b>-", "pane.split", { direction = "down" })

-- Pane focus, without the prefix
rex.bind("ctrl+shift+left", "pane.focus", { direction = "left" })
rex.bind("ctrl+shift+right", "pane.focus", { direction = "right" })
rex.bind("ctrl+shift+up", "pane.focus", { direction = "up" })
rex.bind("ctrl+shift+down", "pane.focus", { direction = "down" })
