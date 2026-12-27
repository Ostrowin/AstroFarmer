# Bagna Mgieł: szkic poziomu (etap 1 „Kraina Pijawek”)

> **Wygląd od 2026-12-22:** obowiązuje [Styl_graficzny.md](Styl_graficzny.md). Kadr wzorcowy: `art/source/look_frames/img/MA_M.jpg`, kolory: jeden ton (zielony, niebieski albo czerwony z `MarshMood`) i mały akcent. Opisy wyglądu niżej dotyczą starego szkicu; układ mapy, obiekty i zasady gry są aktualne.

Notatka z 2026-11-21. **Szkic zaakceptowany wstępnie** (autor: „bardzo mi się podoba”, poprawka: większa mapa), jeszcze nic nie jest w grze. Opiera się na [Biomy_etapy.md](Biomy_etapy.md) (Bagna Mgieł, etap 1), [Biomy_brainstorm.md](Biomy_brainstorm.md) (Bagna, P1) i [Potwory_i_rosliny_brainstorm.md](Potwory_i_rosliny_brainstorm.md). Sposób pracy jak przy Grzybowym Lesie ([Grzybowy_Las_szkic.md](Grzybowy_Las_szkic.md)): najpierw szkic nastroju, potem bagno testowe w grze, potem plan rozgrywki etapu ze szkicami stworzeń i bossa.

> **Stan 2026-11-21: bagno testowe jest w grze** (ekran wyprawy → „Mist Marsh (test)”, tylko w buildzie debug): teren z wodą i strefami głębokości, brodzenie i spowolnienie, mgła-koc, modele otoczenia z ruchem, szkielet na kurhanie, arena; bez stworzeń i bossa. Zrzuty z gry: `art/source/sketches/marsh_ingame_1..7_*.png`, szczegóły w [ToDo.md](../ToDo.md) (M6).

Rendery: `art/source/sketches/marsh_*.png` + `marsh_8_mist_drift.gif`. Źródło (`mist_marsh.blend`) usunięte 2026-12-27 za zgodą autora, został skrypt `tools/blender/mist_marsh_sketch.py`. To szkic, nie gotowe modele do gry.

| Plik | Co pokazuje |
|---|---|
| `marsh_1_day.png` | dzień, widok zza pleców farmera na kępie: mgła leży kocem na wodzie, ponad nią czarne pnie i złote wierzby |
| `marsh_2_reading_water.png` | „czytanie bagna”: farmer w płyciźnie. Z przodu płycizna (brunatna, matowa, rzęsa, trzciny), po prawej głębia (czarne lustro bez roślin), w tle Kościany Kurhan |
| `marsh_3_overview.png` | z góry, technicznie (bez mgły): cała mapa 400 × 400 m, kępy, płycizny, sieć kanałów głębokiej wody ze stawami, kurhan (północny wschód), arena (zachód); od 2026-11-25 z pięcioma olbrzymami Mire Titan |
| `marsh_4_night.png` | widok z kadru 1 w nocy: świecące glony na kożuchu, miodowe krople wierzb, świecące brody mchu, ogniki |
| `marsh_5_bonebarrow_far.png` | Kościany Kurhan z bagna: suche wzgórze wystaje ponad mgłę, żebra olbrzyma, czaszka z kłami, sęp |
| `marsh_6_bonebarrow.png` | na kurhanie: tunel z żeber, wrzosy, sucha trawa, drobne kości |
| `marsh_7_toward_boss.png` | arena Bogmaw Elder: błotne jezioro, z błota patrzą świecące oczy, wokół kręgi, obgryzione pnie i ślady wleczenia na brzegu |
| `marsh_8_mist_drift.gif` | mgła dryfuje i „oddycha” nad wodą, płycizna się marszczy |
| `marsh_9_titan_roots.png` | **Mire Titan** (poprawka 2026-11-25): z płycizny między korzeniami, farmer pod łukiem korzenia, nad nim pień i korona |
| `marsh_10_titan_walk.png` | farmer idzie po wierzchu korzenia-mostu w stronę pnia; po pniu wiją się huby-schody |
| `marsh_11_titan_branch.png` | farmer na najniższym konarze, ok. 30 m nad wodą: konar jak droga, w dole korzenie i mgła |
| `marsh_12_titan_night.png` | olbrzym nocą: purpurowe, świecące blizny w korze, żarzące się huby-schody, miodowe krople na brodach mchu, świetliki |

## Nastrój

- **„Zgnilizna i miód”.** Woda i błoto oliwkowo-brunatne, mgła mlecznożółtawa, pnie czarne, a do tego ciepłe akcenty koloru miodu: złote wierzby, bursztynowe dzwonki, krople, ogniki. Kontrast z Grzybowym Lasem: tam zamknięty fioletowy półmrok pod kapeluszami, tu otwarte, mleczne niebo i mgła przy ziemi.
- **Mgła jak koc.** Gęsta do ok. 1 m nad wodą, a jej wierzch faluje między 1 a 2,5 m. Z wysokości kamery widać wierzch koca i pnie, które z niego wyrastają, a nogi farmera giną w mgle. Mgła ma rzadsze i gęstsze plamy i powoli dryfuje (GIF). Nocą jest gęstsza i chłodniejsza; w etapie 2 „Trująca Mgła” zacznie parzyć.
- **Noc nie jest czarna.** Glony na kożuchu świecą zielono-turkusowo (i przy okazji pokazują płycizny), krople wierzb i dzwonki świecą miodowo, brody mchu słabo turkusowo, a ogniki bursztynowo, ze światłem na mgle. Do tego świetliki.

## Czytanie bagna (główna zasada etapu 1)

Gracz ma umieć po samym wyglądzie powiedzieć, gdzie jest sucho, gdzie płytko, a gdzie głęboko.

| Co widać | Co to znaczy | W grze (propozycja) |
|---|---|---|
| kępa turzycy, mech, plamy czerwonego torfowca, bursztynowe dzwonki | sucho | pełna prędkość, bezpiecznie |
| brunatna, matowa tafla, rzęsa, trzciny i pałki pochylone na wietrze, widać dno | płycizna (po kostki, po kolana) | wolniej (ok. 70%), tu żyją pijawki |
| lilie wodne | granica: dno zaczyna uciekać | |
| gładka, czarna tafla z ostrymi odbiciami, bańki gazu, żadnych roślin | głębia | bardzo wolno albo pływanie (do decyzji), w etapie 2 stąd atakują Bogmawy |
| nocą świecące glony | tylko na płyciźnie i przy brzegach | nocą płycizny widać nawet lepiej niż w dzień |

## Rośliny i obiekty (nazwy w grze po angielsku)

| Nazwa | Wygląd | Rola w grze |
|---|---|---|
| **Blackroot** | czarny, martwy pień 6–24 m. Rozszerzona nasada z przyporami, wokół „kolana” wystające z wody, złamany wierzchołek, kilka krzywych konarów z brodami szarozielonego mchu (nocą lekko świecą), plamy porostów, turkusowe huby | punkty orientacyjne i „ściany” bagna; kolana to przeszkody i znak, że tu kiedyś było dno |
| **Weeping Mire** | obca wierzba 10–16 m: pochylony pień, kopuła korony, z której do wody zwisają złote pasma liści zakończone miodowymi kroplami | ciepły kolor w szarym bagnie. Krople mogą później być znajdźką albo jedzeniem |
| **kępy turzycy** | turzyca, mech, plamy czerwonego torfowca | suchy ląd i ścieżki przez płyciznę |
| **trzciny i pałki** | gęste kępy pochylone w jedną stronę (wiatr) | znak płycizny |
| **lilie wodne** | liście z wycięciem, część z kwiatem (nocą środek świeci miodowo) | granica płycizny i głębi |
| **Honeybell** | mały bursztynowy dzwonek na kępie, nocą świeci | „miód” bagna; ozdoba, później może składnik |
| **rzęsa i kożuch** | zielone plamy na płyciźnie, nocą świecące glony | czytanie bagna, też nocą |
| **pijawki** | 0,4–0,8 m, ciemne, w pierścienie, pomarańczowy pasek na grzbiecie (nocą się tli) | wróg etapu, w płyciźnie (w szkicu tylko wygląd) |
| **bańki gazu** | na głębi | znak głębi; gaz bagienny wróci w etapie 3 |

Plus kłody wpół zatopione, drobne turkusowe huby na pniach i kłodach. Wszystko, co tu jest, w grze ma się ruszać: trzciny i pasma wierzb kołyszą się na wietrze, brody mchu falują, krople pulsują światłem, lilie bujają się na wodzie, mgła dryfuje.

## Teren

- **Wymiary (poprawka autora, 2026-11-21): 400 × 400 m**, czyli 16 ha. Pierwsza wersja szkicu miała 200 × 200 m; dla porównania Grzybowy Las w grze ma pole gry 300 × 300 m. Od lądowiska do areny jest ok. 130 m, do kurhanu ok. 160 m, więc na drogę zostaje dużo bagna do przejścia i przeszukania.
- **Woda ma stały poziom**, a o tym, co gdzie jest, decyduje teren (mapa wysokości): kępy nad wodą, płycizny od -0,2 do -0,6 m, głębia od -2 do -3 m. Kręty kanał przechodzi przez całą mapę, rozgałęzia się w sześć odnóg, a te kończą się siedmioma głębokimi stawami.
- **Kościany Kurhan**: wydłużone, nierówne wzgórze, ok. 70 × 50 m i 12 m wysokości. Wystaje ponad mgłę, więc widać go z daleka i służy za punkt orientacyjny (jak klif w lesie).
- **Arena Bogmawa**: okrągłe błotne jezioro (promień ok. 16 m) z podwyższonym brzegiem z błota. **Droga do bossa bez znacznika** (odpowiednik grubiejącej grzybni w lesie): im bliżej areny, tym więcej śladów wleczenia w błocie, obgryzionych pni z jasnymi drzazgami i kości ofiar.

## Olbrzymie drzewa: Mire Titan (poprawka autora, 2026-11-25)

> **Zaakceptowane i w grze (2026-11-25):** „Akceptuję, do gry”. Modele `art/models/marsh/titan_0..2.glb` (+ `.json` z danymi kolizji) z `tools/blender/marsh_titan_models.py`, w grze `scripts/fx/marsh_titans.gd` (korzenie budowane pod losowy teren), rozstawienie w `MarshTerrain._layout_titans`. Zrzuty z gry: `art/source/sketches/marsh_ingame_9..12_titan_*.png`. Odpowiedzi na pytania 8–10 przyjęte z propozycji: 4–5 drzew, wejście po hubach (pnącza na razie tylko ozdobą), bez obrażeń od upadku (jak w całej grze).

Autor: „sam ten biom mi się nie podoba. Chciałbym dodać kilka OGROMNYCH drzew, tak wielkich i wysokich, że gracz może chodzić po korzeniach i gałęziach”. Poprawka przed kolejnymi krokami etapu 1. Bryła: `tools/blender/marsh_titans.py` (funkcja `titan`, potem podstawa modelu do gry), w szkicu wywoływana z `mist_marsh_sketch.py`.

**Wygląd.** Obcy, żywy cypryś bagienny, wyższy niż wszystko w okolicy (70–95 m; Blackroot ma najwyżej 24 m):
- **pień** 15–20 m średnicy u dołu, żłobiony przyporami, zwęża się i ginie w koronie. Kora szarobrązowa z porostami i smugami mchu (żywe drzewo, w odróżnieniu od czarnych, martwych Blackrootów),
- **korzenie-mosty** (poprawka autora: „dłuższe, bardziej zawinięte, nawet pomiędzy innymi drzewami, kilka mostów nad rzekami, do polany”): 7–9 zwykłych korzeni na drzewo, grubych na 5–6 m przy pniu, długich na 45–80 m, wije się falami na boki. Z pnia schodzą łagodnie z 7–14 m, nad lądem biegną nisko (1–2 m nad ziemią), nad głęboką wodą wznoszą się łukiem w most (4–6 m nad wodą), a na końcu wbijają się w bagno. Do tego **korzenie celowe**:
  - **mosty nad kanałami:** do 3 na drzewo, przechodzą w poprzek najbliższych kanałów i kończą się kilkanaście metrów za nimi,
  - **między olbrzymami:** sąsiednie drzewa (do 150 m od siebie) wypuszczają korzenie ku sobie, które mijają się i splatają w połowie drogi; razem tworzą sieć suchych ścieżek przez bagno,
  - **do areny:** drzewa w zasięgu 170 m sięgają dwoma korzeniami aż w błotne jezioro Bogmawa,
  - długie korzenie oplata spiralą pnącze (wyglądają na zawinięte, splątane), część zwykłych się rozwidla, wokół z wody wystają kolana korzeni,
- **huby-schody:** wielkie, płaskie huby (półki po 4–5 m) wiją się spiralą po pniu, co 1,4–1,8 m w górę, od miejsca, gdzie wychodzą korzenie, do najniższych konarów. W dzień ciepła ochra, nocą żarzą się bursztynowo,
- **konary w trzech piętrach:** najniższe 28–40 m nad wodą, grube jak droga (4–6 m), prawie poziome, długie na 30–44 m, z odnogami. Wyższe są krótsze i bardziej stromo w górę, więc korona jest szeroka i płaska u góry,
- **liście** w gęstych, poszarpanych kępach: oliwkowa zieleń z rdzawymi plamami (jak jesienny cypryś), pod spodem frędzle pierzastych gałązek,
- **brody mchu** z konarów, długie na 4–14 m, z miodowymi kroplami na końcach (nocą świecą jak na wierzbach),
- **dziupla** przy najniższych konarach, świeci od środka,
- **bioluminescencja** (prośba autora): **blizny** w korze. Na pniu pęknięcia biegną w górę zygzakiem jak błyskawice i rozgałęziają się, wzdłuż korzeni po boku ciągną się żyły z krótkimi pęknięciami w poprzek. W dzień ledwo widoczne (fioletowa szrama), nocą żarzą się purpurą; w grze **pulsują** powoli, jakby drzewo oddychało (fala światła płynie wzdłuż blizny),
- **mech na wierzchu** korzeni i konarów: zielony pas na ciemnej korze, więc z daleka widać, którędy da się iść.

**Ile i gdzie.** W szkicu 5 drzew na mapie 400 × 400 m, rozstawionych tak, żeby każdy kawałek bagna miał jakiegoś olbrzyma w zasięgu wzroku. Dwa (T0 i T1) stoją tak blisko, że ich konary prawie się stykają (w grze: można by tam przejść po konarach z jednego drzewa na drugie). W grze położenie losowane jak reszta mapy: 4–5 drzew, co najmniej 70 m od siebie i od lądowiska, kurhanu i areny.

**Po co w rozgrywce (propozycja):**
- **Wysoka droga.** Po korzeniach chodzi się sucho: pełna prędkość, bez pijawek, bez Bogmawów. Korzenie to mosty nad kanałami i sieć ścieżek między olbrzymami, a kilka dochodzi aż do areny, więc da się przejść spory kawałek bagna suchą nogą, ale trzeba znać drogę (i spada się do wody).
- **Punkt widokowy.** Z najniższych konarów widać całe bagno ponad mgłą: kurhan, arenę, tęczowe kożuchy z Bog Iron (z góry widać je najlepiej). Czytanie bagna z góry, zanim zejdzie się w płyciznę.
- **Nagrody na górze.** W dziupli projekt **Waders** (zastępuje usuniętą Przystań Sporekinów), do tego lepsze znajdźki na konarach i miodowe krople do zebrania.
- **Zagrożenia na górze.** Razorwingi krążą też wokół koron (atak z boku na wąskim konarze jest groźniejszy, bo można spaść). Nocą na konarach jest ciemno, ale huby i krople świecą.
- **Pod korzeniami** płytka woda i cień: dobre miejsce na pijawki i na zasadzki z wody.
- **Noc.** Purpurowe blizny i bursztynowe huby widać z daleka: olbrzymy są nocnymi latarniami bagna (orientacja bez mapy).
- **Arena.** Korzenie wchodzące w błotne jezioro mogą w walce z Bogmawem służyć za kryjówkę nad błotem w fazie 2 (grzęzawisko); do ustalenia w planie bossa.

**Jak to zrobić w Godot (po akceptacji):**
- Model z `marsh_titans.py` → `art/models/marsh/titan_*.glb` (2–3 warianty, LOD), wspólny shader bagna z kołysaniem brod mchu i liści.
- **Kolizja do chodzenia:** korzenie i konary jako łańcuchy kapsuł (`CapsuleShape3D` wzdłuż krzywej, wierzch do chodzenia), pień jako walec, huby jako płaskie walce (stopnie). Nachylenie korzeni do 35°, żeby dało się wejść bez skakania.
- Teren: wał korzeni i błota wokół pnia (już w szkicu), nic małego nie rośnie w pniu i na korzeniach.
- Wydajność: 4–5 dużych obiektów z LOD i cieniem tylko z bliska; liście jako MultiMesh kęp (jak rośliny bagna).

## Kościany Kurhan (mini-biom A)

- Odstaje od bagna: sucho, jasno, wiatr i ptaki po wilgotnym półmroku. Złota trawa i wrzosy zamiast turzycy i trzciny.
- Szkielet olbrzyma: 9 par żeber jak u wieloryba na plaży (wychodzą od kręgosłupa na zewnątrz i w górę, końce zakrzywiają się do środka, klatka jest otwarta u góry, część żeber złamana). Do tego wpół zakopane kręgi, czaszka z kłami na przedzie i kości rozrzucone po zboczach. Między żebrami da się przejść jak tunelem.
- **Bonepicker** (zapowiedź): sęp siedzi na najwyższym żebrze, inne krążą nad kurhanem. Model i walka trafią do planu rozgrywki etapu.

## Arena Bogmaw Elder (zapowiedź)

Nad błotem widać tylko wierzch głowy, świecące bursztynowe oczy i grzbiet z guzowatych płyt, a wokół rozchodzą się kręgi. Wygląd całego bossa i walka trafią do planu rozgrywki.

## Jak to zrobić w Godot (po akceptacji)

- Nowa scena `scenes/levels/expedition_marsh.tscn` i skrypt `scripts/expedition/marsh_expedition.gd` na wzór lasu (dziedziczy po `expedition.gd`), na ekranie wyprawy przycisk „Mist Marsh (test)”.
- **Teren** `scripts/fx/marsh_terrain.gd`: mapa wysokości jak w `forest_terrain.gd` (kolizja `HeightMapShape3D`), losuje przy każdej wyprawie kępy, płycizny, kanały i stawy, kurhan, arenę i ślady wleczenia. Pole gry 400 × 400 m (`half_size = 200`); siatka 257 × 257 punktów co 2 m daje 512 m, więc zostaje po ok. 56 m na brzegi ginące we mgle (jak w lesie). Zapytania: `water_depth(x, z)`, `random_point`, `surface_point` itd.
- **Woda**: jedna płaszczyzna z własnym shaderem; głębokość z tekstury wysokości terenu. Płycizna matowa i półprzezroczysta z rzęsą, głębia jak lustro (odbicia ekranowe albo fresnel z kolorem nieba), nocą świecące glony.
- **Spowolnienie w wodzie**: `Player.speed_multiplier` zależnie od `water_depth` pod graczem (gracz już to obsługuje).
- **Mgła-koc**: `FogVolume` z Godota 4 jako płaski prostopadłościan nad wodą, z materiałem mgły (gęstość z dryfującego szumu), do tego mgła wolumetryczna środowiska. `DayNight` dostaje parametr `mist` (jak `canopy` w lesie). Trzeba sprawdzić wydajność, bo mgła wolumetryczna kosztuje.
- **Modele**: skrypt Blendera `tools/blender/marsh_props.py` → `art/models/marsh/*.glb`: Blackroot w 3–4 wariantach, Weeping Mire w 2, kolana, kłody, kępy, trzciny, lilie, dzwonki, kości kurhanu. Wspólny shader ruchu jak `forest_prop.gdshader`, rozsiew MultiMesh jak w `forest_details.gd`.
- **Reżyser przeciwników**: uogólnić `SpawnDirector` (lista grup, interfejs terenu, efekt pojawienia się: zamiast kokonu z grzybni bańki i kręgi na wodzie).

## Przyjęte w szkicu (do potwierdzenia)

- Mini-biom etapu 1 to **Kościany Kurhan** (wariant A z opisu etapu). Pływające Ogrody Lotosu (B) zostają na później.
- Handel, pływanie i wejście na bagna nie wpływają na wygląd; rozstrzygnę je w planie rozgrywki.

## Pytania do autora

1. ~~Nastrój „zgnilizna i miód”: tak, czy zmienić paletę?~~ Odpowiedź autora: „bardzo mi się podoba”, tylko większa mapa (zrobione: 400 × 400 m).
2. Mgła jako koc do 1–2,5 m (pnie widać ponad nią, nogi farmera giną w mgle): dobra gęstość? W dzień gęściej czy rzadziej?
3. Czytanie bagna (kadr 2): czy różnicę płycizny i głębi widać od razu? Zaznaczyć ją mocniej (jaśniejsza płycizna, więcej rzęsy)?
4. Weeping Mire: zostaje jako ciepły akcent, czy jak na bagno to za dużo ładnej wierzby i lepiej dać więcej czarnych pni?
5. Kościany Kurhan: żebra „jak u wieloryba” i tunel pasują? Wzgórze ma być wyższe albo bardziej skaliste?
6. Pijawki: duże (0,4–0,8 m, widoczne w wodzie) pasują?
7. Wcześniejsze pytania z analizy: bezpieczna strefa z handlem na etapie 1 (przystań Sporekinów na palach czy dopiero przemytnicy w etapie 2), głęboka woda (tylko mocno spowalnia czy pływanie bez strzelania i dasha), wejście na bagna (znalezisko w Grzybowym Lesie czy nagroda za Puffkinga).
8. **Mire Titan:** liczba (5) i wielkość (70–95 m, korzenie do 60 m) pasują? Wygląd korony (oliwka z rdzą) i kory (żywa, szarobrązowa)?
9. **Wejście na górę:** tylko spiralą hub, czy też liany/pnącza do wspinania? I czy po konarach da się przejść z drzewa na drzewo?
10. **Spadanie:** dziś w grze nie ma obrażeń od upadku. Z konara (30 m) do wody bez obrażeń, a na kępę małe obrażenia?
