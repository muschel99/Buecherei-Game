// Buchrücken-Atlas (BookArt, seit der Design-Runde): Bild der Rücken und Gold-Maske (weiß = Gold) zu einem Bild vereinen.
// Das Gold kommt in den Alpha-Kanal: 1 = kein Gold, 0,25 = volles Gold (nie ganz durchsichtig, damit beim Speichern und
// Verkleinern keine Farbe verloren geht). Gelesen von book_wear.gdshaderinc (book_foil).
shader_type canvas_item;
render_mode blend_disabled, unshaded;

uniform sampler2D mask_texture : filter_nearest;

void fragment() {
	COLOR = vec4(texture(TEXTURE, UV).rgb, 1.0 - texture(mask_texture, UV).r * 0.75);
}
