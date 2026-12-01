class_name GameWindow
extends RefCounted
## The game's window (game ADR 0111). It is only ever a Window Size (game glossary), a whole
## number of times a Backdrop's picture, so that every pixel of the pixel art is as large as
## every other and text is drawn where its font put it; or it fills the screen. Which, and
## how many times, is kept in the Game Settings as the Window Scale.

## A Backdrop's picture (ADR 0035): what a Window Size is a whole multiple of.
const GRID: Vector2i = Vector2i(320, 180)
## The smallest Window Scale: 1280 x 720.
const SMALLEST: int = 4
## The Window Scale of a player who has not chosen one: the largest that fits.
const LARGEST: int = 0
## How a Window Size is written: "1600 × 900".
const NAME: String = "%d × %d"


## The window of [param window_scale]: that many times a Backdrop's picture.
static func size_of(window_scale: int) -> Vector2i:
	return GRID * window_scale


## How a window of [param window_scale] is written in the settings.
static func name_of(window_scale: int) -> String:
	var size: Vector2i = size_of(window_scale)
	return NAME % [size.x, size.y]


## The room a window has on a screen of [param screen] pixels, [param usable] of them clear
## of the desktop's own bars, when its title bar and edges take [param frame]. It is always
## less than the whole screen: a window that large is what fullscreen is for.
static func room_in(screen: Vector2i, usable: Vector2i, frame: Vector2i) -> Vector2i:
	return (usable - frame).min(screen - Vector2i.ONE)


## Every Window Scale that fits in [param room], smallest first. The smallest is always
## one of them, since the window is never smaller.
static func scales_for(room: Vector2i) -> Array[int]:
	var scales: Array[int] = [SMALLEST]
	var next: int = SMALLEST + 1
	while size_of(next).x <= room.x and size_of(next).y <= room.y:
		scales.append(next)
		next += 1
	return scales


## The Window Scale a player who chose [param wanted] gets in [param room]: the one they
## chose while it fits, and otherwise the largest that does.
static func scale_in_use(wanted: int, room: Vector2i) -> int:
	var scales: Array[int] = scales_for(room)
	return wanted if scales.has(wanted) else scales.back()


## The room [param window] has on the screen it is on.
static func room_on(window: Window) -> Vector2i:
	var screen: int = window.current_screen
	var frame: Vector2i = Vector2i.ZERO
	if window.mode == Window.MODE_WINDOWED:
		frame = (window.get_size_with_decorations() - window.size).max(Vector2i.ZERO)
	return room_in(DisplayServer.screen_get_size(screen), DisplayServer.screen_get_usable_rect(screen).size, frame)


## Every Window Scale [param window] can be given on the screen it is on.
static func scales_on(window: Window) -> Array[int]:
	return scales_for(room_on(window))


## Makes [param window] what [param settings] say: filling the screen, or of their Window
## Scale and in the middle of the screen. A window already so is left where the player put
## it. It cannot be dragged to another size, which would be no Window Size. Nothing happens
## with no display, as in a test.
static func apply(window: Window, settings: GameSettings) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if settings.is_fullscreen:
		# Exclusive, since Windows edges the other kind of fullscreen with a line a pixel
		# wide, which would leave the game a little under the screen's size.
		if window.mode != Window.MODE_EXCLUSIVE_FULLSCREEN:
			window.mode = Window.MODE_EXCLUSIVE_FULLSCREEN
		return
	var was_windowed: bool = window.mode == Window.MODE_WINDOWED
	if not was_windowed:
		window.mode = Window.MODE_WINDOWED
	window.unresizable = true
	var size: Vector2i = size_of(scale_in_use(settings.window_scale, room_on(window)))
	if was_windowed and window.size == size:
		return
	window.size = size
	window.move_to_center()
