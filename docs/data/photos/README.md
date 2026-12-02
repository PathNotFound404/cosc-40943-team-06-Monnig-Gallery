# Meteorite photos

Photos placed here are copied into the app by `app/tool/build_content.dart` and listed in each meteorite's `images` field. Run the script after adding or removing one.

A photo is matched to its meteorite in either of two ways:

- **By the name in the descriptions file.** The `PICTURES` column of `../meteoriteCollectionWithDiscription.json` names a file, such as `Toluca.png`. Put a file with that name here. A missing extension is fine: `nickel-iron-IVA-No.M-978-187x300` matches `nickel-iron-IVA-No.M-978-187x300.png`.
- **By Monnig number.** Name new photos after the meteorite: `M8.png`, then `M8-2.jpg`, `M8-3.jpg` for more. Use this for any photo not in the descriptions file.

Allowed types: `.png`, `.jpg`, `.jpeg`, `.webp`. The first photo for a meteorite is the one shown in the list (`UC-DAT-browse-database` step 4).

Who owns the photos and what credit they need is still open (`OI-54`). Don't add a photo until that's settled for it.
