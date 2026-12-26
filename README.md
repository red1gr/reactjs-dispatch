# RD-DISPATCH SCRIPT

[![GitHub license](https://img.shields.io/github/license/red1gr/reactjs-dispatch?style=for-the-badge&logo=apache&logoColor=white)](LICENSE)

## OVERVIEW

RD-Dispatch is a dispatch system for QBCore-based FiveM servers. It detects crimes and emergencies, sends alerts to police and EMS with a React interface, and marks each call on the map.

## FEATURES

- **Automatic Alerts:** Shooting, speeding, fights, car theft, explosions and downed players.
- **Emergency Calls:** `/911` and `/311`, with anonymous versions `/911a` and `/311a`.
- **Alert Cards:** A draggable React card with street, vehicle, plate and caller details.
- **Screenshots:** Uploaded to Fivemanage (now Arkser) by the server. Alerts arrive first, pictures follow.
- **Map Blips:** One blip per call, with its own sprite, colour and duration.
- **Dispatch Menu:** A list of recent calls with one-click waypoints.
- **No Dispatch Zones:** Areas where shooting does not send alerts.
- **Server Checks:** Cooldowns, job filtering and validation of incoming alerts.

## TECH STACK

[![Lua](https://img.shields.io/badge/Lua-5.4-2C2D72.svg?style=for-the-badge&logo=lua&logoColor=white)](https://www.lua.org/)
[![React](https://img.shields.io/badge/React-19-61DAFB.svg?style=for-the-badge&logo=react&logoColor=black)](https://react.dev/)
[![Vite](https://img.shields.io/badge/Vite-6-646CFF.svg?style=for-the-badge&logo=vite&logoColor=white)](https://vite.dev/)
[![JavaScript](https://img.shields.io/badge/JavaScript-ES6-F7DF1E.svg?style=for-the-badge&logo=javascript&logoColor=black)](https://developer.mozilla.org/en-US/docs/Web/JavaScript)

### INSTALLATION

1. **Dependencies**
    - Required: `qb-core`, `ox_lib`, `oxmysql`, and OneSync enabled.
    - Optional: `screenshot-basic` for screenshots, `InteractSound` for alert sounds.

2. **Resource Deployment**
    ```text
    cd resources/[scripts]
    git clone https://github.com/red1gr/reactjs-dispatch.git
    ```

3. **Server Configuration**
    ```cfg
    set dispatch_api_key "YOUR_FIVEMANAGE_API_KEY"
    ensure reactjs-dispatch
    ```
    Keep the API key in `server.cfg` only. Never commit it.

4. **Interface Build** (only if you change the React code)
    ```bash
    cd reactjs
    npm install
    npm run build
    ```

## CONTROLS

| Input | Action |
| --- | --- |
| `E` | Set a waypoint to the current alert |
| `J` | Open the dispatch menu |
| `←` `→` | Previous or next alert |
| `/dispatch`, `/showdispatch` | Open the dispatch menu |
| `/dispatchsetting` | Move the alert card |
| `/911`, `/911a` | Message the police |
| `/311`, `/311a` | Message EMS |

## CONFIGURATION

Edit `cfg/config.lua` to change jobs, duty requirement, alert time, call history size, default alerts, blips, weapon whitelist and no dispatch zones.

## EXPORTS

Call these from a client script:

```lua
exports['reactjs-dispatch']:StoreRobbery()
exports['reactjs-dispatch']:HouseRobbery()

exports['reactjs-dispatch']:CustomAlert({
    message = 'Suspicious Vehicle',
    dispatchCode = 'suspiciousvehicle',
    code = '10-66',
    coords = GetEntityCoords(PlayerPedId()),
    jobs = { 'leo' }
})
```

The full list is in `client/alerts.lua`.

## PROJECT STRUCTURE

```text
reactjs-dispatch/
├── build/          # Built interface used in game
├── cfg/            # Configuration
├── client/         # Detection, alerts, blips and menu
├── locales/        # Translations
├── reactjs/        # Interface source (React + Vite)
├── server/         # Validation, call list and screenshot upload
├── sounds/         # Alert sound
└── fxmanifest.lua  # Resource manifest
```

## CONTRIBUTING

- SUGGESTIONS AND BUG REPORTS ARE WELCOME. PLEASE OPEN AN ISSUE OR SUBMIT A PULL REQUEST.

## LICENSE

- SEE THE [LICENSE](LICENSE) FILE FOR DETAILS.

## SUPPORT & CONTACT

- ISSUES: [GITHUB ISSUES](https://github.com/red1gr/reactjs-dispatch/issues)
- CONTACT: [SUPPORT CONTACT](mailto:mail@red1gr.dev)
