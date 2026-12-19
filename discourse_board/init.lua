local http = assert(core.request_http_api(), "Set secure.http_mods = discourse_board")
local origin = core.settings:get("discourse_board.origin") or "http://127.0.0.1:3063"
local esc = core.formspec_escape
local form = "discourse_board:town"
local sessions = {}
local function fetch(path, done)
    http.fetch({
        url = origin .. "/api/" .. path, timeout = 8,
        extra_headers = {"Api-Version: 2026-08-31", "Accept: application/vnd.api+json",
                         "X-Requested-With: XMLHttpRequest"},
    }, function(result)
        if result.succeeded and result.code == 200 then
            local doc = core.parse_json(result.data)
            if doc and doc.data then return done(doc) end
        end
        core.log("warning", "[board] Discourse request failed " .. path .. " HTTP " .. tostring(result.code))
        done(nil, "Unable to reach Discourse (HTTP " .. tostring(result.code) .. ").")
    end)
end

local function plain(html)
    return (html:gsub("<[bB][rR]%s*/?>", "\n"):gsub("</p>", "\n"):gsub("<[^>]*>", "")
        :gsub("&quot;", '"'):gsub("&#39;", "'"):gsub("&lt;", "<"):gsub("&gt;", ">"):gsub("&amp;", "&")
        :gsub("%s+$", ""))
end

local function frame(sub)
    return "formspec_version[6]size[13,9.4]bgcolor[#10191e99;true]box[0,0;13,9.4;#162b31]" ..
        "box[0,0;13,0.09;#efb461]style_type[label;textcolor=#ffdf9e]label[0.5,0.57;TOWN NOTICEBOARD]" ..
        "label[7.9,0.57;" .. esc(sub) .. "]style_type[button;bgcolor=#40606a;textcolor=#fff9e9;border=false]" ..
        "button_exit[11.95,0.22;0.75,0.68;close;X]"
end

local function render(name, body)
    if core.get_player_by_name(name) then core.show_formspec(name, form, body) end
end

local function show_list(name, s)
    local start = (s.page - 1) * 6
    local out = frame("DISCOURSE  /  " .. #s.rows .. " topics")
    for i = start + 1, math.min(start + 6, #s.rows) do
        local row = s.rows[i]
        local a = row.attributes
        local key = "open_" .. row.id
        local y = 1.05 + (i - start - 1) * 1.15
        local replies = math.max(0, a.postsCount - 1)
        local meta = (a.username or "unknown") .. "   /   " .. replies .. (replies == 1 and " reply" or " replies")
        out = out .. "style[" .. key .. ";bgcolor=#30515b;bgcolor_hovered=#44727b]" ..
            "button[0.48," .. y .. ";12,1.02;" .. key .. ";" .. esc(a.title .. "\n" .. meta) .. "]"
    end
    if #s.rows == 0 then out = out .. "label[0.6,2;No public discussions.]" end
    if start > 0 then out = out .. "button[0.5,8.32;2.2,0.72;prev;Previous]" end
    if start + 6 < #s.rows then out = out .. "button[2.9,8.32;2,0.72;next;Next]" end
    out = out .. "label[5.6,8.7;Page " .. s.page .. "]button[9.7,8.32;2.8,0.72;refresh;Refresh]"
    render(name, out)
end

local function request(name, path, callback)
    local ticket = {}
    sessions[name] = ticket
    render(name, frame("DISCOURSE") .. "label[0.6,2;Reading the forum...]")
    fetch(path, function(doc, err)
        if sessions[name] ~= ticket then return end
        if not doc then
            render(name, frame("DISCOURSE") .. "label[0.6,2;" .. esc(err) .. "]button[0.5,8.3;3,0.75;refresh;Retry]")
            return
        end
        callback(doc, ticket)
    end)
end

local function board(name)
    request(name, "topic-summaries", function(doc, s)
        s.rows, s.page = doc.data, 1
        core.log("action", "[board] " .. #s.rows .. " public topics from " .. origin)
        show_list(name, s)
    end)
end

local function topic(name, id, previous)
    request(name, "discussions/" .. id .. "?include=posts", function(doc, s)
        s.rows, s.page, s.topic = previous.rows, previous.page, id
        local content = {}
        for _, post in ipairs(doc.included or {}) do
            local a = post.attributes
            content[#content+1] = "#" .. a.postNumber .. "   " .. (a.username or "unknown") .. "\n" .. plain(a.cooked)
        end
        local title = doc.data.attributes.title
        core.log("action", "[board] topic " .. id .. " / " .. #content .. " posts")
        render(name, frame("DISCOURSE  /  #" .. id) ..
            "label[0.5,1.35;" .. esc(title) .. "]box[0.48,1.85;12,6.12;#f6ebcf]" ..
            "style_type[textarea;textcolor=#192e33;font_size=17]" ..
            "textarea[0.78,2.05;11.48,5.7;;;" .. esc(table.concat(content, "\n\n")) .. "]" ..
            "button[0.5,8.32;2.6,0.72;back;All topics]button[9.7,8.32;2.8,0.72;reload;Refresh]")
    end)
end

core.register_on_player_receive_fields(function(player, formname, fields)
    if formname ~= form then return end
    local name = player:get_player_name()
    local s = sessions[name]
    if fields.quit then sessions[name] = nil
    elseif fields.refresh then board(name)
    elseif s and s.rows then
        if fields.reload and s.topic then topic(name, s.topic, s)
        elseif fields.back or fields.next or fields.prev then
            s.topic = nil
            if fields.next and s.page*6 < #s.rows then s.page = s.page+1 end
            if fields.prev and s.page > 1 then s.page = s.page-1 end
            show_list(name, s)
        else
            for _, row in ipairs(s.rows) do
                if fields["open_" .. row.id] then topic(name, row.id, s) break end
            end
        end
    end
    return true
end)
core.register_chatcommand("forum", {description = "Open the live town noticeboard", func = board})
core.register_node("discourse_board:notice", {
    description = "Discourse noticeboard", tiles = {"default_wood.png^default_paper.png"},
    groups = {choppy=2}, light_source = 5,
    on_rightclick = function(_, _, player) board(player:get_player_name()) end
})
core.register_on_joinplayer(function(player)
    local name = player:get_player_name()
    core.set_timeofday(0.37)
    core.emerge_area({x=-8,y=7,z=-6}, {x=8,y=15,z=10}, function(_, _, left)
        if left ~= 0 then return end
        core.after(0, function()
            local p = core.get_player_by_name(name)
            if not p then return end
            local function put(x,y,z,node)
                core.set_node({x=x,y=y,z=z},{name=node})
            end
            for x=-5,5 do for z=-3,5 do
                put(x,8,z,math.abs(x)==5 and "default:stonebrick" or "default:sandstonebrick")
                for y=9,13 do put(x,y,z,"air") end
            end end
            for x=-2,2 do
                put(x,12,3,"default:pine_wood")
                put(x,12,4,"default:pine_wood")
                for y=9,11 do
                    if math.abs(x)==2 then put(x,y,4,"default:tree")
                    elseif y>9 then put(x,y,4,"discourse_board:notice") end
                end
            end
            for _, x in ipairs({-3,3}) do
                put(x,9,4,"default:stonebrick")
                put(x,10,4,"default:meselamp")
                put(x,9,3,"default:dirt_with_grass")
                put(x,10,3,"flowers:rose")
            end
            p:set_pos({x=0,y=8.55,z=0})
            p:set_look_horizontal(0)
            p:set_look_vertical(0)
            core.after(0.8, function() if core.get_player_by_name(name) then board(name) end end)
        end)
    end)
end)
