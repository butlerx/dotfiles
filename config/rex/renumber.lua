-- pets: symlink=~/.config/rex/renumber.lua
--
-- Keep sidebar tab numbers in step with tab positions, like tmux's
-- renumber-windows: close, open, or move a tab and every tab's "N " prefix
-- updates. init.lua numbers tabs only when its own ctrl+a bindings run;
-- rex.on handlers don't run from init.lua, so this runs as its own script:
--
--   rex do ~/.config/rex/renumber.lua --all
--
-- Numbering rule (tabnumbers.lua, shared with init.lua): tabs still on Rex's default name
-- ("Window 1a2b3c4d") keep their live title and are not relabelled.

-- rex do doesn't search ~/.config/rex, so point require at it.
package.path = os.getenv("HOME") .. "/.config/rex/?.lua;" .. package.path
local number_tabs = require("tabnumbers").number_tabs

-- session_view_changed follows every open, close, move and rename. It comes
-- in bursts, so renumber once per session, a moment after the burst ends.
-- Our own relabels fire it again; the second pass finds nothing to change.
local pending = {}
rex.on("session_view_changed", function(ctx)
  local sid = ctx.session_id
  if not sid then return end
  if pending[sid] then pending[sid]:cancel() end
  pending[sid] = rex.after(0.3, function()
    pending[sid] = nil
    number_tabs(sid)
  end)
end)

-- Fix any tabs already out of step when the script starts.
local res = rex.call("session.list", {})
for _, s in ipairs(res and res.sessions or {}) do number_tabs(s.session_id) end
