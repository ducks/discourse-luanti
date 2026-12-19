# Discourse town noticeboard

Read live public Discourse discussions inside Luanti. The Lua mod builds a noticeboard at spawn and uses the [headless Discourse branch](https://github.com/ducks/discourse-headless/tree/headless) for topics and replies.

![Wooden town noticeboard](docs/luanti-plaza.png)

## Try it

1. Start a Discourse instance with the headless branch's 2026-08-31 JSON:API and some public topics. Set `discourse_board.origin` in `board.conf` to its origin. The default is `http://127.0.0.1:3063`.
2. Run `nix-shell --run 'make run'` from this directory. If Minetest Game is missing, setup clones it into `~/.minetest/games/minetest_game`.
3. Click a title on the board that opens when you arrive. Choose **Refresh** to fetch new posts. Right-click the paper notices or type `/forum` to reopen it.

The dedicated world lives in `.demo/world`. The mod rebuilds the plaza at spawn on every join, replacing blocks in that area. Keep it in the demo world. The demo configuration grants HTTP access to the noticeboard mod only.

## Test status

Tested in Luanti 5.11.0 with Minetest Game. The board loaded 18 public topics from a live Discourse instance. Opening topic 43 displayed the same five posts as the web clients.

This demo is read-only. It shows the first page of public topic summaries and the first included page of posts as simplified text. It sends no credentials.

![Live Discourse topics in Luanti](docs/luanti-topics.png)

![Discussion and replies in Luanti](docs/luanti-discussion.png)
