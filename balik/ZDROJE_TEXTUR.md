# Zdroje fotografických textúr

Všetky textúry v priečinku `materialy` sú voľné diela pod licenciou **CC0** (bez obmedzení, uvedenie autora sa nevyžaduje).

- **Poly Haven** – https://polyhaven.com (napr. hessian_230, rough_linen, terry_cloth, caban, denim_fabric, brown_leather,
  gingham_check, fabric_pattern_07, knitted_fleece, poly_wool_herringbone, wool_boucle, quatrefoil_jacquard_fabric,
  curly_teddy_natural, green_metal_rust, rusty_metal_02, rust_coarse_01, corrugated_iron_02, distressed_painted_planks,
  old_wooden_floor_02, wood_table_worn, rough_wood, wood_cabinet_worn_long, clay_roof_tiles_02, terracotta_floor_tiles,
  white_plaster_rough_01, concrete_pavement, gravel_floor)
- **ambientCG** – https://ambientcg.com (Wicker004 → wicker_004, PaintedMetal010 → painted_metal_010, Rope001 → rope_001,
  Clay003 → clay_003)

Stiahnuté zo zrkadla CC0 aktív na GitHube (https://github.com/zuujis-cc0), zmenšené na 1024 px (podlahy 2048 px)
a uložené ako `<názov>_diff.jpg` (farba), `_nor.jpg` (normála, OpenGL) a `_arm.jpg` (AO, drsnosť, kovovosť).
Látky a nátery, ktoré hra farbí, sú prevedené na šedú kresbu so svetlým priemerom. `karo_modre` je modrá
farebná verzia fabric_pattern_07.

# Zdroje 3D modelov

Modely v priečinku `modely` pridané v decembri 2026 sú z **Poly Haven** (https://polyhaven.com, licencia **CC0**),
stiahnuté zo zrkadla https://github.com/zuujis-cc0 vo verzii 1K a zbalené do jedného súboru .glb
(textúry prekódované, drobné predmety 512 px): Rockingchair_01, Television_01, painted_wooden_nightstand,
painted_wooden_cabinet, painted_wooden_cabinet_02, painted_wooden_chair_02, painted_wooden_stool, wooden_stool_01,
plastic_monobloc_chair_01, tool_cart, metal_tool_chest, old_drill_press, barrel_stove, mantel_clock_01,
hanging_picture_frame_03, vintage_oil_lamp, Lantern_01, pot_enamel_01, jug_01, metal_jug, food_apple_01,
propane_tank, metal_jerrycan, metal_jerrycan_green, wicker_basket_02, wooden_bucket_01, wooden_bucket_02,
wooden_crate_01, wooden_broom, dustpan, watering_can_metal_01, rusted_spade_01, garden_hose_wall_mounted_01,
handsaw_wood, rubber_boots, vintage_suitcase, garden_gnome, rusted_wheel_rim_01.

## Zvieratá

- `sliepka.glb` – „Chicken animated“ od Čestmíra Dammera (projekt Kelgar), OpenGameArt, licencia **CC0**;
  textúra odvodená z fotografií Ricka Hoppmanna. Model s kostrou a animáciami prevzatý z prevodu
  v https://github.com/oosawak/cc0-monsters, pôvodné textúry (farba a normálová mapa) vložené späť do .glb.
- `kohut.glb` – „Rooster animated“ od Čestmíra Dammera (projekt Kelgar), OpenGameArt, licencia **CC0**;
  farba, normálová mapa aj tienenie (AO) vložené do .glb, nepotrebné animácie a UV sady odstránené.

## Obyvatelia Lipovca (postavy)

- `clovek_*.glb` – realistické postavy vytvorené z projektu **MakeHuman** (licencia **CC0**):
  základná sieť hm08, makro tvarové ciele (pohlavie, vek, váha, svaly, výška, proporcie), kostra
  „game_engine“ s váhami (z repozitára MPFB2, https://github.com/makehumancommunity/mpfb2) a oči
  (https://github.com/makehumancommunity/makehuman).
- Oblečenie, vlasy, obočie, fúzy, okuliare a obuv z oficiálnych CC0 balíkov MakeHuman/MPFB2
  (shirts01, pants01, skirts01, suits01, hair01, shoes01, hats01, glasses01, systémové a „crude“ súpravy),
  v prevode z https://github.com/lohanidamodar/makehuman-threejs (aktíva CC0 1.0). Použité kúsky:
  toigo_fisherman_sweater, toigo_long_full_skirt, toigo_female_suit, toigo_ballet_flats,
  toigo_ankle_boots_male, toigo_curled_under_bob, toigo_blunt_bob, toigo_inverted_bob, shift_dress
  (autor MRT), moustache_viking (Rehman Polanski), culturalibre_hero_boots_1 (culturalibre),
  spamrakuen_tbm_glasses_frames_01, fedora01, male_casualsuit03/04/05, male_elegantsuit01,
  male_worksuit01, female_casualsuit01, short01/02/04, ponytail01, afro01, shoes01/02/03, eyebrow001/006/007.
- Textúra kože, farby látok a dúhoviek sú vygenerované skriptom `nastroje/makehuman/mh_postava.py`
  (špecifikácie postáv v `vsetky.py`).
- `hrac/*.glb` – skladačka postavy hráča a kamaráta z tých istých CC0 zdrojov MakeHuman: 18 základov
  (muž/žena × 3 stavby tela × 3 odevy), samostatné účesy (aj zostrihané pod pokrývku hlavy), brady
  a okuliare, ktoré hra nasadí na spoločnú kostru a prefarbí podľa výberu v úprave postavy. Kúsky
  navyše: cortu_short_messy_hair a cortu_cargo_pants (Cortu Johnstone, CC0), bob02, long01, braid01,
  short03 (MakeHuman, CC0), male_crude_tshirt (MakeHuman/Elvaerwyn, CC0), crude_female_tshirt a
  crude_lab_glasses (Joel Palmius, CC0), beard_viking (Rehman Polanski, CC0), toigo_round_glasses_leopard
  (MRT, CC0) (skript `nastroje/makehuman/hrac.py`).
- `hrac/ruky_*.glb` – ruky z vlastného pohľadu z toho istého CC0 tela MakeHuman (predlaktie a ruka,
  rukáv bundy alebo trička vytvorený skriptom na mieru ruky, tkanina z textúr fabric_086 a denim_fabric); pracovná rukavica je vytvorená z tvaru ruky
  skriptom `hrac.py` (farby vo vrcholoch, pletenina z textúry knitted_fleece).
