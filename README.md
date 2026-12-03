<div align="center">
  <img src="logo.png" alt="PancakeJr Logo" width="160">

# pancakeJunior

## A [Discordia](https://github.com/SinisterRectus/Discordia) bot

**Test the bot in this discord server [here](https://discord.gg/xM2pg6nK8n)**

**pancakeJunior is still under development**

</div>

### THIS BOT IS NOT MEANT TO BE RUN IN MULTIPLE SERVERS AND WAS CREATED FOR MY OWN NEEDS IN MY DISCORD SERVER!

Slash commands are experiemental rn.

## Commands Included
- 8ball
- AFK
- Ban
- Breaking News
- Clear Warnings
- Comeback
- Confessions
- Diagnosis
- Dont ask to ask
- Excuse
- Help
- Info
- Kick
- Meow
- Ping
- Ratio
- Remove Warning
- Roast
- Shutdown
- SUFFERING
- Timeout (Mute)
- Try it and see
- Unban
- Untimeout (Unmute)
- Update (shows a nice pic)
- Warn
- Warn List

## How to run from source

**YOU NEED LINUX TO RUN THIS BOT IF YOU ARE ON WINDOWS USE WSL IF YOU ARE ON MACOS USE A VM**
Or you could just compile LuaSQLite3 for your OS.

1. Download [Luvit](https://luvit.io/install.html)
If you need help downloading Luvit on Linux follow this [guide](https://gist.github.com/Bilal2453/1783fb0f979eead8ed3a079c1f9c64d4)
2. Make sure it works
3. Install the dependencies if they are not already present
```bash
lit install SinisterRectus/discordia
lit install Bilal2453/discordia-interactions
lit install GitSparTV/discordia-slash
```
4. Setup .env
5. Once complete run
```
luvit main.lua
```
Slash commands are registered globally when the bot starts and may take some time to appear in Discord. The bot must be invited with the `applications.commands` scope.

Hope that helps!
