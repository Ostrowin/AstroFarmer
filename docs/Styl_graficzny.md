# Styl graficzny: bajkowy film z siłą Raymana

Decyzja autora z 2026-12-22, **finalna**. To jedyna obowiązująca kartka o wyglądzie gry. Wszystkie wcześniejsze decyzje o stylu są nieaktualne, także te w skryptach i starych szkicach w `art/source/sketches/`. Nie proponujemy nowych stylów, chyba że autor sam o to poprosi.

**Jedno zdanie:** bajkowy film o małym farmerze w wielkim, dziwnym świecie, zbudowany z grubych, prostych kształtów i mocnych kolorów.

Kadry wzorcowe: `art/source/look_frames/img/FA_M.jpg` (farma), `MA_M.jpg` (bagno), `FO_M.jpg` (las grzybów), `PE_M.jpg` (Frost Peaks), `ME_M.jpg` (łąka, dodany 2026-12-22 po wyborze palety). Źródło: `art/source/look_frames/godot_src/main4.gd` i `paint.gdshader`. To sceny próbne, nie kod gry.

## Z filmu

- **Jeden kolor rządzi krainą**, drugi to mały, kłujący akcent.
- **Trzy plany:** ciemniejszy przód, czytelny środek, dal rozjaśniona mgłą w kolorze nieba.
- **Światło zza rzeczy:** wielka tarcza albo jasne niebo za sylwetkami, jasna krawędź na postaciach.
- **Powietrze:** mgła przy ziemi, kilka smug światła, świetliki lub płatki. Nigdy tyle, żeby zasłonić drogę.
- **Skala:** w kadrze jest coś olbrzymiego, a farmer jest mały.

## Z Raymana 2

1. **Grube, proste kształty.** Rzecz ma być rozpoznawalna jako czarna plama. Pnie, łapy i kapelusze grubsze niż w naturze, krzywe i zakręcone.
2. **Malowane tekstury.** Widać plamy farby, ale spokojniej niż w starym Raymanie. Bez fotografii i bez szumu.
3. **Duże plamy koloru.** Mniej drobnicy, za to większej: połowa kęp trawy, każda szersza; mniej liści, każdy większy.

## Ile nasycenia

| Miejsce | Nasycenie | Kolor rządzący | Akcent |
|---|---|---|---|
| Farma | pełne, wesołe | mięta | koral, fiolet, żółty |
| Łąka | pełne, ciepłe | miód na ziemi, reszta ma własne barwy ([kolory](Laka_nowy_styl_plan.md)) | świeci tylko niebieski `#4a5cff` |
| Las grzybów | pełne, na ciemnym tle | fiolet | turkus blaszek, bursztyn półek |
| Frost Peaks | średnie | biel i błękit | pomarańczowe ciepło |
| Bagno | niskie, jeden ton | zielony, niebieski albo czerwony (`MarshMood`) | różowy, w czerwonym pomarańczowy |
| Nowe krainy | wybrać przed szkicem; Szklana Pustynia musi odróżnić się od miodowej łąki | jeden | jeden |

Pełne nasycenie działa, gdy jest gdzie odpocząć wzrokowi: jasna ścieżka, ciemne tło albo niebo bez szczegółów.

## Noc: wspólna dla wszystkich krain

Decyzja autora z 2026-12-22. Wzór w grze: noc bagna, przyjęta 2026-12-23 (`art/source/sketches/look_5_marsh_night.jpg` i `.mp4`). Szkic: noc łąki, [Laka_nowy_styl_plan.md](Laka_nowy_styl_plan.md), punkt 4.

- **Ciemna noc z bioluminescencją**, która robi wrażenie. Sylwetki i drogę nadal widać.
- **Świat rozświetla się tam, gdzie idzie farmer:** od kroków biegnie fala światła. Efekt jest jeden dla całej gry i robi go agent wspólnego wyglądu.
- **Farmer nie ma własnego światła** i może ginąć w mroku. W krainach z nowym wyglądem latarka jest na początku nocy zgaszona, a gracz włącza ją klawiszem (decyzja autora z 2026-12-23). W starym wyglądzie działa jak dotąd. Lepsze światło (świecący dron, noktowizja, latarka jako nagroda) autor zostawia na późniejsze etapy gry.
- **Każda kraina ma swój kolor i to, co świeci.** Propozycje do szkiców: farma uprawy i trawa, łąka końcówki traw i żyły na łuku, bagno rzęsa i woda, las grzybnia, Frost Peaks śnieg i lód.
- Zagrożenia, uprawy i znajdźki muszą być czytelniejsze niż ozdobne światło. Fala nie wskazuje drogi do bossa.
- Efekt mieści się w budżecie klatki krainy. Mierzyć nocą, bo tam zapasu jest najmniej.

## Czego nie robić

- Wszystko naraz w mocnych kolorach i tej samej wielkości. To był główny błąd starego wyglądu.
- Czarnych konturów, kropek komiksowych i pikseli na stałe.
- Realistycznych materiałów i zdjęciowych tekstur.
- Ziemskich roślin i zwierząt, twarzy na roślinach.
- Poświaty na wszystkim. Świeci to, co ważne, i ma cieniowanie, a nie jest płaską plamą.

## Sprawdzenie przed pokazaniem autorowi

1. Cały kadr z kamery gry, nie sam model na pustym tle.
2. Zmruż oczy: widać farmera i cel?
3. Wersja szara: trzy plany nadal się różnią?
4. Obok kadru wzorcowego: wygląda jak ta sama gra?
5. Czas klatki na GTX 1050 w 1080p: cała gra ma 16,7 ms.

## Sprzątanie po starym wyglądzie

Obowiązkowy ostatni krok każdej krainy, polecenie autora z 2026-12-22. Dopiero **gdy nowa wersja jest w grze i autor ją zaakceptował**:

1. Spisz modele, tekstury, shadery, skrypty, testowe sceny i zrzuty swojej krainy, które zastąpiła nowa wersja.
2. Sprawdź, że nic ich nie używa: nazwa pliku, `uid` z pliku `.import` i ścieżki składane w kodzie (`"res://…/%s.glb"`).
3. Usuń to, co jest w gicie i czego nikt nie używa, razem z plikami `.import` i `.uid`. Popraw odwołania w dokumentach.
4. Pliki spoza gita (`git status`: `??` albo ignorowane) usuwa się dopiero po zgodzie autora, bo nie da się ich odzyskać.
5. Rzeczy wspólnych (`Stylize`, `ColorGrade`, `Clouds`, `DayNight`, wspólne shadery) nie usuwa agent krainy. Zgłasza je Zarządcy, bo używają ich inne krainy.
6. Uruchom `tests/run_tests.ps1` i podaj autorowi listę usuniętych rzeczy.

Zostają: projekty stworów, układy map i zasady gry, nawet jeśli ich szkice mają stary wygląd.

## Koszt

Sceny próbne na GTX 1050, 1920×1080, bez wrogów i interfejsu:

| Kadr | Pełna jakość | Odchudzony |
|---|---|---|
| Farma | 37,5 ms | 11,6 ms |
| Bagno | 32,7 ms | 10,9 ms |
| Las grzybów | 50,2 ms | 11,5 ms |
| Frost Peaks | 34,2 ms | 14,2 ms |

Odchudzenie: cienie 4096 na krótszym dystansie i bez zmiękczania, FXAA zamiast MSAA, trawa bez cienia, obraz liczony w 75% rozdzielczości i powiększany (FSR). Ok. 5 ms z tego to prosta poświata na ekranie, którą trzeba w grze zastąpić tańszą.

## Jeszcze nieustalone

Ruch, wrogowie, interfejs i to, które obecne modele zostają. Rozstrzygnie to pierwszy kawałek zrobiony w prawdziwej grze.
