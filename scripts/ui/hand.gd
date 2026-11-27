class_name Hand
extends RefCounted
## The handwriting on the postcards (Patrick Hand): a label in the hand font,
## never smaller than 17 px so it stays readable. The font is kept on the App
## node (not in a static), so it is released with it when the game closes.


static func font() -> Font:
	return App.get_meta("hand_font") if App.has_meta("hand_font") else null


static func label(text: String, px: float = 20.0, color: Color = Pal.INK_DEEP) -> Label:
	var l := UI.label(text, maxf(17.0, px), color, false, HORIZONTAL_ALIGNMENT_LEFT)
	var f := font()
	if f != null:
		l.add_theme_font_override("font", f)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l
