-- Collection-local math helpers loading a sibling module.
local constants = require("./constants")
return {
  sum = function(a, b) return a + b end,
  areaOfCircle = function(radius) return constants.PI * radius * radius end
}
