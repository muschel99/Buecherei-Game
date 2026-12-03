# 01 – Torbogen zum Glasanbau: Welt dahinter fehlt
Status: done

Schaut man vom Laden durch den Bogen in den Glasanbau, ist dahinter manches grau oder fehlt – wie früher am Hinterzimmer.

Ursache: In der Rückwand der Bücherei steckt ein Verdecker (Occluder, `main.gd _add_library_occluders`) – alles dahinter
zeichnet Godot nicht. Seit der Glasanbau einen Bogen in diese Wand hat, braucht der Verdecker dort ein Loch.

## Comments

03.12.2026: Der Verdecker in der Rückwand hat jetzt ein Loch so groß wie der Bogen (plus 10 cm Rand), die Teile links, rechts
und darüber bleiben (`Conservatory.passage_opening`). Testbilder: Garten, Häuschen, Häuser und Himmel sind durch den Bogen zu sehen.
