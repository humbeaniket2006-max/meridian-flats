# Let Claude Code control Godot on your computer

This uses the free Godot MCP server (github.com/Coding-Solo/godot-mcp, MIT). You need Godot 4.8 and Node.js 18 or newer.

    claude mcp add godot -e GODOT_PATH=/path/to/godot -- npx @coding-solo/godot-mcp

Restart Claude Code in this folder. It can then open the editor, run the game and read its error output.

On a Mac, GODOT_PATH is usually `/Applications/Godot.app/Contents/MacOS/Godot`.
