# Kryształowe Kaniony: szkic poziomu (etap 1 „Rezonans”)

> **Wygląd od 2026-12-22:** obowiązuje [Styl_graficzny.md](Styl_graficzny.md). Te kadry są w starym wyglądzie i nie są wzorem stylu. Oceniamy z nich układ, skalę i pomysły.

Notatka z 2026-12-20. **Szkic czeka na akceptację autora.** Plan biomu: [Krysztalowe_Kaniony_plan.md](Krysztalowe_Kaniony_plan.md) (zaakceptowany 2026-12-19).

Źródło: `art/source/crystal_canyons.blend`, skrypt `tools/blender/crystal_canyons_sketch.py`. Teren jest mapą wysokości 400 × 400 m, jak w grze. To bryły do oceny nastroju, a nie gotowe modele. Nowych stworzeń tu nie ma, poza kluczami Hummers przy Mesie; stwory dostaną osobne szkice.

## Kadry

Wszystkie w `art/source/sketches/`.

| Plik | Co pokazuje |
|---|---|
| `canyons_1_rim_day.png` | widok z krawędzi: rozlewisko ok. 40 m niżej, po lewej Great Chord, w głębi skalny łuk; z przodu Bloodsap Tree i różowy Shardburst |
| `canyons_2_floor_day.png` | dno kanionu w cieniu: Chime'y, Staticgrass, w głębi rozsypane płyty Shardwalku |
| `canyons_3_reading.png` | „czytanie kryształów”, od lewej: Dullstone, Chime, Energy vein, Shardwalk |
| `canyons_4_great_chord.png` | Great Chord z dna, farmer dla skali, między ostrzami wyładowania |
| `canyons_5_hive_mesa.png` | Mesa Ula: wyloty tuneli z bursztynowej żywicy, nacieki, klucze Hummers |
| `canyons_6_amphitheatre_storm.png` | amfiteatr Shardcoila w burzy: szklista podłoga, Chime'y wokół, cztery Dullstone, pod podłogą zwinięte światło |
| `canyons_7_rim_night.png` | kadr 1 nocą: świecą żyły w ścianach i Great Chord |
| `canyons_7b_floor_night.png` | kadr 2 nocą |
| `canyons_8_overview.png` | mapa z góry: trzy kaniony schodzące się w rozlewisku, Mesa Ula z pomarańczowym szczytem, łuki, amfiteatr z prawej u góry |
| `canyons_9_chain.gif` | strzał w Chime, fale idą łańcuchem w głąb kanionu, płyty Shardwalku układają się w kładkę i po chwili znów się rozsypują |

## Co jest umowne

- **Skały i łuki** są zgrubne. W grze łuki dostaną te same warstwy co ściany.
- **Great Chord** w szkicu to trzy fale słupów: dwie wysokie i jedna niska. Ścieżki na szczyt i Tuning Forka jeszcze nie ma.
- **Światło pod podłogą amfiteatru** to tylko zapowiedź bossa, nie jego wygląd.
- **Krawędzie mapy** na kadrze 8 są ucięte; w grze zamknie je wysoki brzeg i góry tła.

## Jak to przełożyć na grę

Według [Shadery_dla_biomow.md](Shadery_dla_biomow.md):
- kryształ to nieprzezroczysta bryła z udawaną głębią i jaśniejszymi krawędziami,
- fala rezonansu to środek i promień w parametrach shadera, bez prawdziwych świateł,
- skała jest rzutowana z trzech stron,
- najwyżej 8 świateł naraz, bez cieni. W szkicu jest ich kilkadziesiąt, więc blask na skale policzy shader.

Wszystkie kadry są z Blendera. Kosztu w grze nikt jeszcze nie mierzył.

## Pytania do autora

1. **Nastrój:** śliwkowa skała, turkus i fiolet, zielonkawe burzowe niebo. Zostaje?
2. **Czytanie kryształów** (kadr 3): czy cztery rodzaje różnią się dość wyraźnie?
3. **Noc:** ściany pokryte siecią świecących żył. Tyle światła, czy mniej?
4. **Mesa Ula:** pomarańczowa żywica mocno odcina się od reszty. Pasuje?
5. **Great Chord:** taki kształt i wielkość, czy ma mocniej przypominać falę?
