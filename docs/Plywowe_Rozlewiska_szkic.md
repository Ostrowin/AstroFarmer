# Pływowe Rozlewiska: szkic poziomu (etap 1 „Między Przypływami”)

> **Wygląd od 2026-12-22:** obowiązuje [Styl_graficzny.md](Styl_graficzny.md). Te kadry są w starym wyglądzie i nie są wzorem stylu. Oceniamy z nich układ, skalę i pomysły.

Notatka z 2026-12-19. **Szkic do akceptacji.** Plan zaakceptowany tego samego dnia („Akceptuję, szkicuj”), z propozycjami z pytań: [Plywowe_Rozlewiska_plan.md](Plywowe_Rozlewiska_plan.md). To bryły i nastrój, nie gotowe modele do gry.

Rendery: `art/source/sketches/tidal_*.png` i `tidal_10_cycle.gif`. Źródło: `art/source/tidal_shallows.blend`, skrypt `tools/blender/tidal_shallows_sketch.py`.

Teren to jedna mapa wysokości, a poziom wody jest **jedną liczbą**, tak jak ma być w grze. Kadry 1 i 2 (oraz 8 i 9) to dokładnie ten sam świat, zmienia się tylko ta liczba.

## Kadry

| Plik | Co pokazuje |
|---|---|
| `tidal_1_low_tide.png` | odpływ z lądowiska: lśniące dno, koral, skalne stoły, na horyzoncie Zatopiona Latarnia; Tidebelle otwarte |
| `tidal_2_high_tide.png` | to samo miejsce przy wysokiej wodzie: zostały wyspy i wierzchy stołów; Tidebelle zwinięte |
| `tidal_3_reading.png` | czytanie dna: po lewej sucha wydma i pas muszli, dalej wilgotny piasek, grząska plama, rynna z wodą |
| `tidal_4_mangroves_high.png` | wysoka woda: farmer idzie suchą stopą po korzeniach Rootline |
| `tidal_5_wreck.png` | Wrak „Nadziei” przy odpływie: rozdarty kadłub, kontenery, lampy |
| `tidal_6_bay.png` | Zatoka Old Clackera: krąg skał, płyty i wystające z wody kopuła z kleszczami (tylko zapowiedź, boss dostanie osobny szkic) |
| `tidal_7_night.png` | noc: świeci linia wody, rośliny i latarnia |
| `tidal_8_overview_low.png`, `tidal_9_overview_high.png` | cała mapa 400 × 400 m przy odpływie i przy wysokiej wodzie |
| `tidal_10_cycle.gif` | pełny cykl w 6 sekund |

## Co wyszło ze szkicu

- **Zalewanie:** przy wysokiej wodzie pod wodą jest 78% pola gry, a przy odpływie 23% (rynny i morze). Plan mówił o 55–60%. Z góry i z lądowiska większa różnica wygląda lepiej, więc proponuję zostawić ok. 75%. Warunek „najwyżej 40 m do azylu” sprawdzi dopiero test mapy.
- **Kolory:** perłowo-różowy piasek, turkusowa woda, ciemnofioletowe skały. Koral rośnie tylko poniżej wysokiej wody, więc skała sama pokazuje, dokąd sięga przypływ.
- **Tidebell:** pierwsza wersja wyglądała jak tulipan. Obecna to kielich z opadającym brzegiem i świecącymi nitkami.
- **Księżyc:** duży i blady, nisko nad morzem. Nie było go w planie. Tłumaczy przypływy, ale to nowa rzecz na niebie tej planety.

## Pytania do autora

1. **Nastrój i kolory:** tak zostaje?
2. **Księżyc** nad morzem: zostaje?
3. **Zalewanie** ok. 75% mapy zamiast 55–60%?
4. **Rośliny** (Tidebell, Rootline, Jellyleaf, Saltbloom, koral): czy któraś jest za ziemska? Najbardziej podejrzany jest Jellyleaf, bo jego liście wyglądają jak meduzy.
5. **Wrak i Latarnia:** kształt pasuje?

## Stan na 2026-12-19 (uzupełniony 2026-12-20)

- **Gotowe:** plan (zaakceptowany), skrypt szkicu, 9 kadrów 1600 × 900, plik `.blend`. W kodzie gry nic nie zmieniono.
- **GIF cyklu gotowy** (2026-12-20). Znany błąd: wodorosty wstają, zanim dojdzie do nich woda. Do poprawy przy następnym renderze szkicu (`render_cycle`, przełączanie `TIDE_PAIRS`); w grze ruch wodorostów policzy shader z poziomu wody.
- **Wznowienie:** `cycle` dorabia tylko brakujące klatki. Przerwanie w trakcie zapisu może uszkodzić ostatnią klatkę, więc przed wznowieniem trzeba ją usunąć.

```powershell
& "C:/Program Files/Blender Foundation/Blender 5.2/blender.exe" -b -noaudio -P tools/blender/tidal_shallows_sketch.py -- cycle
```

- Po zmianie terenu albo kamery trzeba usunąć cały folder klatek i wyrenderować GIF od nowa. Inne kadry: ta sama komenda z nazwą widoku (`low`, `high`, `reading`, `mangroves`, `wreck`, `bay`, `night`, `over_low`, `over_high`).
- **Kolejność biomów** (decyzja autora, przekazana 2026-12-20 przez sesję koordynującą): Pustynia → Rozlewiska → Kaniony → Jaskinie → Wyspy → Trawa. Plików wspólnych nie zmieniamy przed swoją kolejką.
- **Następny krok:** ocena szkicu przez autora, potem próba techniczna (ruchoma woda, pływanie, pomiar klatek) według [Shadery_dla_biomow.md](Shadery_dla_biomow.md). Do czasu kolejki tylko własne pliki: poziom wody jako zwykły `uniform` ustawiany z `TideClock`, pływanie w osobnej scenie próbnej, bez zmian w `player.gd`.
- **Różnica między szkicem a grą:** w szkicu woda jest przezroczysta, a w grze ma być nieprzezroczysta (wydajność). Płytkie dno i wzory światła namaluje sam shader wody, ale koral i wodorosty pod taflą znikną. Próba ma porównać obie wersje na zrzutach i w pomiarze: woda w całości nieprzezroczysta oraz przezroczysta tylko w wąskim, płytkim pasie przy brzegu.
- **Czeka na autora:** 5 pytań wyżej.

## Wstrzymane od 2026-12-22

Decyzja autora przekazana przez sesję koordynującą: czekamy na pierwszy kawałek gry w nowym stylu. Do sygnału autora bez renderów, prób technicznych i zmian w kodzie; punkt „Następny krok” wyżej też czeka.

- **Zostaje:** układ mapy, zasady gry, pomysły.
- **Do zrobienia po sygnale:** wygląd według [Styl_graficzny.md](Styl_graficzny.md), w tym nowy szkic do akceptacji.
- **Parametr `tide`** i inne wspólne rzeczy (światło, niebo, mgła) dodaje osobny agent wspólnego wyglądu; potrzeby zgłaszamy przez sesję koordynującą.
- **Pytania o układ i pomysły** (księżyc, ok. 75% zalewania, Jellyleaf, Wrak i Latarnia) nadal czekają na autora.
