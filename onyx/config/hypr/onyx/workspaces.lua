-- Ten static workspaces. Workspace 1 is the default; the rest are created on
-- demand. Named workspaces and app assignments belong in custom/overrides.lua.
for workspace = 1, 10 do
    hl.workspace_rule({
        workspace = tostring(workspace),
        default = workspace == 1,
    })
end
