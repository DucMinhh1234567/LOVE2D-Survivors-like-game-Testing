anim8 = require 'lib/anim8'
sti = require 'lib/sti'
camera = require 'lib/camera'
wf = require 'lib/windfield'

-- Cấu hình window size
function love.conf(t)
    t.window.width = 1280
    t.window.height = 720
    t.window.title = "Tiny Sword Game"
    t.window.resizable = true
end

local gameMap = sti('maps/test_map.lua')
local mapWidth = gameMap.width * gameMap.tilewidth
local mapHeight = gameMap.height * gameMap.tileheight
local W = love.graphics.getWidth()
local H = love.graphics.getHeight()

local SPEED = 275
local CAM_RATIO = 1

local FLIP = 1
local playerScale = 0.85

local walkTimer = 0.32

function love.load()
    -- Thiết lập window size
    love.window.setMode(1280, 720, {
        resizable = true,
        vsync = true,
        minwidth = 800,
        minheight = 600
    })
    
    world = wf.newWorld(0, 0)
    love.graphics.setDefaultFilter('nearest', 'nearest')

    player = {}
    player.sprite = love.graphics.newImage('assets/sprites/Tiny Swords (Update 010)/Knights/Troops/Warrior/Blue/Warrior_Blue.png')
    player.x = mapWidth / 2
    player.y = mapHeight / 2
    player.collider = world:newBSGRectangleCollider(player.x, player.y, 
                                                    64 * playerScale - 10,
                                                    64 * playerScale - 10, 10)
    player.collider:setFixedRotation(true)
    player.grid = anim8.newGrid(192, 192, player.sprite:getWidth(), player.sprite:getHeight())

    player.animation = {}
    player.animation.idle = anim8.newAnimation(player.grid('1-6', 1), 0.1)
    player.animation.walk = anim8.newAnimation(player.grid('1-6', 2), 0.1)
    player.animation.attack1 = anim8.newAnimation(player.grid('1-6', 3), 0.1)
    player.animation.attack2 = anim8.newAnimation(player.grid('1-6', 4), 0.1)
    player.anim = player.animation.idle

    cam = camera()
    cam:zoomTo(CAM_RATIO)

    walls = {}
    -- Nhớ lưu file Tiled
    if gameMap.layers['Walls'] then
        for i, obj in ipairs(gameMap.layers['Walls'].objects) do
            local wall = world:newRectangleCollider(obj.x, obj.y, obj.width, obj.height)
            wall:setType('static')
            table.insert(walls, wall)
        end
    end

    sounds = {
        ['blip'] = love.audio.newSource('assets/sounds/blip.wav', 'static'),
        ['music'] = love.audio.newSource('assets/sounds/music.mp3', 'stream')
    }
    sounds['music']:setLooping(true)
    sounds['music']:play()
end

function love.update(dt)
    gameMap:update(dt)

    local isMoving = false
    local dx = 0
    local dy = 0
    -- Flip logic
    if love.keyboard.isDown('a') or love.keyboard.isDown('left') then
        dx = -SPEED
        player.anim = player.animation.walk
        isMoving = true
        FLIP = -1
    elseif love.keyboard.isDown('d') or love.keyboard.isDown('right') then
        dx = SPEED
        player.anim = player.animation.walk
        isMoving = true
        FLIP = 1
    end
    if love.keyboard.isDown('w') or love.keyboard.isDown('up') then
        dy = -SPEED
        player.anim = player.animation.walk
        isMoving = true
    elseif love.keyboard.isDown('s') or love.keyboard.isDown('down') then
        dy = SPEED
        player.anim = player.animation.walk
        isMoving = true
    end
    if love.keyboard.isDown('z') or love.keyboard.isDown('space') then
        player.anim = player.animation.attack1
    end

    player.collider:setLinearVelocity(dx, dy)

    if not isMoving then
        walkTimer = 0.32
        player.anim:gotoFrame(2)
    else
        walkTimer = walkTimer + dt
        if walkTimer >= 0.32 then
            sounds['blip']:play()
            walkTimer = 0
        end
    end

    world:update(dt)
    player.x = player.collider:getX()
    player.y = player.collider:getY()
    player.anim:update(dt)

    cam:lookAt(player.x, player.y)

    local camBorderX = (W / 2) / CAM_RATIO
    local camBorderY = (H / 2) / CAM_RATIO
    if cam.x < camBorderX then
        cam.x = camBorderX
    end
    if cam.x > mapWidth - camBorderX then
        cam.x = mapWidth - camBorderX
    end
    if cam.y < camBorderY then
        cam.y = camBorderY
    end
    if cam.y > mapHeight - camBorderY then
        cam.y = mapHeight - camBorderY
    end
end

function love.draw()
    cam:attach()
        gameMap:drawLayer(gameMap.layers['Water'])
        gameMap:drawLayer(gameMap.layers['Ground First'])
        gameMap:drawLayer(gameMap.layers['Sub Second'])
        gameMap:drawLayer(gameMap.layers['Second'])
        gameMap:drawLayer(gameMap.layers['Sub Top'])
        gameMap:drawLayer(gameMap.layers['Top'])
        gameMap:drawLayer(gameMap.layers['Animation'])

        local scaleX = playerScale * FLIP
        local offsetX = FLIP == -1 and 192 - 96 or 96 -- 192 là width frame, 96 là offset gốc
        player.anim:draw(player.sprite, player.x, player.y, 0, scaleX, playerScale, offsetX, 96)
        world:draw()
    cam:detach()
end