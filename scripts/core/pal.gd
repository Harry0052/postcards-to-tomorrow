class_name Pal
extends RefCounted
## Postcards to Tomorrow palette: a watercolour storybook. The four blueprint
## tokens are PARCHMENT, SAGE, RUST and INK; everything else is derived. The
## street's colours warm from sepia (1950) to full colour (2025).

const PARCHMENT := Color("EBD6BA")
const SAGE := Color("7D9B87")
const RUST := Color("B96E65")
const INK := Color("3B5265")

const PAPER := Color("F7EEDF")
const PARCHMENT_DEEP := Color("D9BF9C")
const SAGE_DEEP := Color("5B7A66")
const SAGE_PALE := Color("C9D8C9")
const RUST_DEEP := Color("7E4440")
const RUST_PALE := Color("E8C3B8")
const RUST_BTN := Color("A65A51")       # buttons: white text on it reads at 5:1
const INK_DEEP := Color("26394A")
const INK_SOFT := Color("4D6070")
const SKY := Color("BFD3DD")
const BRICK := Color("C08A6E")
const STONE := Color("B8B2A2")
const WATER := Color("8FB4C2")
const GRASS := Color("9DB58A")
const LAMP := Color("F2C76E")
const WHITE := Color("FFFFFF")


static func ui() -> Dictionary:
	return {
		"bg": PARCHMENT,
		"surface": PAPER,
		"surface_alt": PARCHMENT_DEEP,
		"primary": RUST_BTN,
		"on_primary": WHITE,
		"accent": SAGE_DEEP,
		"on_accent": WHITE,
		"text": INK_DEEP,
		"text_dim": INK_SOFT,
		"danger": RUST_DEEP,
		"success": SAGE_DEEP,
		"outline": Color(0, 0, 0, 0.14),
	}
