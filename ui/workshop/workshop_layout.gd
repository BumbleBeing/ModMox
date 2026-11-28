class_name WorkshopLayout
extends RefCounted
## Where the Workshop's screen puts things (milestone 25, signed off as prototypes/
## workshop_screen/ step 1, C, the counter), worked out apart from its nodes: the Store's pane
## across the top, and under it one pane holding the four Mods as tall tags in a row, cheapest
## first and then by name, over the Removal and Duplication panels side by side, each as wide
## as two tags. Both panes are edged in the Steel Rim, and each tag is headed by its Mod Icon
## (at the user's asking, after the port).

## The pane under the top bar.
const BOARD: Rect2 = Rect2(12, 96, 1896, 972)
const BOARD_PAD: float = 24.0
## A Mod's tag: a parchment this large, rising this far when selected. It was signed off 400
## tall, and grew by the Mod Icon heading it so that the wordiest Mod, Erupting, still fits.
const TAG_SIZE: Vector2 = Vector2(320, 512)
const TAG_LIFT: float = 10.0
const TAG_PADDING: Vector2 = Vector2(20, 18)
## A Mod Icon heads the tag at four times its size, 128 pixels square (the user's choice).
const ICON_SCALE: int = 4
const TAG_GAP: int = 24
## Between the tags' row and the panels' row.
const ROW_GAP: int = 28
const SERVICE_HEIGHT: float = 200.0
const SERVICE_PADDING: Vector2 = Vector2(22, 18)
## How wide a tag's words are, inside its padding.
const TAG_WORDS_WIDTH: float = TAG_SIZE.x - 2.0 * TAG_PADDING.x
## How wide a panel is, and its words: two tags and the gap between them.
const SERVICE_WIDTH: float = 2.0 * TAG_SIZE.x + TAG_GAP
const SERVICE_WORDS_WIDTH: float = SERVICE_WIDTH - 2.0 * SERVICE_PADDING.x


## The Mods of [param stock] in the order they stand: cheapest first, then by name.
static func mods_in_order(stock: WorkshopStock) -> Array[StoreGood]:
	var goods: Array[StoreGood] = stock.goods()
	goods.sort_custom(func(a: StoreGood, b: StoreGood) -> bool:
		if a.price() != b.price():
			return a.price() < b.price()
		return a.name().naturalnocasecmp_to(b.name()) < 0)
	return goods
