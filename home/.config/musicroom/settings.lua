return {
    room = {
        view = "lake", -- lake, city, coast, japan, hills, desert, album
        window = "cabin", -- cabin, steel, panorama
        lamps = "globes", -- globes, string, none
        weather = "local", -- local, clear, cloudy, overcast, fog, drizzle, rain, storm, snow
        time = "local", -- local, day, dusk, night
    },

    desk = {
        pet = "cat", -- cat, dachshund, corgi, rabbit, hedgehog, none
        -- cat: tabby, black, cream, ginger
        -- dachshund: red, chocolate, black, cream, dapple
        -- corgi: red, tricolour, sable
        -- rabbit: grey, white, brown
        -- hedgehog: brown, grey
        coat = "tabby",
        place = "right", -- right, left
        alive = true,
        books = true,
        plant = true,
        mug = true,
        crate = true,
    },

    covers = {
        sleeves = "history", -- history, plain, none
        crate = "plain", -- plain, history, folder
        folder = "", -- pictures for the record box
        shuffle = "song", -- song, never
    },

    turntable = {
        finish = "walnut", -- walnut, oak, white, black
        vinyl = "black", -- black, coloured, marbled, picture
        arm = "curved", -- curved, straight
        rpm = 33, -- 33, 45, 78
        click = true,
        remote = true,
    },

    text = {
        lyrics = true,
        karaoke = true,
        title = true,
        progress = true,
        size = 1, -- 0.7 to 1.4
        font = "Inter Display",
        align = "left", -- left, centre, right
        offset = 0, -- -3000 to 3000 ms
    },

    colour = {
        system = true,
        source = "cover", -- cover, system
        strength = 1, -- 0 to 1.6
        grain = 1, -- 0 to 3
    },

    behaviour = {
        enabled = true,
        linger = 20, -- 0 to 900 seconds
        fps = 30, -- 10 to 60
        freeze = true,
        videos = false,
        monitors = {}, -- empty for all, else names such as "DP-3"
        ignore = {}, -- players, such as "spotify"
    },
}
