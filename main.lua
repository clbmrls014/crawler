local Game   = require("src.game")
local UI     = require("src.ui")
local Map    = require("src.map")
local Player = require("src.player")

function love.load()          Game.load()                                              end
function love.keypressed(key) Game.keypressed(key)                                     end
function love.update(dt)      Game.update(dt)                                          end
function love.draw()          UI.draw(Map, Player, Game.floor, Game.enemies, Game.dmgNumbers, Game.items, Game.log, Game.pendingAbilitySlot) end
