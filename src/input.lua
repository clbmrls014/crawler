local Input = {}

function Input.directionFor(key)
    if key == "up"    then return  0, -1 end
    if key == "down"  then return  0,  1 end
    if key == "left"  then return -1,  0 end
    if key == "right" then return  1,  0 end
    return 0, 0
end

function Input.isWait(key)    return key == "space"  end
function Input.isRestart(key) return key == "r"      end
function Input.isCancel(key)  return key == "escape" end

-- Maps key names to ability slot numbers.
-- To bind a new ability: add its slot in Player.init, then add an entry here.
Input.abilityKeys = {
    ["z"] = 1,
    ["x"] = 2,
    ["c"] = 3,
    ["v"] = 4,
}

return Input
