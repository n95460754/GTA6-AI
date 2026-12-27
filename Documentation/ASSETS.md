# Assets and licences
Nothing comes from Rockstar Games or any other game.

| Asset | Source | Licence |
|---|---|---|
| Characters, hair, clothes, skins | MPFB / MakeHuman system assets | CC0 |
| Scanned props, ground and wall textures | Poly Haven | CC0 |
| Tower facades | ambientCG | CC0 |
| Vehicles, boats, palms, furniture | `Scripts/assetgen/make_vehicles.py`, `make_boats.py`, `make_props.py` | made for this project |
| Character animation | procedural, `make_characters.py` | made for this project |
| Sound and music | synthesised, `make_audio.py` | made for this project |
| Inter, Oswald, Pacifico | Google Fonts | SIL OFL 1.1 |

Pacifico and Oswald were modified: overlapping outlines were merged so 3D signs triangulate correctly.
The MakeHuman print on the T-shirts was removed; Kai's shirt has an original sun emblem.

Regenerating needs Python with `bpy`, `mpfb`, `numpy`, `scipy` and `opencv-python`. Run `download_sources.py` first, then the script for the asset.
