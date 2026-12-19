.PHONY: run setup
run: setup
	luanti --config "$(CURDIR)/.demo/luanti.conf" --world "$(CURDIR)/.demo/world" --gameid minetest --logfile "$(CURDIR)/.demo/game.log" --go

setup:
	mkdir -p .demo/world/worldmods
	test -d ~/.minetest/games/minetest_game || (mkdir -p ~/.minetest/games && git clone --depth=1 https://github.com/luanti-org/minetest_game.git ~/.minetest/games/minetest_game)
	ln -sfn "$(CURDIR)/discourse_board" .demo/world/worldmods/discourse_board
	cp board.conf .demo/luanti.conf
	test -e .demo/world/world.mt || cp world.mt .demo/world/world.mt
