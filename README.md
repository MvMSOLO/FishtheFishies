# FishTheFishies

A Roblox fishing game codebase exported and structured with [Rojo](https://rojo.space/) so that AI agents and developers can easily read, modify, and work with the codebase externally.

## Repository Setup & Structure

The repository contains the original place files (`FishTheFishies.rbxl` and `FishTheFishies.rbxlx`) along with the extracted source directory:

* **`src/`**: Contains the extracted `.lua`, `.client.lua`, and `.server.lua` files under their respective Roblox service directories.
* **`default.project.json`**: Rojo project configuration file.
* **`extract.py`**: A Python utility script to parse and export scripts from the XML place file (`.rbxlx`) to the `src/` folder.
* **`AGENTS.md`**: Architectural explanation and guidelines specifically tailored for AI agents to help them navigate and understand this game's mechanics.

## Working with the Project

Since the project is structured with Rojo, you can easily open this folder in standard IDEs (like VS Code, Cursor, etc.).

For more detailed mapping and technical architectural information, please refer to [AGENTS.md](./AGENTS.md).
