local definitions = {}
for _, module in script:WaitForChild("Definitions"):GetDescendants() do
    if module:IsA("ModuleScript") then
        local path = module:GetFullName()
        assert(not definitions[path], "Duplicate module path: " .. path)
        definitions[path] = require(module)
    end
end
return require(script:WaitForChild("Registry"))(definitions)
