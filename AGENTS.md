# Roblox Project (FishTheFishies) - Information for AI Agents

Welcome! This repository has been structured using [Rojo](https://rojo.space/) so that you (and other AI agents) can easily read, search, edit, and understand the Roblox game's codebase in your native environment (IDE).

## Codebase Architecture & Structure

All game scripts are located inside the `src/` directory, mapped to standard Roblox services using `default.project.json`:

* **`src/Workspace/`** - Contains spatial-dependent and procedural generation scripts.
  * `FishingSpawnIsle/ProceduralGeneration/` - Procedural mesh generation for islands using Constructive Solid Geometry.
  * `StoneTurtleSellZone/ProceduralGeneration/` - Generation of the sell zone.
  * `ShipwreckBeachShop/ProceduralGeneration/` - Shop setup and model generation.
* **`src/ReplicatedStorage/`** - Shared code accessible to both Client and Server.
  * `FishData.lua` - Registry of all catchable fish, weights, values, and rarities.
  * `RodData.lua` - Database of rods, their stats (power, luck, cost), and properties.
  * `FishingGui.client.lua` - Handles the core client-side fishing UI triggers.
* **`src/ServerScriptService/`** - Server-side authoritative logic.
  * `FishingServer.server.lua` - The core engine for player saving/loading, validating casts, selling fish, shop transactions, and security checks.
  * `PlayerDataManager.lua` - Manages players' coins, inventory, equipped rods, and database serialization/saving.
* **`src/StarterPlayer/StarterPlayerScripts/`** - Client-side UI and input handlers.
  * `FishingClient.client.lua` - Coordinates fishing mini-games, client animations, casting input, and HUD events.
  * `FishingUI_Complete_System.lua` - Renders inventory, fish dex, settings, and general styling dynamically on the client.
  * `FishingAnimation.lua` - Manages character/fishing rod rigging and local animations.

## How to Edit and Contribute

1. **Do not modify `FishTheFishies.rbxl` or `FishTheFishies.rbxlx` directly.** These are binary/xml Roblox place files.
2. **Make your changes in `src/`:** Since Rojo maps these files to Roblox Studio, edit the files inside `src/`.
3. If you want to sync your changes back to the Roblox Studio:
   - Use Rojo (`rojo serve` or using Rojo's VS Code extension) to sync your changes live with Roblox Studio.
   - If needed, the Python script `extract.py` was used to convert the place file to this workspace, but the main source of truth is now `src/`.
