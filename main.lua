-- main.lua
-- its literally the main file
-- run luvit main.lua to run the bot

local los = require("los")

if los.type() ~= "linux" then
    print("This bot requires binaries that are compiled for Linux.")
    if los.type() == "Windows" then
        print("You're on Windows — you can run this bot inside WSL (Windows Subsystem for Linux) instead.")
        print("See: https://learn.microsoft.com/en-us/windows/wsl/install")
        os.exit(1)
    end
    if los.type() == "OSX" then
        print("macOS isn't supported — you'd need to recompile LuaSQLite3 for macOS, or run this inside a Linux VM.")
        os.exit(1)
    end
    if los.type() == "BSD" then
        print("BSD isn't supported - you'd need to recompile LuaSQLite3 for BSD, or run this inside a Linux VM")
        os.exit(1)
    end
end

local env = require("./env")
local filesystem = require("fs")
local discordia = require("discordia")
require("discordia-interactions")
local ApplicationCommand = require("discordia-slash/ApplicationCommand")
local slashEndpoints = require("discordia-slash/endpoints")
local slashEnums = require("discordia-slash/enums")
local timer = require("timer")
local warnings = require("./warnings")
local logger = require("./logger")
local afk = require("./afk")
local ratelimit = require("./ratelimit")
local CLIENT = discordia.Client()
local PREFIX = env.PREFIX
local configurationValid = true

if not env.DISCORD_TOKEN or env.DISCORD_TOKEN == "your_token_here" then
    print("Please setup the bot in .env")
    configurationValid = false
elseif not env.OWNER_ID or env.OWNER_ID == "put_your_user_id_here" then
    print("Please setup the bot in .env")
    configurationValid = false
end

local commands = {}

local function loadCommands()
    local files = filesystem.readdirSync("commands")
    for _, filename in ipairs(files) do
        if filename:match("%.lua$") then
            local name = filename:gsub("%.lua$", "")
            local ok, mod = pcall(require, "./commands/" .. name)
            if ok then
                commands[mod.name] = mod
                print("Loaded command: " .. mod.name)
            else
                print("Failed to load " .. filename .. ": " .. tostring(mod))
            end
        end
    end
end

loadCommands()

local optionType = slashEnums.optionType
local slashDefinitions = {
    ["8ball"] = {
        {name = "question", description = "The question to ask", type = optionType.string, required = true, argument = 1},
    },
    afk = {
        {name = "reason", description = "Why you are away", type = optionType.string, argument = 1},
    },
    ban = {
        {name = "target", description = "The user to ban", type = optionType.user, required = true, target = true, argument = 1},
        {name = "reason", description = "Why the user is being banned", type = optionType.string, argument = 2},
    },
    clearwarnings = {
        {name = "target", description = "The user whose warnings should be cleared", type = optionType.user, required = true, target = true, argument = 1},
    },
    compliment = {
        {name = "target", description = "The user to compliment", type = optionType.user, target = true},
    },
    diagnosis = {
        {name = "target", description = "The user to diagnose", type = optionType.user, target = true},
    },
    help = {
        {name = "command", description = "A command to get help with", type = optionType.string, argument = 1},
    },
    kick = {
        {name = "target", description = "The user to kick", type = optionType.user, required = true, target = true, argument = 1},
        {name = "reason", description = "Why the user is being kicked", type = optionType.string, argument = 2},
    },
    removewarning = {
        {name = "target", description = "The user whose warning should be removed", type = optionType.user, required = true, target = true, argument = 1},
        {name = "number", description = "The warning number to remove", type = optionType.integer, required = true, argument = 2},
    },
    roast = {
        {name = "target", description = "The user to roast", type = optionType.user, target = true},
        {name = "name", description = "A name to roast instead", type = optionType.string, argument = 1},
    },
    timeout = {
        {name = "target", description = "The user to time out", type = optionType.user, required = true, target = true, argument = 1},
        {name = "minutes", description = "Timeout duration in minutes", type = optionType.integer, required = true, argument = 2},
        {name = "reason", description = "Why the user is being timed out", type = optionType.string, argument = 3},
    },
    unban = {
        {name = "user_id", description = "The ID of the banned user", type = optionType.string, required = true, argument = 1},
    },
    untimeout = {
        {name = "target", description = "The user to remove the timeout from", type = optionType.user, required = true, target = true, argument = 1},
    },
    warn = {
        {name = "target", description = "The user to warn", type = optionType.user, required = true, target = true, argument = 1},
        {name = "reason", description = "Why the user is being warned", type = optionType.string, argument = 2},
    },
    warnlist = {
        {name = "target", description = "The user whose warnings to view", type = optionType.user, target = true, argument = 1},
    },
}

local slashDescriptions = {
    comeback = "Replies with a comeback",
    dontasktoask = "Explains why you should ask your question directly",
    meow = "Sends a meow",
    ratio = "Replies with a ratio",
    tryitandsee = "Try it and see!",
}

local function publishSlashCommands()
    local application = CLIENT:getApplicationInformation()
    if not application or not application.id then
        print("Failed to register slash commands: application information is unavailable")
        return
    end

    CLIENT._slashid = application.id
    local existing, fetchError = CLIENT._api:request("GET", string.format(slashEndpoints.COMMANDS, application.id))
    if not existing then
        print("Failed to load existing slash commands: " .. tostring(fetchError))
        return
    end
    local existingByName = {}
    for _, command in ipairs(existing) do
        existingByName[command.name] = command
    end

    for name, command in pairs(commands) do
        local commandName = name
        local commandModule = command
        local definition = slashDefinitions[commandName] or {}
        local options = {}

        for _, option in ipairs(definition) do
            options[#options + 1] = {
                name = option.name,
                description = option.description,
                type = option.type,
                required = option.required,
            }
        end

        local payload = {
            name = commandName,
            description = commandModule.description or slashDescriptions[commandName] or ("Runs the " .. commandName .. " command"),
            options = options,
        }

        local slashCommand = ApplicationCommand(payload, CLIENT)
        local existingCommand = existingByName[commandName]
        if existingCommand then
            slashCommand._id = existingCommand.id
        end
        local ok, result, err = pcall(function()
            if existingCommand then
                return slashCommand:edit()
            end
            return slashCommand:publish()
        end)

        if ok and result then
            print("Registered slash command: /" .. commandName)
        else
            print("Failed to register slash command /" .. commandName .. ": " .. tostring(ok and err or result))
        end
    end
end

CLIENT:once("ready", publishSlashCommands)

local applicationCommandType = discordia.enums.interactionType.applicationCommand
CLIENT:on("interactionCreate", function(interaction)
    if interaction.type ~= applicationCommandType or not interaction.data then return end

    local commandName = interaction.data.name
    local command = commands[commandName]
    if not command then return end

    local member = interaction.member
    local guild = interaction.guild
    local author = interaction.user or member
    if not guild or not author then
        interaction:reply("Please use slash commands in a server.")
        return
    end

    local definition = slashDefinitions[commandName] or {}
    local optionsByName = {}
    for _, option in ipairs(interaction.data.options or {}) do
        optionsByName[option.name] = option.value
    end

    local args = {}
    local target
    local maxArgument = 0
    for _, option in ipairs(definition) do
        local value = optionsByName[option.name]
        if option.target and value then
            local resolved = interaction.data.resolved
            target = guild:getMember(value)
            if not target and resolved and resolved.members and resolved.users
                and resolved.members[value] and resolved.users[value] then
                local memberData = {}
                for key, field in pairs(resolved.members[value]) do
                    memberData[key] = field
                end
                memberData.user = resolved.users[value]
                target = guild._members:_insert(memberData)
            end
            if not target and resolved and resolved.users and resolved.users[value] then
                target = CLIENT._users:_insert(resolved.users[value])
            end
        end
        if option.argument then
            maxArgument = math.max(maxArgument, option.argument)
            if value ~= nil then
                args[option.argument] = tostring(value)
            end
        end
    end
    for index = 1, maxArgument do
        args[index] = args[index] or ""
    end

    local channel = {
        name = interaction.channel and interaction.channel.name or "unknown",
    }
    function channel:send(content)
        local result, err = interaction:reply(content)
        if not result then
            error("Failed to respond to slash command: " .. tostring(err))
        end
        return result
    end

    local message = {
        author = author,
        member = member,
        guild = guild,
        channel = channel,
        mentionedUsers = {first = target},
        reply = function(_, content)
            return channel:send(content)
        end,
    }
    local who = author.username .. " (" .. author.id .. ")"
    local where = guild.name .. " #" .. channel.name
    local onCooldown, remaining = ratelimit.isOnCooldown(author.id, commandName)
    if onCooldown then
        channel:send("Bro chill down! You can use this command again in " .. math.ceil(remaining) .. " seconds.")
        return
    end

    ratelimit.setUsed(author.id, commandName)
    local ok, err = pcall(command.execute, message, args, commands, CLIENT)
    if ok then
        logger.info(who, "successfully ran /" .. commandName, "in", where)
    else
        logger.error(who, "failed running /" .. commandName, "in", where, "-", tostring(err))
        channel:send("Something went wrong running that command.")
    end
end)

CLIENT:on("messageCreate", function(message)
    if message.author.bot then return end

    if afk.isAfk(message.author.id) then
        afk.removeAfk(message.author.id)
        message.channel:send("Bro, welcome back, " .. message.author.username .. "! I removed your AFK status.")
    end

    for user in message.mentionedUsers:iter() do
        local status = afk.getAfk(user.id)
        if status then
            local minutesAgo = math.floor((os.time() - status.since) / 60)
            message.channel:send("Bro" .. user.username .. " is AFK: " .. status.reason .. " (" .. minutesAgo .. "m ago)")
        end
    end

    if message.content:sub(1, #PREFIX) == PREFIX then
        local content = message.content:sub(#PREFIX + 1)
        local args = {}
        for word in content:gmatch("%S+") do
            table.insert(args, word)
        end

        local commandName = table.remove(args, 1)
        if commandName then
            commandName = commandName:lower()
        end

        if not commandName or not commands[commandName] then
            return
        end

        local who = message.author.username .. " (" .. message.author.id .. ")"
        local where = message.guild and (message.guild.name .. " #" .. message.channel.name) or "DM"

        local onCooldown, remaining = ratelimit.isOnCooldown(message.author.id, commandName)
        if onCooldown then
            message.channel:send("Bro chill down! You can use this command again in " .. math.ceil(remaining) .. " seconds.")
            return
        end

        ratelimit.setUsed(message.author.id, commandName)

        local ok, err = pcall(commands[commandName].execute, message, args, commands, CLIENT)

        if ok then
            logger.info(who, "successfully ran !" .. commandName, "in", where)
        else
            logger.error(who, "failed running !" .. commandName, "in", where, "-", tostring(err))
            message.channel:send("Something went wrong running that command.")
        end
        return
    end

    -- trigger detection for non-prefixed short messages
    if #message.content < 30 then
        local content = message.content:lower()
        for _, cmd in pairs(commands) do
            if cmd.triggers then
                for _, pattern in ipairs(cmd.triggers) do
                    if content:match(pattern) then
                        -- enforce rate limit for trigger-based commands as well
                        if cmd.name then
                            local onCooldown = false
                            local ok, remaining = ratelimit.isOnCooldown(message.author.id, cmd.name)
                            if ok then
                                return
                            end
                            ratelimit.setUsed(message.author.id, cmd.name)
                        end
                        pcall(cmd.execute, message, {})
                        return
                    end
                end
            end
        end
    end
end)

CLIENT:on("ready", function()
    print("Logged in as " .. CLIENT.user.username)

    timer.setInterval(60000, function() -- check every 60 seconds
        local due = warnings.getDueTempbans(os.time())
        for _, entry in ipairs(due) do
            local guild = CLIENT:getGuild(entry.guild_id)
            if guild then
                guild:unbanUser(entry.user_id, "Temp ban expired")
            end
            warnings.removeTempban(entry.guild_id, entry.user_id)
        end
    end)
end)

if configurationValid then
    CLIENT:run("Bot " .. env.DISCORD_TOKEN)
    CLIENT:setActivity(env.STATUS)
end
