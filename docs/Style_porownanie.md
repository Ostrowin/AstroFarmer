# Trzy kierunki grafiki: porównanie na prawdziwych kadrach

Notatka z 2026-11-26. **Do decyzji**, nic z tego nie jest włączone w grze. Każdy kadr to zrzut z Godota (te same modele, teren i światło), zrobiony 4 razy: obecny wygląd i trzy style.

- Zrzuty: `art/source/sketches/style_<kadr>_<0now|A|B|C>.png`; kadry: `base`, `forest`, `marsh`, każdy `day` i `night`.
- Skrypt: `tests/_style_shots.tscn` (z oknem):

```bash
"D:/Programy/Godot/Godot_v4.7.2-stable_win64.exe" --path . --windowed --resolution 1600x900 res://tests/_style_shots.tscn
```

  Argumenty po `--`: `level=base|forest|marsh`, `styles=0now,A,B,C`.
- Shadery: `tests/style_lab/` (`edges.gdshader` kontury z głębi i normalnych, `cinema.gdshader`, `ink.gdshader`, `pixel.gdshader`).

## A. Kinowa atmosfera

Ustawienia środowiska 3D: mgła wolumetryczna (promienie od słońca), AO, SSIL, bloom, tonemapper AgX, kontrast i nasycenie, rozmycie dalekiego tła (DOF), a na wierzchu gradacja (turkusowe cienie, ciepłe światła), winieta i ziarno.

- Plusy: modele zostają, poprawia każdy biom od razu, noc robi się niebieska i bioluminescencja zaczyna świecić.
- Minusy: najmniej charakterystyczny; koszt na GPU (potrzebne ustawienia jakości).

## B. Komiks tuszem (Moebius, Sable)

Kontury z bufora głębi i normalnych, płaskie tony w 4 stopniach jasności z zachowaniem barwy, pastelowa paleta na papierze, kreskowanie w cieniach.

- Plusy: najmocniejsza tożsamość; kontury oddzielają stworzenia od tła; proste modele wyglądają celowo.
- Minusy: gęste liście dają czarne plamy (trzeba wykluczyć trawę i liście z konturów, np. warstwą renderowania); noc wymaga osobnej palety.

## C. Pikselowe lo-fi

Obraz w około 400×225 bez wygładzania, 10 poziomów na kanał z ditheringiem Bayera, mocniejsze nasycenie i kontrast, grube kontury.

- Plusy: najtańszy (także na GPU), mocny klimat, brak detalu przestaje przeszkadzać.
- Minusy: gorsza czytelność w dali, UI musi pasować do pikseli, dzieli graczy.

## Rekomendacja

1. **A w każdym przypadku**: kilka ustawień środowiska poprawia grę i każdy z pozostałych stylów.
2. **B, jeśli gra ma mieć własną twarz**: następny krok to wykluczenie roślinności z konturów, nocna paleta i test w ruchu.
3. **C jako opcja graficzna** w ustawieniach, nie jako jedyny wygląd.

Galeria z przełącznikiem stylów (prywatna): https://claude.ai/artifact/WtGb6fzs25ePVcEAbMf25y
