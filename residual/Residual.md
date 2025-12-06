## Residual (ARM Java Port for PortMaster)

This is a PortMaster package for **Residual**, using the official **Linux** release from GOG but running the game on a **native ARM64 Java runtime** instead of emulating x86.

### Requirements

- A device supported by PortMaster (e.g. RG34XXSP with muOS)
- PortMaster installed
- An ARM64 Java runtime (OpenJDK 11/17, aarch64)
- A legal copy of Residual on GOG (Linux version)
- (Recommended) `Westonpack 0.2` runtime installed for X11/OpenGL support

### Installation

1. On PC, install **Residual (Linux)** from GOG.
2. Copy `residual.jar` and the `app/` folder into:

   `ports/residual/gamedata/`

3. Download an ARM64 OpenJDK/JRE (e.g. Temurin / Adoptium) and extract it into:

   `ports/residual/jre/`

   so you have `ports/residual/jre/bin/java`.

4. In PortMaster, open **Runtime Manager** and install `Westonpack 0.2` (optional but recommended).
5. Run **Residual** from the Ports menu.

### Notes

All game code and assets remain the property of Orangepixel.

PortMaster launcher and packaging by **YourNameHere**.
