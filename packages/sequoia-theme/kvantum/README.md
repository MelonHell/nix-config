The Kvantum theme is based on
[MacSequoia-kde, Kvantum/MacSequoia](https://github.com/vinceliuice/MacSequoia-kde/tree/9d689859b541deb49731c900ef168c4985589b10/Kvantum/MacSequoia).
The build fills the palette and widget text colors in `Sequoia.kvconfig` from
the selected desktop scheme. The active and inactive toolbar fills in the
selected SVG use the same background colors as the KDE headers. The generated
theme is installed as `Sequoia-Dark`, as named in `Appearance.mjs`.

`MacSequoiaDark.svg` uses the desktop's `selectionBackground` for active
slider and progress fills, toggled combo boxes, and the menu item highlight.
The highlighted resize grip uses `focus`. Menu, tooltip, and dock widget
surfaces use `complementaryBackground`.

`kvantumButtonBackground` supplies the neutral button and combo box fill.
`kvantumPressedComboBackground` supplies the pressed combo box fill.
`kvantumControlGlyph` colors chevrons and tree expanders, and
`kvantumInputBackground` and `kvantumInputFocus` supply the line edit surface
and focus paint. The SVG retains its opacity, gradients, shadows, and geometry
hints. An alternate SVG can use these same placeholders or supply its own
paint values.

See the [upstream license](../color-schemes/LICENSE) from the same revision.
