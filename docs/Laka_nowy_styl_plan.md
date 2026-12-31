# Łąka: plan przejścia na nowy styl

Stan na 2026-12-28. **Paleta (miodowa B2), noc i cztery stworzenia są zaakceptowane. Mapa ma 380 × 380 m z ośmioma miejscami i jest w kodzie gry od 2026-12-27 (punkt 11).** Nowego wyglądu gracz jeszcze nie widzi. Zestaw światła działa z `look=new`, autor go jeszcze nie widział. Krater i Weepstalker są w grze pod nowym wyglądem (F5 albo `look=new`), a ziemia, trawa i rośliny tylko w próbie (punkt 12). Styl opisuje [Styl_graficzny.md](Styl_graficzny.md), a wspólne światło, niebo i mgłę [Wspolny_wyglad_plan.md](Wspolny_wyglad_plan.md). Ten plik mówi tylko o łące (`scenes/levels/expedition_meadow.tscn`).

Oznaczenia: **[Z]** zmierzone wcześniej, **[K]** sprawdzone w kodzie, **[P]** szacunek lub propozycja. Na potrzeby planu nic nie uruchamiano. Wygląd oceniałem ze starszych zrzutów (`trees_ingame_5`, `7` i `21`, `chars_0_lineup_meadow.png`), zrobionych przed chmurami i `ColorGrade`. Modele bez zrzutu, czyli nora, źródło i znajdźki, oceniłem tylko z opisu i nazw materiałów. Potwierdzi je krok 0.

## 1. W skrócie

- Łąka ma dziś prawie ten sam kolor ziemi co farma, te same drzewa i te same skały. Główne zadanie to **zrobić z niej dzikie miejsce, którego nie da się pomylić z farmą**.
- Paleta: **miodowa B2**, wybrana przez autora 2026-12-22 (punkt 3). Kadr wzorcowy: `art/source/look_frames/img/ME_M.jpg`.
- Olbrzym łąki: **kamienny łuk na horyzoncie**, przez który o zmierzchu świeci tarcza słońca.
- **Mapa jest mniejsza** (decyzja autora z 2026-12-27): propozycja 380 m boku zamiast 570. Środek z lądowiskiem, norą i źródłem zostaje na swoim miejscu, liczba znajdziek bez zmian (punkt 11).
- Przebudzenie, burza i Uwaga planety zniknęły z gry; zastępuje je [Danger](Danger_plan.md), który nie zmienia pogody.
- Najwięcej pracy to stworzenia: cztery nowe modele według przyjętych szkiców. Wrogów ma być mało, za to silni i wielcy ([Wrogowie_zasady.md](Wrogowie_zasady.md), punkt 2).
- Do gry nic nie wchodzi, dopóki farma nie jest skończona, a autor nie odpowie na pytania z punktu 10.

## 2. Spis: co widać na łące

Oceny: **zostaje**, **przemalować** (kształt dobry, zmienia się kolor i materiał), **od nowa**, **usunąć**.

### Ziemia i rośliny

| Rzecz | Dziś | Ocena | Powód |
|---|---|---|---|
| Kształt terenu (`TerrainRing`) | płaski środek, wzgórza dookoła | **zostaje**, mniejszy | ta sama zasada, nowe wymiary w punkcie 11 |
| Kolor ziemi (`ground_meadow.tres`) | turkus, fioletowe łachy, drobne kropki | **przemalować** | prawie mięta farmy; kropki to drobnica. Potrzebne 2–3 wielkie plamy i jaśniejsze polany dla oka |
| Trawa (`Bioluminescence`) | 280 tys. cienkich kępek po 3 źdźbła | **od nowa** | źdźbła jak igły. Potrzebna połowa sztuk, każda szersza i wygięta |
| `lanternwood` (drzewo z lampionami) | turkusowa korona, ziemski pokrój | **przemalować**, grubszy pień | najbliżej drzew z kadru farmy, więc na łące rzadziej |
| `ribbon_weeper` (wstęgi do ziemi) | fioletowo-różowe wstęgi | **przemalować**, grubszy pień | najmocniejsza i najbardziej obca sylwetka; proponuję ją na główne drzewo łąki |
| `anemone` (ukwiał) | gruby pień, pomarańczowe czuby | **przemalować** | kształt już pasuje do stylu |
| `spiral_frond` | pióropusz na chudym pniu | **usunąć z łąki** | wygląda jak palma |
| `prism_fan` | piętra bladych płytek | **usunąć z łąki** | drobny, blady, ginie w tle |
| `spiral_pine` (`tree_cone`) | turkusowy świerk | **usunąć z łąki** | ziemska choinka |
| `lantern_parasol` | parasol z lampionami | **przemalować** | czytelny z daleka, nocą daje światło |
| Drzewa-grzyby (`cap_tree`) | 5 kształtów, 5 losowych palet | **przemalować**, mniej sztuk | dobry kształt, ale wielkie grzyby to znak Grzybowego Lasu |
| Krzewy `puffbush`, `tendrilbush` | kule i macki, 3 kolory | **przemalować**, mniej i większe | dziś 2400 krzaków to główna drobnica |
| `fernclump` | paproć | **od nowa** | ziemska paproć; w jej miejsce gruby zwinięty pęd, jak spirale z kadru farmy |
| Drzewa na wzgórzach (`HillTrees`) | te same gatunki | **przemalować** razem z resztą | mają być ciemnymi sylwetkami środkowego planu |

### Skały, budowle i tło

| Rzecz | Dziś | Ocena | Powód |
|---|---|---|---|
| Głazy (`boulder`) | gładkie, 5 losowych palet | **przemalować** | bryła dobra; jeden kolor cienia zamiast pięciu palet |
| Iglice (`spire`) | stos bloków z czapą | **przemalować**, pogrubić | świetna sylwetka, trzon za chudy |
| Kryształy (`crystal_cluster`) | wiele kolorów | **przemalować** na kolor akcentu | akcent ma być jeden |
| Kryształy-znajdźki | turkusowe, małe | **zostaje** kolor | muszą się różnić od ozdób: kryształ do zebrania świeci i się rusza, ozdoba nie |
| Góry (`MountainRange`) | tarasy, granie, łuk, muszla | **przemalować** | kształty wielkie i obce; mniej warstw i linii, więcej plamy |
| Kamienny łuk | w losowym miejscu, zależnie od świata | **zostaje**, przypiąć na stałe | olbrzym łąki (punkt 4) |
| Nora Thornbacka (`den_painted.glb`) | skały, kości, gałęzie, tekstury typu PBR | **wstrzymana** razem z Thornbackiem | realistyczne tekstury; ma być gruba kolczasta skorupa z ciemnym wejściem. Miejsce i kolizja bez zmian |
| Lądowisko i latarnia (`evac_beacon_painted.glb`) | szary metal, tekstury PBR | **podmienić** na gotowe `LandingPad` | nowe lądowisko powstało na bagnie i ma tę samą kolizję [K] |
| Słup światła (`EvacBeam`) | turkusowy, w dzień wielki i blady | **zostaje**, węższy i miękki | wąską wersję włącza samo `LandingPad` [K] |
| Mgliste źródło (poziom II) | kamienie, trzciny, kulki mgły | **przemalować**, trzciny i mgła od nowa | trzciny są ziemskie, a mgła to widoczne kulki |

### Stworzenia

Zasady gry, zdrowie, prędkości i kolizje zostają. Kierunek „kosmiczne, nie ziemskie” autor przyjął 2026-11-30 ([Postacie_plan.md](Postacie_plan.md)).

| Stworzenie | Dziś | Ocena | Propozycja | Czuły punkt [P] |
|---|---|---|---|---|
| **Thornback** | fioletowy jaszczur | **wstrzymany** | autor 2026-12-23: pomijamy, prawdopodobnie wypadnie z gry. Nie robić szkicu ani modelu. Wcześniejszy szkic: gruba kopuła na pięciu ramionach z kolcami, ramiona krótsze i grubsze, żeby nie był pająkiem | środkowe z trojga oczu |
| **Muncher** | kulka z uszami, jak chomik | **od nowa** | obręcz **odrzucona** przez autora 2026-12-22, bo wygląda mechanicznie. Sakwa, mop i mostek też **odrzucone** (2026-12-22). Kierunek autora: coś podobnego do pokemona Dunsparce. Czyli pulchny, zaspany wężyk z malutkimi płetwami i świdrowatym ogonem, ale własny projekt, nie kopia. Z trzech wersji autor wybrał **Śpiocha** (długi, leży na brzuchu) i zgodził się na trzy poprawki krytyka. Są w szkicach `muncher_sleeper_3_day.jpg` i `muncher_sleeper_4_night.jpg`: gruby ogon zwinięty w spiralę nad grzbietem jak pędy łąki (spłoszony go rozwija), wypukły guzek na czole z jasną obwódką, u jedzącego równe powieki, wypchany policzek i liść w kąciku uśmiechu. **Zaakceptowany przez autora 2026-12-23.** Na później, na życzenie autora: wrócić do niego i dodać więcej szczegółów i detali | jeden mały świecący organ |
| **Pollenbug** | pszczoła w paski | **od nowa** | pękaty worek pyłku pod dwiema grubymi płetwami | świecący worek |
| **Lumimoth** | ćma, z boku płaska smuga | **od nowa** | gruby lampion z trzema płatami, które się składają | jądro lampionu |
| **Drifter** | meduza, 2,4 m | **od nowa** | przygarbiony stwór pod kapturem z grubych zachodzących płatów, zwinięta spirala na czubku, trzy ramiona z limonkowymi końcówkami, zmrużone oczy | świecąca kropla w piersi |

- Pierwsze szkice Pollenbuga, Lumimotha i Driftera: `meadow_flyers_1_day.jpg`, `meadow_flyers_2_night.jpg` (2026-12-23). Krytyk: Pollenbug i Lumimoth po drobnych poprawkach, Drifter do przeróbki sylwetki (za bardzo ziemska meduza); szczegóły w `Krytyka_kadrow.md`.
- Druga wersja po uwagach krytyka: `meadow_flyers_3_day.jpg`, `meadow_flyers_4_night.jpg` (2026-12-23). Autor zgodził się na wszystkie cztery poprawki i sam podkreślił, że Drifter patrzył zbyt przyjaźnie. **Autor zaakceptował wszystkie trzy stworzenia 2026-12-23.** Modele do gry powstaną dopiero po farmie, na sygnał koordynatora.
- Dziś żadne z nich nie ma czułego punktu [K]. Dodaję tylko metodę `crit_spot()`; same trafienia krytyczne włącza sesja „Walka”.
- Szkic Thornbacka ma ok. 2,9 m szerokości, a zasięg ataku to 1,8 m [K]. Model trzeba dopasować do zasięgu, a nie odwrotnie, inaczej gracz będzie obrywał „z powietrza” albo wchodził w ramiona.
- Stare modele zostają na dysku: `thornback.glb` używa Rot Thornback, `muncher.glb` Rotling, a `lumimoth.glb` towarzysz Lantern Moth [K].

### Znajdźki, pogoda i noc

| Rzecz | Ocena | Powód |
|---|---|---|
| Nasiona, próbki, pyłek, nawóz, kolec | **przemalować**, część większa | wspólne dla gry. Mają się czytać kształtem, bo kolorów jest wiele |
| Artefakt (`relic.glb`) | **przemalować** | klejnot nad cokołem jest czytelny |
| Moonpetal, Glowcap, Starfall (noc) | **przemalować** | tylko nocą, więc wystarczy mocny kształt i własne światło |
| Spore Pod (poziom II) | **zostaje** | należy do Grzybowego Lasu, niech wygląda obco |
| Dziki krzew Voidberry | robi farma | ten sam model co uprawa |
| Plamy mchu w nocy | **usunąć** | na zrzucie to kwadraty jak z pikseli; zastąpi je świecenie w shaderze ziemi |
| Świetliki i zarodniki | **od nowa** | nocne kwadraciki; mają być miękkie, większe i rzadsze, w dzień płatki lub pyłek |
| Świecące ślady stóp, odginanie trawy | **zostaje** | „wszystko się rusza” już działa |
| Światła pod grzybami | **zostaje**, mniej | jedno światło na gaj zamiast na każdy grzyb |
| Noc | **od nowa** (wspólny wygląd) | dziś prawie czarna, świeci wszystko naraz, także pnie |
| ~~Przebudzenie 50 / 75 / 100 i burza~~ | **odpada** | usunięte z gry 2026-12-27; Danger nie zmienia pogody |

## 3. Paleta: miodowa B2 (wybór autora z 2026-12-22)

Autor obejrzał trzy kadry jednotonowe, uznał je za zbyt monotonne i poprosił o więcej kolorów. Z drugiej serii wybrał **B2**. Zasada dla łąki: **miód rządzi ziemią, a reszta ma własne barwy**, podobnie jak na farmie. Odrzucone kadry A2 (koralowy) i C2 (kobaltowy) leżą w `art/source/sketches/meadow_look_*.jpg`.

| Rzecz | Światło | Cień |
|---|---|---|
| Ziemia | `#eeb040` | `#b46c34` |
| Trawa główna, miodowa | `#f8c044` | `#b46c30` |
| Trawa w plamach, różowa | `#f0788c` | `#9c3860` |
| Trawa w plamach, morska | `#58c0b0` | `#1f7080` |
| Jasne polany | `#fff6dc` | `#e8cca0` |
| Pnie | `#44488c` | `#1e2050` |
| Drzewa ze wstęgami, malinowe | `#e85a70`, `#ff9a6c` | `#8c2c58`, `#c4504c` |
| Drzewa ze wstęgami, złote | `#ffc84c`, `#ffe69a` | `#c87430`, `#dc9a48` |
| Ukwiały i ich czubki | `#58c8c0`, `#ffe08a` | `#22789c`, `#e0a040` |
| Parasole | `#8a5ad0` | `#442c84` |
| Zwinięte pędy | `#3c8ca0` | `#1c4870` |
| Skały | `#746c9c` | `#38325c` |
| Łuk | `#c89cb0` | `#806488` |
| Góry | `#a4a0c8` | `#6c6c9c` |
| Drobne kwiaty | `#ff6a60`, `#a080f0` | `#c03050`, `#5840b0` |

- **Akcent, który świeci:** niebieski `#4a5cff`. Tylko lampiony, kryształy-ozdoby i jądra stworzeń.
- **Niebo i powietrze:** góra `#2f9ab8`, środek `#9ad8d4`, blask `#ffeaa8`, mgła `#e8cfa8`.
- **Światło:** słońce `#ffeab8`, odbicie z góry `#c0b4b0`, z dołu `#40305a`.
- To wartości ze sceny próbnej. W grze dostroi je krok 3.

Czego pilnować przy tej palecie:

- **Żółty kapelusz na miodowej trawie.** Farmer potrzebuje jasnej krawędzi, a polany muszą zostać jasne.
- **Nie za dużo morskiego.** Morska trawa to małe plamy, inaczej wróci mięta farmy.
- **Turkusowe znajdźki.** Ukwiały i część trawy mają podobny kolor, więc kryształ do zebrania musi świecić i się ruszać. Sprawdza to krok 11.
- **Szklana Pustynia** ma pomysł na zbliżone kolory. Zgłoszone Zarządcy.

## 4. Kadr wzorcowy łąki

`art/source/look_frames/img/ME_M.jpg`, 1920 × 1080, kamera za plecami farmera, późne popołudnie. Źródło: `art/source/look_frames/godot_src/main5.gd` (`ME_B`). To szkic spoza gry. Zawiera:

- **Przód (0–8 m), ciemniejszy:** szerokie, wygięte kępy trawy w cieniu. Po lewej gruby zwinięty pęd wchodzi w kadr, po prawej głaz z kępą kryształów w kolorze akcentu.
- **Środek (8–60 m), czytelny:** mały farmer na jasnej polanie bez trawy, przed nim trzy pełzające Munchery. Z boku gaj `ribbon_weeper` ze wstęgami prześwietlonymi od tyłu. Jedna iglica i jeden Pollenbug nad krzewem.
- **Dal, rozjaśniona mgłą:** wzgórza z ciemnymi koronami, za nimi góry jako dwie–trzy blade plamy.
- **Olbrzym:** kamienny łuk na horyzoncie, wielokrotnie wyższy od drzew. W jego prześwicie stoi tarcza słońca i rzuca przez łuk kilka smug światła.
- **Powietrze:** niska mgła między pniami, kilkanaście dużych płatków w ruchu.

**Łuk nie prowadzi do przeciwnika.** Proponuję przypiąć go na zachodzie, bo nora leży na północy [K]. Słońce gry zachodzi właśnie na zachodzie [K], więc tarcza wejdzie w łuk o zmierzchu. Stoi za ścianą poziomu i jest tylko widokiem.

**Noc.** Autor zaakceptował noc 2026-12-22 z trzema poprawkami krytyka. Kadr z poprawkami, do ostatniego spojrzenia autora: `art/source/sketches/meadow_look_B2_honey_night5.jpg` i `.mp4`. Zasady:

- **Farmer nie ma własnego źródła światła i może ginąć w mroku.** To ciemna, pełna sylwetka z delikatnym światłem od góry na rondzie kapelusza i ramionach. Decyzja autora: dotyczy to nocy wszystkich krain, na razie tylko w renderach. Latarki w grze nie ruszamy. Światło może wrócić później jako coś do zdobycia, na przykład latarka, świecący dron albo noktowizja; to pomysły, nie plan.
- **Jeszcze ciemniej.** Świecąca część każdej rośliny jest mniejsza i świeci trochę słabiej.
- Z oceny krytyka: stworzenia mają jedną miękką jasność od góry i mocne jądro, bez pierścieni, pędy świecą tylko na końcu spirali, wstęgi tylko na dolnej ćwiartce, fala jest najmocniejsza na trawie, a słaba na polanie.

Co świeci nocą na łące:

| Rzecz | Gdzie | Kolor |
|---|---|---|
| Trawa | końcówki, gdy przechodzi fala | `#38e6e0`, `#5aa0ff`, `#46ffd0` |
| Ziemia i polany | słaby pierścień fali | `#1fb8c8`, `#6cecff` |
| Wstęgi drzew | dolna ćwiartka, najjaśniejsze czubki | miodowe `#ffae3c`, turkusowe `#3ce8d8` |
| Ukwiały | górna strona czubków | `#ffc45a` |
| Parasole | zewnętrzna część spodu | `#7a6cff` |
| Zwinięte pędy | koniec spirali | `#40f0e0` |
| Kamienny łuk | cienkie żyły | `#58d8ff` |
| Kwiaty | kapelusze, słabo | `#ff5a9a`, `#7a8cff` |
| Stworzenia | krawędź i jądro, mocniej niż rośliny | `#58e8ff`, `#6f86ff` |

Jak działa fala (wartości ze szkicu, dla agenta wspólnego wyglądu):

- **Kształt:** pierścień na ziemi ze środkiem przy farmerze, szeroki na ok. 0,8 m, o miękkich i lekko nierównych brzegach.
- **Szybkość w grze: 9 m/s** (wspólna fala, `NightWave`), bo wolniejsza zostawała za kamerą i nie było jej widać. Wygląd czeka jeszcze na akceptację autora na bagnie. Włącza ją klucz `"wave"` w `LandLook.TUNE`. W szkicu łąki było ok. 2,2 m/s, nowy pierścień co 3 s i odstęp ok. 6,6 m; te liczby już nie obowiązują.
- **Zasięg:** zaczyna się 1–2,4 m od farmera, a połowę siły traci po ok. 12 m.
- **Zanikanie:** płynne, z odległością. Poza falą trawa jest ciemna (poniżej 1% siły fali), więc rozświetlają się tylko końcówki w pasie pierścienia.
- **W grze [P]:** pierścień rusza przy krokach, najwyżej jeden co ok. 3 s. Gdy farmer stoi, nowe nie powstają. Lądowanie po skoku może dać mocniejszy.
- **Ślady:** jasne `#7cf6ff`, gasną do ciemnego błękitu. W szkicu to owale, w grze mają kształt buta.
- Liczy to shader z pozycji farmera i czasu, bez dodatkowych lamp. Kosztu nie zmierzono.

Zostaje też wersja szara.

## 5. Kroki

Każdy krok ma osobną akceptację. „Przed i po” to zrzuty z tego samego miejsca, obok kadru wzorcowego, z czasem klatki. Nowa rzecz ma najpierw szkic.

| # | Krok | Co zobaczy autor | Co już jest gotowe |
|---|---|---|---|
| 0 ✔ | Zrzuty i pomiar stanu obecnego: start, gaj, nora, źródło, noc. Bez burzy | arkusz „jak jest” | skrypty pomiaru z farmy (`_farm_bench`, `_look_bench`); kadry łąki do dopisania |
| 1 | Kadr wzorcowy i paleta | — | **gotowe:** dzień, noc, paleta. Brakuje tylko wersji szarej |
| 2 ✔ | **Mniejsza mapa** (nowy krok): wymiary, nowe miejsca na znajdźki, krzewy i artefakty, liczby rzeczy. Jeszcze w starym wyglądzie | [rzut](../art/source/sketches/meadow_map_1.jpg), potem spacer po mapie | **gotowe:** rzut i lista współrzędnych (`meadow_map_1.json`) |
| 3 | Nowy wygląd: niebo, tarcza, światło, mgła, cienie chmur | przed i po | kod wspólny działa na bagnie i farmie; brakuje wartości łąki w `LandLook.TUNE` |
| 4 | Ziemia: wielkie plamy, jasne polany | przed i po | sposób malowania z farmy (`farm_ground.gdshader`) na wzór; kolory i układ polan własne |
| 5 | Trawa | szkic gęstości, potem przed i po | kształt kępy z farmy (wariant B, ok. 1,5 ms [Z]). Kod siedzi w `FarmLook`, więc trzeba go wydzielić (punkt 7) |
| 6 | Drzewa i rośliny: `ribbon_weeper`, `lantern_parasol` (główne), koral i grzyb, rzadko `lanternwood` | szkic sylwetek trzech brakujących, potem przed i po | **gotowe w `LandFlora`:** koral, grzyb, zwinięty pęd. **Do zrobienia:** `ribbon_weeper`, `lantern_parasol`, `lanternwood` |
| 7 | Głazy, filary, kryształy oraz osiem miejsc z wielkimi ozdobami | szkic miejsc, potem przed i po | **gotowe w `LandFlora`:** głazy, 2 filary, kryształy, z próbą w palecie łąki. Do sprawdzenia, jak wyglądają powiększone 2–3 razy |
| 8 | Łuk na zachodzie i góry w tle | przed i po ze startu i o zmierzchu | wieże i kopuła z farmy (`farm_horizon.scn`) i ich shader. **Do zrobienia:** łuk i układ gór. Muszlę zostawiam farmie, bo stoi za jej bramą |
| 9 | Lądowisko, źródło; nora czeka na decyzję o drapieżniku | szkic źródła, potem przed i po | lądowisko **gotowe** (`LandingPad` z bagna); na źródło wzór wody i brzegu z farmy, której szkic źródła czeka jeszcze na autora |
| 10 | Muncher, Drifter, Pollenbug, Lumimoth, każde osobno; nowe liczby stworzeń | model w ruchu, potem w grze | szkice przyjęte; modele, ruch i czułe punkty do zrobienia |
| 11 | Znajdźki i dzikie krzewy: czy widać je w nowej trawie | arkusz z 5, 15 i 30 m, dzień i noc | krzew Voidberry ma nowy model na farmie; reszta do zrobienia |
| 12 | Noc i mgła poziomu II. **Bez Przebudzenia i burzy** | arkusz: dzień, zmierzch, noc, mgła | fala światła `NightWave` działa na bagnie; włącza ją jedna wartość |
| 13 | Pomiar, oszczędności, całe `tests/run_tests.ps1` | tabela czasów i krótki film | — |
| 14 | Akceptacja całości, potem sprzątanie (punkt 9) | lista usuniętych rzeczy | — |

**Thornback nie ma kroku.** Jest wstrzymany; jego model i nora zostają w starym wyglądzie do decyzji autora (punkt 10).

Zmiana mapy jest zaraz po pomiarze, bo ziemia, trawa i rośliny powstaną wtedy od razu we właściwym układzie. Najwięcej nowej pracy zostaje w krokach 6 (trzy drzewa), 8 (łuk) i 10 (stworzenia).

Kroki 0 i 13 wymagają wolnej karty i jedynego okna gry.

### Co może zmienić bagno

| Ustali bagno | Co wtedy zmieniam na łące |
|---|---|
| Ruch (wiatr, chód stworów) | kroki 5, 6 i 10 biorą te same tempo i siłę |
| Noc | krok 12 i nocny szkic. Kadr dzienny zostaje |
| Wygląd wrogów: krawędź, oczy, detal | krok 10. Dlatego stworzenia są późno |
| Które modele zostają | oceny „przemalować” w punkcie 2 |
| Trawa i ziemia na `look.gdshaderinc` | kroki 4 i 5 korzystają z gotowego kodu |

## 6. Budżet klatki

Limit 16,7 ms na GTX 1050 w 1920 × 1080. Stara łąka i farma: 11,5–12,8 ms [Z]. Wspólny plan dopuszcza 15 ms bez walki. **Mój cel: 14 ms bez walki** [P], bo potem dojdą walka i nowe stworzenia.

| Część | Dziś, farma i łąka [Z] | Cel [P] |
|---|---|---|
| Cienie słońca | 1,5–2,7 | do 2,3 |
| Ziemia | 1,4–2,1 | do 2,0 |
| Drzewa | 0,9–2,5 | do 2,3 |
| Trawa i krzewy | brak osobnej liczby | do 1,8 |
| Poświata | ok. 1,4 | do 1,4 |
| Chmury i ich cienie | po ok. 0,5–0,6 | do 1,1 |
| Mgła przy ziemi, smugi, płatki | nie ma | do 1,0 |
| Reszta: góry, farmer, wygładzanie, obraz końcowy | brak osobnej liczby | do 2,1 |
| **Razem** | **11,5–12,8** | **do 14,0** |

- Największe ryzyko to **szeroka trawa w dużych plamach pikseli** i **przezroczyste warstwy mgły**. Trawa zostaje nieprzezroczysta i bez cienia.
- Oszczędności po kolei: mniej krzewów, krótsze cienie, mniej warstw mgły, bliższe znikanie drzew. Dopiero na końcu 75% rozdzielczości.
- Drzewa znikają dziś na 120 m, a rekwizyty na 130–140 m [K]. Mgła musi je wcześniej zakryć, inaczej będą wyskakiwać.
- Pomiar: `tests/_farm_bench.tscn -- only=meadow` ma tylko trzy dzienne kadry [K]. Potrzebne są też noc, gaj z bliska i grupa stworzeń. Dodam je we własnej scenie albo we wspólnym `_look_bench`.

## 7. Czego potrzebuję od innych

### Od agenta farmy (wspólne modele i generatory)

Stan na 2026-12-27: plan farmy (punkt 10) przyjął te prośby. Kolory zależne od krainy i nowe skały, koral, grzyb oraz spirala są gotowe w `scripts/fx/land_flora.gd`, stare kształty zostają bez zmian. **Do uzgodnienia zostało:** kto robi trzy drzewa łąki (farma zapisała je jako dodatkowe zadanie po swojej akceptacji) i wydzielenie trawy z `FarmLook`, żeby łąka jej nie kopiowała.

| Rzecz | Łąka przejmuje | Łąka ma własne | O co proszę |
|---|---|---|---|
| Drzewa (`AlienTree`) | nowe, grubsze kształty i ruch | wybór gatunków, kolory | **kolory zależne od krainy**. Dziś materiał jest jeden na gatunek dla całej gry, a kolor kory i lampionów siedzi w siatce [K] |
| Skały i grzyby (`RockGen`, `MushroomGen`) | kształty | jedna paleta zamiast pięciu losowych | paleta jako parametr sceny; dziś kolory są w siatce [K] |
| Trawa (`Bioluminescence`) | nowe źdźbło, wiatr, odginanie, ślady | kolory, gęstość, jasne polany | kolory jako ustawienia sceny; dziś są wpisane w shader [K]. Możliwość wyłączenia plam mchu |
| `TerrainRing` | bez zmian | wymiary (ustawienia sceny, punkt 11) | nic |
| `TreeScatter`, `PropScatter` | bez zmian | liczby, wagi, wielkość gajów | zachować strefy `keep_clear` i omijanie znaczników |
| `ground.gdshader` | wspólne plamy farby | osobny materiał `ground_meadow.tres` | wspólny shader nie może zmienić łąki, zanim przyjdzie jej kolej |
| `MountainRange`, `MountainGen` | kształty | przypięty łuk (gotowa metadana `kind` [K]), kolory | paleta zależna od krainy; góry mają też inne wyprawy |

Własne łąki: nora, Mgliste źródło, pięć stworzeń, zwinięty pęd zamiast paproci, ustawienia sceny.

### Od agenta wspólnego wyglądu (zgłasza Zarządca Poziomami)

1. Zestaw `LandLook` dla łąki z wybraną paletą. Włączony na stałe dopiero po kroku 14.
2. Tarcza na tyle nisko, żeby o zmierzchu stała w prześwicie łuku na zachodzie.
3. Mgła od–do, która kończy się przed 120 m dla drzew, ale zostawia łuk i góry jako blade sylwetki (stoją ok. 390–480 m od środka, a mgłę liczą same [K]).
4. Noc jako ciemna wersja koloru krainy: widać farmera, Thornbacka i ziemię bez latarki.
5. ~~Przebudzenie i kolory burzy.~~ Odpada, usunięte z gry 2026-12-27.
6. Mgła poziomu II w kolorze krainy; dziś jest szaroniebieska [K].
7. Miękkie światło i prześwit także dla roślin z generatora, których `Stylize` nie obejmuje.
8. Chmury w kolorach łąki; ich cienie zostają.

### Do ustalenia przez Zarządcę

- ~~Lądowisko, latarnia i słup światła.~~ Rozstrzygnięte: `LandingPad` zrobiło bagno.
- **Znajdźki** są wspólne dla gry. Propozycja: każdy maluje te, które leżą tylko u niego.
- **Farmer** jest osobnym zadaniem według wspólnego planu.
- **`combat_lab`** używa `ground_meadow.tres` [K], więc arena zmieni kolor razem z łąką.
- **Kolejność w `ToDo.md`** (farma, las, góry, łąka) jest inna niż w moim zadaniu (bagno, farma, łąka, las, góry). Trzymam się zadania.

## 8. Ryzyka

| Ryzyko | Co robię |
|---|---|
| Łąka znów wygląda jak farma, bo ma te same generatory | inny zestaw gatunków, brak mięty, zrzut farmy i łąki obok siebie w krokach 4–6 |
| Znajdźki giną w wyższej i szerszej trawie | jasne polany wokół miejsc na znajdźki, krok 11 |
| Thornback ginie pod światło | jasna krawędź, kolce w chłodnym kolorze (bursztynowe zginęłyby na miodzie), próba w walce |
| Paleta łąki przecieka na farmę przez wspólne materiały | przywracanie przy wyjściu, test ze wspólnego planu |
| Mniej rzeczy daje pustkę („za mało rzeczy do zobaczenia” z playtestu) | mniejsza mapa, osiem nazwanych miejsc z wielkimi ozdobami, liczba znajdziek bez zmian |
| Na mniejszej mapie jest za dużo łupu na minutę (te same 60 znajdziek na 44% powierzchni) | plecak i tak mieści 10 rzeczy bez ulepszeń; ocenić w grze, w razie czego zmienić jedną stałą `PICKUP_COUNT` |
| Nowe siatki wydłużają pierwsze uruchomienie | mniej gatunków, pomiar wczytywania w kroku 13 |

## 9. Sprzątanie po akceptacji

Według zasad ze `Styl_graficzny.md`. Lista wstępna, do ponownego sprawdzenia przed usunięciem:

- **Łąka:** `den_painted.glb` z teksturami, `pollenbug.glb`, stare materiały i stare zrzuty łąki. `den.glb` nie ma już żadnych odwołań w skryptach i scenach [K].
- **Zostają do przejścia lasu:** `thornback.glb`, `muncher.glb`, `lumimoth.glb`.
- **Zgłaszam agentowi farmy:** `tree_pine_painted.glb`, `tree_lantern_painted.glb` i `mountain.glb`. Używa ich już tylko `tests/tree_lab.gd` [K].
- **Gatunki usunięte z łąki** znikają z kodu tylko wtedy, gdy farma też z nich zrezygnuje.

Pliki spoza gita tylko za zgodą autora. Na koniec testy i lista dla autora.

## 10. Pytania do autora

1. ~~Która paleta?~~ **Rozstrzygnięte 2026-12-22: miodowa B2.**
2. ~~Kamienny łuk na zachodzie?~~ **Tak** (2026-12-22).
3. ~~Bez palm, choinek i wachlarzy?~~ **Tak** (2026-12-22).
4. ~~Nowe stworzenia?~~ **Tak** (2026-12-22), najpierw Thornback i Muncher. Każde dostaje osobny szkic. Muncher (Śpioch) zaakceptowany 2026-12-23; kiedyś dostanie więcej szczegółów. Thornback pominięty (2026-12-23), prawdopodobnie wypadnie z gry.
   - Do decyzji autora, jeśli wypadnie (pytanie C niżej): co zagraża graczowi na łące (to jedyny stwór, który tu goni farmera; Drifter tylko parzy z bliska), skąd brać kolce do Pistol Mk2, co z norą i z Rot Thornbackiem w lesie.
5. ~~Dotychczasowe nazwy?~~ **Tak** (2026-12-22).
6. ~~Noc?~~ **Tak, trzeci szkic** (2026-12-22), z poprawkami z punktu 4. Czwarty szkic idzie najpierw do krytyka, potem do autora.

**Rozstrzygnięte 2026-12-27** (decyzje autora przekazał Zarządca Poziomami):

- **Mapa** 380 × 380 m z ośmioma miejscami jak na rzucie: tak. Zamiast „Olbrzymich głazów” (nr 6) krater po meteorycie ze świecącą trawą i pierwszym kawałkiem robota (Gwiezdne Pogorzelisko).
- **Stworzenia:** ok. 46 zamiast 95, 5 większych Drifterów.
- **Drapieżnik:** jedno nowe, wielkie stworzenie w miejscu nory, najpierw szkic. Do tego czasu zostaje stary Thornback.

**Rozstrzygnięte 2026-12-28** (przekazał Zarządca Poziomami): autor przyjął krater z ręką robota i Weepstalkera, który zastąpi Thornbacka. Thornback znika dopiero, gdy Weepstalker działa w grze i testy przechodzą. Nowych szkiców nie zaczynać, dopóki Zarządca nie napisze: drzewa i sześć miejsc czekają.

**Wcześniejsze szkice:** krater `meadow_crater_1_day.jpg`, `_night`, `_close`; trzy propozycje drapieżnika `meadow_big_1_day.jpg`, `_night`, `_asleep` (Curlmaw, Weepstalker, Hillback).

**Po jednej rundzie krytyka (2026-12-28), czekają na autora:** krater `meadow_crater_2_day.jpg`, `_night`, `_close`; Weepstalker, polecany przez krytyka, `meadow_big_2_weepstalker_day.jpg` i `_night`. Teren gry jest w tym miejscu płaski, więc krater to wał z wejściem, a dno zostaje na poziomie łąki.

## 11. Mniejsza mapa

Rzut: `art/source/sketches/meadow_map_1.jpg`. Współrzędne: `art/source/sketches/meadow_map_1.json`. **W kodzie gry od 2026-12-27**, jeszcze w starym wyglądzie. Zrzuty z góry z gry: `meadow_map_2_before.jpg` i `meadow_map_3_small.jpg` (robi je `tests/_meadow_map.tscn`, powtarzać po każdej większej zmianie układu). Wszystkie drogi i czasy to linia prosta; prawdziwe będą trochę dłuższe.

### Stan po wdrożeniu (2026-12-27)

- Osiem miejsc to na razie puste znaczniki (`Level/Places`), rozsiew zostawia im wolny środek. Ozdoby dojdą po szkicach.
- Stworzeń jest 45: Pollenbug 15, Muncher 12, Lumimoth 13, Drifter 5. Ich liczby są w `CRITTERS` i `WILD_HERDS`.
- Drifter ma ok. 3,5 m, wisi wyżej, a kolizja obejmuje dzwon i macki. Parzy z 1,9 m zamiast 1,4. Zdrowie i obrażenia bez zmian. Ma czuły punkt, który da się trafić (test).
- Rozsiew ma tę samą gęstość co dawniej: 600 drzew, 180 gajów, 138 skał i 1030 krzewów. Liczby z tabeli niżej wejdą z nowymi kształtami.
- Góry stoją jeszcze tam, gdzie stały (390 i 480 m).

| Karta, stary wygląd, dzień / noc [Z] | Mapa 570 m | Mapa 380 m |
|---|---|---|
| lądowisko | 11,9 / 12,0 ms | 11,7 / 11,7 ms |
| nora | 11,9 / 12,3 | **14,3 / 14,8** |
| widok na zachód | 12,1 / 12,7 | 12,7 / 13,0 |
| przy brzegu | 16,0 / 16,6 | 11,9 / 12,4 |
| źródło (poziom II) | 12,0 / 12,2 | 11,8 / 12,1 |

Drzewa rozstawiły się inaczej, więc pojedyncze kadry nie są w pełni porównywalne. Nora jest droższa; sprawdzić po wymianie drzew.

### Dlaczego 380 m

- Wszystkie nazwane miejsca leżą już dziś w kwadracie 220 × 220 m na środku. Dalej jest tylko losowy rozsiew [K]. **Mapę da się więc zmniejszyć bez ruszania lądowiska, nory i źródła.**
- Zostaje 44% powierzchni. Na brzegu powstaje osiem miejsc co ok. 100–125 m, każde z jedną wielką ozdobą: filary, koral, kryształy, zwinięte pędy, parasole, krater, polana z widokiem na łuk i gaj wstęg.
- Żadna ścieżka ani znak nie prowadzi do nory.
- 380 m to środek zakresu 350–400 m. Farma ma 420 m między ścianami [K].

| Droga | Dziś | Propozycja |
|---|---|---|
| Lądowisko → nora | 130 m, bieg 0:15 | bez zmian |
| Lądowisko → źródło (poziom II) | 87 m, 0:10 | bez zmian |
| Od ściany do ściany | 570 m, 1:07 | 380 m, 0:45 |
| Lądowisko → najdalszy róg | 454 m, 0:53 | 320 m, 0:38 |
| Lądowisko → osiem miejsc | nie ma ich | 82–221 m, 0:10–0:26 |
| Pętla przez osiem miejsc | ok. 1810 m, 3:33 (ta sama pętla rozciągnięta) | 1161 m, 2:17 |

Pierwszy poziom Danger przychodzi po 5 minutach, więc całą pętlę da się obiec wcześniej i zostaje czas na zbieranie.

### Co się zmienia w liczbach

| Rzecz | Dziś [K] | Propozycja [P] |
|---|---|---|
| Ściany | ±285 m | ±190 m |
| Płaski środek, grzbiet wzgórz | 272, 340 | 180, 246 |
| Kolizja zboczy, zasięg terenu | 305, 780 | 210, ok. 600 |
| Podłoga `Shape_ground` | 640 m | 420 m |
| Góry: bliższe, dalsze | 390, 480 | ok. 300, 400, jak na farmie |
| Miejsca na znajdźki / krzewy / artefakt | 120 / 26 / 16 | tyle samo |
| Znajdźki na wyprawę, dzień i noc | 60 i 28 | tyle samo |
| Drzewa z rozsiewu na płaskim (`TreeScatter` + `GroveScatter`) | 1820 | ok. 500 |
| Drzewa na wzgórzach | 380 | ok. 200 |
| Skały i kryształy | 320 | ok. 80 oraz ozdoby w ośmiu miejscach |
| Krzewy i drobna flora | 2400 | ok. 200, większe |
| Stworzenia (bez drapieżnika) | 95: Pollenbug 31, Muncher 24, Lumimoth 29, Drifter 11 | ok. 46: 15, 12, 14, 5 (pytanie B) |

Mniejsza mapa skróci wczytywanie, ale klatki prawie nie przyspieszy, bo daleka trawa i drzewa i tak znikają [K]. Zysk na karcie dadzą nowe kształty i mniejsza liczba sztuk.

### Kod zależny od rozmiaru

| Miejsce | Co zmienić |
|---|---|
| `expedition_meadow.tscn` | podłoga, cztery ściany, `Hills`, miejsca znajdziek, krzewów i artefaktów, wszystkie rozsiewy, `Mountains` |
| `expedition.gd`, `HERD_HALF := 250` | 150; przy 165 stadko w rogu trafiłoby już na zbocze |
| `expedition.gd`, `WILD_HERDS`, `CRITTERS` | liczby po odpowiedzi na pytanie B |
| `expedition.gd`: źródło, Mistbloom, Spore Pod, podpowiedź „Misty Spring: west” | bez zmian |
| Las, bagno i Szczyty | mają własny świat i własne `_spawn_world` [K], więc mniejsza łąka ich nie dotyka |

**Znaleziony błąd [K, z obliczeń]:** cztery dzisiejsze miejsca na znajdźki i jeden krzew w rogach mapy wypadają poza płaskim środkiem, a stoją na jego wysokości. Co najmniej trzy z tych znajdziek i krzew są pod ziemią. W nowym układzie wszystkie leżą na płaskim, więc poprawka przyjdzie z krokiem 2.

### Testy

| Test | Co się stanie |
|---|---|
| `test_expedition` | **jeden pewny błąd:** wymaga `flat_half > 250`. Zmienić na nowy rozmiar i dodać sprawdzenie, że każde miejsce leży na płaskim i między ścianami |
| `test_progress`, `test_controls`, `test_danger`, `test_smoke` | wczytują łąkę, ale liczą rzeczy ze stałych albo ustawiają je względem gracza; powinny przejść bez zmian |
| `test_look` | sprawdza światło sceny bez budowania mapy; rozmiar go nie dotyczy |
| `_farm_bench`, `_look_bench`, `_tree_shots`, `_cloud_shots`, `_trail_shots`, `_load_profile` | działają, ale wyników nie wolno porównywać ze starą mapą. Dlatego krok 0 jest przed krokiem 2 |

### Stare zapisy gry

**Nic nie ginie i nie trzeba nic przerabiać.** Zapis nie trzyma żadnego miejsca z łąki, tylko ziarno świata i numer wyprawy [K]. Każda wyprawa i tak losuje układ od nowa, a wyprawy w toku gra nie zapisuje. Odblokowany poziom II, odkrycia i magazyn zostają.

## 12. Nowy wygląd: co jest w grze, a co w próbie (2026-12-30)

**2026-12-30: autor obejrzał zrzuty z gry (`art/source/sketches/meadow_ground_3.jpg`) i przyjął ziemię, trawę i noc łąki w tej wersji.** **2026-12-31: przyjął trzy drzewa** („Tak, wprowadzamy”, przekazał Zarządca); z nimi weszły nowe skały, koral, pędy i kryształy, które obejrzy na zrzutach z gry. Łuk i pozostałe miejsca czekają na jego znak.

- **W grze, tylko z nowym wyglądem łąki (F5 albo `look=new`):** ziemia i trawa, trzy drzewa ze skałami i florą, krater i Weepstalker zamiast Thornbacka. Bez tego gra pokazuje starą łąkę z Thornbackiem.
- **Próba:** pozostałe części. Włączają je `tests/_meadow_shots.tscn` i `_meadow_map.tscn` z `look=new meadow=new`.
- Po zgodzie autora na daną część dopisać ją do `ACCEPTED` w `meadow_look.gd`.

| Część | Pliki | Stan |
|---|---|---|
| Ziemia i trawa | `scripts/fx/meadow_look.gd`, `scripts/fx/land_grass.gd`, `art/materials/meadow_ground.gdshader` | **w grze pod nowym wyglądem** od 2026-12-30, przyjęte przez autora z dwiema poprawkami: gęstsza trawa (mniej gołej ziemi, polany zostają) i jaśniejsza noc, jak na farmie; zrzuty `meadow_ground_3.jpg` |
| Trzy drzewa, skały, koral, pędy, kryształy | `scripts/fx/meadow_look.gd` (część `plants`), `tools/meadow_models/trees.gd`, `art/materials/land_ribbon.gdshader` | **w grze pod nowym wyglądem** od 2026-12-31; szkic `meadow_trees_1_day/_night.jpg`, zrzuty z gry `meadow_trees_2_ingame_day/_night.jpg` |
| Łuk | `tools/meadow_models/trees.gd` | gotowy w próbie, szkic wstrzymany przez Zarządcę |
| Sześć miejsc i gaj wstęg | lista `DECOR` w `meadow_look.gd` | gotowe w próbie, szkic wstrzymany przez Zarządcę |
| Krater z ręką robota | `scripts/fx/meadow_crater.gd`, `tools/meadow_models/crater.gd` | **w grze pod nowym wyglądem** od 2026-12-30 |
| Weepstalker | `scripts/expedition/weepstalker.gd`, `tools/meadow_models/weepstalker.gd` | **w grze pod nowym wyglądem** od 2026-12-30, zamiast Thornbacka |

- `LandGrass` to trawa farmy wydzielona dla wszystkich krain. Farma przejdzie na nią przy swoim sprzątaniu.
- Po zmianie kształtów uruchomić `tools/meadow_models/build.gd`.
- Cztery znaczniki na znajdźki (S63, S64, B19, A11) przesunięte w scenie, bo wypadały w wale krateru.

| Karta, dzień / noc [Z] | Stary wygląd | Próba |
|---|---|---|
| lądowisko | 11,8 / 11,8 ms | 8,2 / 8,0 ms |
| **nora** | **14,4 / 14,9** | **8,5 / 8,3** |
| widok na zachód | 12,8 / 13,1 | 8,2 / 8,0 |
| przy brzegu | 12,1 / 12,5 | 8,2 / 8,0 |
| źródło (poziom II) | 11,9 / 12,2 | 8,8 / 8,4 |
| krater | nie ma go | 8,8 / 8,8 |

Z samym kraterem i Weepstalkerem, bez nowej ziemi i drzew (2026-12-30), nora ma 14,6 / 14,5 ms, a stara łąka w tym samym przebiegu 14,8 / 15,5. Czas odda dopiero wymiana drzew. Z gęstszą trawą i starymi drzewami nora ma 15,2 / 15,3 ms (stara łąka w tym samym przebiegu 14,7 / 15,3), a inne kadry 10,7–13,9 ms. Pomiar bez walki; nowych modeli Śpiocha, Pollenbuga, Lumimotha i Driftera jeszcze nie ma.

**Weepstalker, liczby wyjściowe [P], do oceny w grze:**

| | Thornback | Weepstalker |
|---|---|---|
| Zdrowie | 80 | 160 |
| Obrażenia | 15 | 20 |
| Zasięg ciosu | 1,8 m | 4,4 m |
| Zapowiedź ciosu | 0,35 s | 0,8 s |
| Budzi go podejście na | 3,5 m | 5 m |
| Bieg | 5,4 m/s | 5,4 m/s, ale rusza dopiero ok. 1,3 s po przebudzeniu |

Reakcja na Danger, ogłuszenie, pułapki, ucieczka i kolce są jak u Thornbacka.

**Baza danych:** Weepstalker ma własny wpis. Pojawia się dopiero po odkryciu, więc w starym wyglądzie nie psuje licznika procentów.

**Do zrobienia, gdy nowy wygląd łąki zostanie włączony na stałe:** usunięcie Thornbacka z łąki, przeniesienie starego odkrycia „Thornback” na nowy wpis, zdjęcie znacznika `new_look` w `Codex`, nazwa kolca („Thornback Spike”), nora, testy `controls`, `expedition`, `progress`, `data`. `thornback.glb` zostaje, bo używa go Rot Thornback.

**Znane problemy:**

- W starym rozsiewie drzew Weepstalker się blokował. Od 2026-12-30 obchodzi przeszkody (test `meadow_look`), ale korona nadal przechodzi przez gałęzie.

### Trzy drzewa w grze (2026-12-31)

- **Rozsiew:** wszystkie stare drzewa i skały łąki, także na wzgórzach, znikają z nowym wyglądem. Dla jednego ziarna stoi ok. 115 drzew ze wstęgami, 50 parasoli, 26 świeczników i 150 drzew na wzgórzach.
- **Kurtyna:** wstęgi bliżej niż ok. 1,5–2,9 m od linii kamera–farmer unoszą się o 72% zwisu. Bez przezroczystości i bez mierzalnego kosztu. Porównanie: `meadow_trees_1_curtain.jpg`. Przejście pod drzewem: `tests/_meadow_shots.tscn` z `look=new only=wstegi walk=1`.
- **Noc:** nieświecąca część wstęg wpada w fiolet (`NIGHT_RIBBON`), więc złote nie robią się oliwkowe.
- **Shader:** kurtyna i nocny kolor są tylko w `land_ribbon.gdshader`. Treść wspólna z `land_flora.gdshader` leży w `land_flora.gdshaderinc`, a farma dostaje ten sam kod co dawniej: kadr `ref` w dzień i w nocy identyczny co do piksela, czas karty bez zmian.
- **Kolizja pnia** bierze środek i grubość z siatki na wysokości farmera, bo pnie są krzywe.
- **Wejścia:** test `meadow_look` sprawdza sześć ziaren: lądowisko, norę, przejście do krateru i znajdźki. Na dwóch z nich Weepstalker dochodzi do farmera między drzewami.

| Karta, dzień / noc [Z] | Stare drzewa | Nowe w grze |
|---|---|---|
| nora | 15,2 / 15,4 ms | **9,4 / 9,5** |
| tuż pod największym drzewem | nie ma go | 10,5 / 10,2 |
| walka z Weepstalkerem wśród drzew | nie mierzono | 9,3 / 9,2 (95% klatek do 9,5) |
| lądowisko, krater, widok na zachód, koral | 10,7–13,9 | 9,2–10,2 |

Część zysku daje rzadszy rozsiew: w kadrze nory stoi mniej drzew niż dawniej. Nowych modeli Śpiocha, Pollenbuga, Lumimotha i Driftera jeszcze nie ma.

### Noc: ciemniejsza i mocniejsze kolory (2026-12-31)

Autor przyjął skały i koral. Poprosił (przekazał Zarządca) o ciemniejszą noc łąki i trochę bardziej nasycone kolory tego, co świeci. Pierwszej próby (`art/source/sketches/meadow_night_2_compare.jpg`) **nie przyjął: chce jeszcze ciemniej i bardziej nasycone kolory**. Jej liczby są w grze do czasu wyboru.

- **Jasność** leży między pierwszą nocą a tą z 2026-12-30: średnia jasność obrazu przy norze 23 (pierwsza), 38 (z 30 grudnia), **29,5 (teraz)**.
- **Nasycenie obrazu nocą** 1,15 → 1,45 (`saturation_night` w `LandLook`, ma je tylko łąka). Obejmuje cały nocny obraz, nie tylko rzeczy świecące.
- Dzień i pozostałe krainy bez zmian. Liczby są w `Wspolny_wyglad_plan.md`.

**Pięć szkiców:** `art/source/sketches/meadow_night_3_steps.jpg`. **Autor wybrał wersję 5** (2026-12-31, przekazał Zarządca). Jest w grze pod nowym wyglądem łąki: `meadow_night_4_ingame.jpg`, walka `meadow_night_4_fight.jpg`.

- **Świat** ma nocą 17,8% jasności z poprzedniej próby, świecące rzeczy zachowują swoją. Nasycenie obrazu 1,95, siła świecenia 0,75. Liczby w `Wspolny_wyglad_plan.md`.
- **Drzewa, skały i koral** mają nocą barwy o 40% bliżej pełnego nasycenia (`NIGHT_COLOR` w `meadow_look.gd`), w dzień dokładnie te z palety.
- **Farmer:** słabe, chłodne światło, które pada tylko na niego (`fill` 0,35). Ziemi i roślin nie oświetla.
- **Czytelność:** poświata na krawędziach roślin, wału krateru i Weepstalkera (`edge_night` w `land_ribbon.gdshader`). Śpiący Weepstalker ma taką samą jak drzewa, a po przebudzeniu mocniejszą. Pod każdą znajdźką i krzewem leży miękka plama światła (`night_halo.gdshader`), tylko nocą.
- **Karta nocą:** 9,4–9,9 ms, walka przy wstęgach 9,7 ms.
- **Zapowiedź ciosu: limonkowa** (autor: „tak”, a po obejrzeniu w grze „Tak, przyjmuję”, 2026-12-31, przekazał Zarządca). Przez cały zamach (0,8 s) dwie bijące wstęgi świecą na całej długości kolorem oczu, a po ciosie gasną w 0,15 s. Działa nocą i słabiej w dzień (`TELL_NIGHT`, `TELL_DAY` w `weepstalker.gd`); śpiący nie świeci. Wstęgi w zamachu rozchylają się szeroko na boki, a nie w górę, bo tam kamera gracza ich nie widziała. Siła, tempo i zasięg ciosu bez zmian. Kadry: `meadow_night_5_tell.jpg`.
- **Świetliki i zarodniki** są w nowym wyglądzie okrągłe i znikają tuż przed kamerą (od 5 m, zupełnie od 2,5 m). Wcześniej były to kwadraty bez tekstury w chmurze wokół kamery, więc bliskie wyglądały jak płaskie płytki. Kolor i jasność bez zmian (`set_air_round` w `bioluminescence.gd`). Stary wygląd łąki i farmy nadal ma kwadraty.
