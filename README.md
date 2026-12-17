<div align="center">

# 🤝 KD-Carry

**Carry, piggyback, take hostage and crawl. Smooth, synced and 0.00 ms when idle.**

Pick someone up over your shoulder, give a friend a piggyback, grab a hostage with a pistol, or drop to the ground and crawl around with a full prone system.

![FiveM](https://img.shields.io/badge/FiveM-cerulean-f40552?style=flat-square)
![Lua](https://img.shields.io/badge/Lua-5.4-2C2D72?style=flat-square&logo=lua)
![Standalone](https://img.shields.io/badge/standalone-no%20dependencies-1e1e1e?style=flat-square)
![QBox](https://img.shields.io/badge/QBox-works-6c5ce7?style=flat-square)
![QBCore](https://img.shields.io/badge/QBCore-works-d63031?style=flat-square)
![ESX](https://img.shields.io/badge/ESX-works-0984e3?style=flat-square)
![License](https://img.shields.io/badge/license-MIT-green?style=flat-square)

<!-- Add a short clip here, e.g. docs/images/preview.gif -->

</div>

---

## ✨ Features

### 🧍 Crawl
- **A real prone system.** Press **Z** to lie down, then **W / S** to crawl forward and back, **A / D** to turn and **SPACE** to roll onto your back and crawl that way.
- **Dive into it.** Press Z while running and you dive forward onto the ground.
- **Moves with the animation.** Every stroke uses GTA's own crawl animation and its root motion. You never slide or teleport, it works on slopes, and other players see exactly what you see.
- **Gets up properly** with a get-up animation instead of snapping to standing.
- **Stops by itself** if you die, ragdoll, fall, swim or end up in a vehicle.

### 🏋️ Carry & piggyback
- **/carry** puts the closest player over your shoulder. **/piggyback** puts them on your back.
- **They have to say yes.** The other player gets a prompt and accepts with **Y** or declines with **U**.
- **Either of you can stop it** with **X**. You are put down next to the carrier, never inside a wall.
- **No sprinting, jumping or getting into cars** while carrying (configurable).

### 🔫 Take hostage
- **/hostage** with a pistol in your hand grabs the closest player.
- **G** lets them go with a shove. **H** shoots them (can be turned off).
- **The hostage can't walk away.** They only get out if you let go or something happens to you.
- **Drop your gun, die or ragdoll** and the hostage is released automatically.

### ⚙️ Everything else
- **Server-checked.** The server pairs the players and checks distance, cooldown and that nobody is busy, so a modded client can't attach itself to someone.
- **Players pick their own keys** in ESC → Settings → Key Bindings → FiveM.
- **Danish and English** included. Uses ox_lib notifications if you have it, GTA's feed if not.
- **Exports and state bags** so other scripts (ambulance, police, inventory) can check or stop it.
- **0.00 ms idle.** No loop runs unless you're crawling, carrying or being carried.

---

## 📦 Requirements

Nothing. OneSync is recommended (it is on by default) so the server can check distances.

---

## 🚀 Installation

1. **Download** the [latest release](../../releases/latest) and extract it.
2. Rename the folder to `kd_carry` if needed and drop it into your `resources` folder.
3. Add it to your `server.cfg`:
   ```cfg
   ensure kd_carry
   ```
4. Restart your server. That's it.

> [!TIP]
> Already running another carry or crawl script? Remove it first, so two scripts don't fight over the same animations.

---

## 🎮 Commands & keys

| Action | Command | Default key |
|---|---|---|
| Crawl (lie down / get up) | `/crawl` · `/kravl` | **Z** |
| Carry | `/carry` · `/baer` | |
| Piggyback | `/piggyback` · `/nakke` | |
| Take hostage | `/hostage` · `/gidsel` | |
| Put down / get off | type the command again | **X** |
| Accept / decline request | | **Y** / **U** |
| Let the hostage go | | **G** |
| Shoot the hostage | | **H** |

**While crawling:** W / S crawl, A / D turn, SPACE roll over.

---

## ⚙️ Configuration

Everything is in [`config.lua`](config.lua):

```lua
Config.Locale = 'da'        -- 'da' or 'en'
Config.Notify = 'auto'      -- 'auto' | 'ox' | 'native'

Config.Commands = {
    carry     = { 'carry', 'baer' },
    piggyback = { 'piggyback', 'nakke' },
    hostage   = { 'hostage', 'gidsel' },
    crawl     = { 'crawl', 'kravl' },
}

Config.MaxDistance    = 2.0   -- metres to the closest player
Config.RequestTimeout = 10    -- seconds
Config.Cooldown       = 3     -- seconds between requests

Config.Hostage = {
    AllowKill = true,
    WeaponGroups = { [`GROUP_PISTOL`] = true },
    Weapons = {},             -- e.g. [`WEAPON_MICROSMG`] = true
}

Config.Crawl = {
    TurnSpeed = 75.0,         -- degrees per second
    Dive      = true,         -- dive when running
}
```

Each mode in `Config.Modes` has its own animations, attach offsets and the settings `consent`, `carriedStop` and `sprint`, so you can make carrying need no consent or let the carrier sprint.

---

## 🔌 For developers

**Client exports**

```lua
exports.kd_carry:IsCrawling()   -- true / false
exports.kd_carry:IsBusy()       -- crawling, carrying or being carried
exports.kd_carry:GetState()     -- nil or { mode = 'carry', role = 'carrier' | 'carried', partner = serverId }
exports.kd_carry:StopAll()      -- stop crawling and end any carry / hostage
```

**State bags** (readable on the server and by other clients)

```lua
Player(src).state.crawling      -- true / false
Player(src).state.kd_carry      -- 'carry:carrier', 'hostage:carried', ... or false
```

Useful for blocking inventories, phones or handcuffs while someone is carried.

---

## ❓ FAQ

<details>
<summary><b>The carried player floats a bit / is offset</b></summary>

Some ped models are bigger or smaller than the default. Tune `attach` (x, y, z) for that mode in `Config.Modes`.
</details>

<details>
<summary><b>Can I carry dead or downed players?</b></summary>

Not without consent by default, because downed players can't press Y. Set `consent = false` for `carry` in `Config.Modes` if your server wants that. How well it looks depends on your ambulance script's death animation.
</details>

<details>
<summary><b>Z expands my minimap</b></summary>

Z is GTA's minimap key as well. Change the crawl key in ESC → Settings → Key Bindings → FiveM → *Crawl*, or change `Config.Keys.crawl` before players join.
</details>

<details>
<summary><b>Can I crawl with a weapon?</b></summary>

No. Shooting and aiming are blocked while lying down, so crawling can't be used to shoot from the ground under cover.
</details>

---

## 📝 License

[MIT](LICENSE). Use it, modify it, ship it. Credit is appreciated but not required.

<div align="center">

If you like it, a ⭐ on GitHub is much appreciated!

Questions, ideas or bugs? Join us on **[discord.gg/komadev](https://discord.gg/komadev)**

<sub>Made by <a href="https://komadev.dk">Koma Development</a> · <a href="https://discord.gg/komadev">discord.gg/komadev</a></sub>

</div>

## What's new in 1.0.1

- Built-in update check: the server console and admins are told when a new version is out
