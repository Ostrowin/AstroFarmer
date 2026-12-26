# Łąka: plan przejścia na nowy styl

Stan na 2026-12-22. **Autor wybrał paletę miodową B2 i zaakceptował kształty oraz stworzenia z kadrów. Noc ma być ciemniejsza, z mocną bioluminescencją (punkt 4). W grze nic nie zmieniono; start na sygnał Zarządcy, po farmie.** Styl opisuje [Styl_graficzny.md](Styl_graficzny.md), a wspólne światło, niebo i mgłę [Wspolny_wyglad_plan.md](Wspolny_wyglad_plan.md). Ten plik mówi tylko o łące (`scenes/levels/expedition_meadow.tscn`).

Oznaczenia: **[Z]** zmierzone wcześniej, **[K]** sprawdzone w kodzie, **[P]** szacunek lub propozycja. Na potrzeby planu nic nie uruchamiano. Wygląd oceniałem ze starszych zrzutów (`trees_ingame_5`, `7` i `21`, `chars_0_lineup_meadow.png`), zrobionych przed chmurami i `ColorGrade`. Modele bez zrzutu, czyli nora, źródło i znajdźki, oceniłem tylko z opisu i nazw materiałów. Potwierdzi je krok 0.

## 1. W skrócie

- Łąka ma dziś prawie ten sam kolor ziemi co farma, te same drzewa i te same skały. Główne zadanie to **zrobić z niej dzikie miejsce, którego nie da się pomylić z farmą**.
- Paleta: **miodowa B2**, wybrana przez autora 2026-12-22 (punkt 3). Kadr wzorcowy: `art/source/look_frames/img/ME_M.jpg`.
- Olbrzym łąki: **kamienny łuk na horyzoncie**, przez który o zmierzchu świeci tarcza słońca.
- Układ poziomu, zasady, walka i liczba znajdziek zostają bez zmian.
- Najwięcej pracy to stworzenia: wszystkie pięć przypomina ziemskie zwierzęta.
- Do gry nic nie wchodzi, dopóki autor nie zaakceptuje planu, a farma nie jest skończona.

## 2. Spis: co widać na łące

Oceny: **zostaje**, **przemalować** (kształt dobry, zmienia się kolor i materiał), **od nowa**, **usunąć**.

### Ziemia i rośliny

| Rzecz | Dziś | Ocena | Powód |
|---|---|---|---|
| Kształt terenu (`TerrainRing`) | płaski środek, wzgórza dookoła | **zostaje** | to układ poziomu, stoi na nim cała gra |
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
| Lądowisko i latarnia (`evac_beacon_painted.glb`) | szary metal, tekstury PBR | **przemalować**, wspólne | używają go cztery wyprawy, więc nie zmieniam go sam |
| Słup światła (`EvacBeam`) | turkusowy, w dzień wielki i blady | **zostaje**, węższy i miękki | droga powrotna musi być widoczna; dziś zasłania pół nieba. Wspólny dla wypraw |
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
| Przebudzenie 50 / 75 / 100 i burza | **przemalować** | kolory są czerwonawe i zlałyby się z malinowymi drzewami (punkt 7) |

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
- To wartości ze sceny próbnej. W grze dostroi je krok 2.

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

| # | Krok | Co zobaczy autor | Kto |
|---|---|---|---|
| 0 | Zrzuty i pomiar stanu obecnego: start, gaj, nora, źródło, noc, burza | arkusz „jak jest” | łąka |
| 1 | Kadr wzorcowy i paleta | dzień **gotowy, B2 wybrana**; noc zaakceptowana, ostatnie poprawki w czwartym szkicu; zostaje szary | łąka |
| 2 | Włączenie nowego wyglądu: niebo, tarcza, światło, mgła | przed i po | wspólny wygląd |
| 3 | Ziemia: wielkie plamy, jasne polany | przed i po | łąka |
| 4 | Trawa i niskie rośliny | szkic kępy, potem przed i po | farma (kształt), łąka (kolor, gęstość) |
| 5 | Drzewa: trzy główne gatunki i dwa rzadkie zamiast ośmiu (główne: `ribbon_weeper`, `anemone`, `lantern_parasol`; rzadkie: `lanternwood`, `cap_tree`) | szkic sylwetek, potem przed i po | farma (kształt), łąka (wybór, kolor) |
| 6 | Głazy, iglice, kryształy | przed i po | farma, łąka |
| 7 | Łuk i góry w tle | przed i po ze startu i o zmierzchu | łąka |
| 8 | Nora, potem lądowisko i źródło | szkic nory, potem przed i po | łąka; lądowisko do ustalenia |
| 9 | ~~Thornback~~ wstrzymany (2026-12-23), prawdopodobnie wypadnie z gry | nic | łąka |
| 10 | Muncher, Drifter, Pollenbug, Lumimoth, każde osobno | jak wyżej | łąka |
| 11 | Znajdźki: czy widać je w nowej trawie | arkusz z 5, 15 i 30 m, dzień i noc | łąka |
| 12 | Noc, Przebudzenie 50 / 75 / 100, mgła poziomu II | arkusz stanów | wspólny wygląd, łąka |
| 13 | Pomiar, oszczędności, całe `tests/run_tests.ps1` | tabela czasów i krótki film | łąka |
| 14 | Akceptacja całości, potem sprzątanie (punkt 9) | lista usuniętych rzeczy | łąka |

Krok 1 nie dotyka gry, więc można go zrobić wcześniej, jeśli koordynator się zgodzi. Kroki 0 i 13 wymagają wolnej karty i jedynego okna gry.

### Co może zmienić bagno

| Ustali bagno | Co wtedy zmieniam na łące |
|---|---|
| Ruch (wiatr, chód stworów) | kroki 4, 5 i 9 biorą te same tempo i siłę |
| Noc | krok 12 i nocny szkic. Kadr dzienny zostaje |
| Wygląd wrogów: krawędź, oczy, detal | kroki 9 i 10. Dlatego stworzenia są późno |
| Które modele zostają | oceny „przemalować” w punkcie 2 |
| Trawa i ziemia na `look.gdshaderinc` | kroki 3 i 4 korzystają z gotowego kodu |

## 6. Budżet klatki

Limit 16,7 ms na GTX 1050 w 1920 × 1080. Stara łąka i farma: 11,5–12,8 ms [Z]. Wspólny plan dopuszcza 15 ms bez walki. **Mój cel: 14 ms bez walki** [P], bo łąka ma największą mapę i najwięcej stworzeń.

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
- Pomiar: `tests/_farm_bench.tscn -- only=meadow` ma tylko trzy dzienne kadry [K]. Potrzebne są też noc, gaj z bliska i Thornback z Muncherami. Dodam je we własnej scenie albo we wspólnym `_look_bench`.

## 7. Czego potrzebuję od innych

### Od agenta farmy (wspólne modele i generatory)

Planu farmy jeszcze nie ma. Po jego powstaniu trzeba sprawdzić tę listę.

| Rzecz | Łąka przejmuje | Łąka ma własne | O co proszę |
|---|---|---|---|
| Drzewa (`AlienTree`) | nowe, grubsze kształty i ruch | wybór gatunków, kolory | **kolory zależne od krainy**. Dziś materiał jest jeden na gatunek dla całej gry, a kolor kory i lampionów siedzi w siatce [K] |
| Skały i grzyby (`RockGen`, `MushroomGen`) | kształty | jedna paleta zamiast pięciu losowych | paleta jako parametr sceny; dziś kolory są w siatce [K] |
| Trawa (`Bioluminescence`) | nowe źdźbło, wiatr, odginanie, ślady | kolory, gęstość, jasne polany | kolory jako ustawienia sceny; dziś są wpisane w shader [K]. Możliwość wyłączenia plam mchu |
| `TerrainRing` | bez zmian | wymiary (już są w scenie) | nic; wysokości nie mogą się zmienić |
| `TreeScatter`, `PropScatter` | bez zmian | liczby, wagi, wielkość gajów | zachować strefy `keep_clear` i omijanie znaczników |
| `ground.gdshader` | wspólne plamy farby | osobny materiał `ground_meadow.tres` | wspólny shader nie może zmienić łąki, zanim przyjdzie jej kolej |
| `MountainRange`, `MountainGen` | kształty | przypięty łuk (gotowa metadana `kind` [K]), kolory | paleta zależna od krainy; góry mają też inne wyprawy |

Własne łąki: nora, Mgliste źródło, pięć stworzeń, zwinięty pęd zamiast paproci, ustawienia sceny.

### Od agenta wspólnego wyglądu (zgłasza Zarządca Poziomami)

1. Zestaw `LandLook` dla łąki z wybraną paletą. Włączony na stałe dopiero po kroku 14.
2. Tarcza na tyle nisko, żeby o zmierzchu stała w prześwicie łuku na zachodzie.
3. Mgła od–do, która kończy się przed 120 m dla drzew, ale zostawia łuk i góry jako blade sylwetki (stoją ok. 390–480 m od środka, a mgłę liczą same [K]).
4. Noc jako ciemna wersja koloru krainy: widać farmera, Thornbacka i ziemię bez latarki.
5. Przebudzenie: kolory progów są w `expedition.gd`, wspólnym dla wypraw, które po nim dziedziczą. Potrzebuję wartości z zestawu krainy. Dla palety B2 burza w ciemnym granacie i fiolecie zamiast czerwieni.
6. Mgła poziomu II w kolorze krainy; dziś jest szaroniebieska [K].
7. Miękkie światło i prześwit także dla roślin z generatora, których `Stylize` nie obejmuje.
8. Chmury w kolorach łąki; ich cienie zostają.

### Do ustalenia przez Zarządcę

- **Lądowisko, latarnia i słup światła** są we wszystkich czterech wyprawach. Kto je maluje? Propozycja: agent bagna, bo potrzebuje ich pierwszy.
- **Znajdźki** są wspólne dla gry. Propozycja: każdy maluje te, które leżą tylko u niego.
- **Farmer** jest osobnym zadaniem według wspólnego planu.
- **`combat_lab`** używa `ground_meadow.tres` [K], więc arena zmieni kolor razem z łąką.
- **Kolejność w `ToDo.md`** (farma, las, góry, łąka) jest inna niż w moim zadaniu (bagno, farma, łąka, las, góry). Trzymam się zadania.

## 8. Ryzyka

| Ryzyko | Co robię |
|---|---|
| Łąka znów wygląda jak farma, bo ma te same generatory | inny zestaw gatunków, brak mięty, zrzut farmy i łąki obok siebie w krokach 3–5 |
| Znajdźki giną w wyższej i szerszej trawie | jasne polany wokół miejsc na znajdźki, krok 11 |
| Thornback ginie pod światło | jasna krawędź, kolce w chłodnym kolorze (bursztynowe zginęłyby na miodzie), próba w walce |
| Paleta łąki przecieka na farmę przez wspólne materiały | przywracanie przy wyjściu, test ze wspólnego planu |
| Mniej rzeczy daje pustkę („za mało rzeczy do zobaczenia” z playtestu) | mniej sztuk, ale większych i w gajach; liczba stworzeń i znajdziek bez zmian |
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
   - Do decyzji autora, jeśli wypadnie: co zagraża graczowi na łące (to jedyny stwór, który tu goni farmera; Drifter tylko parzy z bliska), skąd brać kolce do Pistol Mk2, co z norą i z Rot Thornbackiem w lesie.
5. ~~Dotychczasowe nazwy?~~ **Tak** (2026-12-22).
6. ~~Noc?~~ **Tak, trzeci szkic** (2026-12-22), z poprawkami z punktu 4. Czwarty szkic idzie najpierw do krytyka, potem do autora.
