# Postacie: plan (farmer, kosmiczne stwory, generator)

Notatka z 2026-11-29, **wersja 2** (po poprawkach autora do etapu 0). Propozycja do akceptacji, nic z tego nie jest jeszcze w grze.

Cel: postacie i stworzenia na poziomie otoczenia (gęste, żywe, ciągle coś się w nich rusza) i taki sposób ich robienia, żeby kolejne biomy nie zostawiały długu technologicznego. Stwory mają wyglądać i poruszać się **kosmicznie, a nie jak ziemskie zwierzęta**, a farmer ma mieć naturalną sylwetkę i ruch. Wygląd: [Styl_graficzny.md](Styl_graficzny.md) (finalna decyzja z 2026-12-22). Zasady obcości, ruchu i kontraktu z tego planu nadal obowiązują.

## Co się zmieniło w wersji 2

- **Poprawki autora po etapie 0:** za dużo stworów podobnych do ziemskich (żaba, ważka, trzewikodziób, sęp, krokodyl, pijawka, nietoperz, kleszcz, meduza), a sylwetka i ruch farmera wyglądają sztucznie.
- **Postacią wzorcową jest farmer** (zamiast Sporekina): jest na ekranie przez całą grę, wyznacza skalę wszystkich innych postaci, a szkielet dwunożny i tak trzeba ustalić.
- **Przed kontraktem i generatorem:** szkice kosmicznego języka stworów (etap 1) i diagnoza ruchu oraz warianty sylwetki farmera (etap 2).
- **Generator dopiero dla pierwszego obcego typu ciała**, po zrobieniu jednego stwora tego typu do końca.

## Krótko: czy zaczynać od generatora?

**Nie.** Generator na start to najczęstsze źródło długu: najpierw powstaje narzędzie, a dopiero potem wychodzi, jak ma wyglądać i działać postać. Wtedy przerabia się i narzędzie, i wszystko, co z niego wyszło. Studia robią odwrotnie:

1. ustalają zasady: wygląd, skalę, budżety i kontrakt pliku,
2. robią **jedną postać wzorcową** do końca: model, szkielet, animacje, zachowanie w grze, pomiar,
3. dopiero z niej wyciągają generator, czyli parametryzują to, co ma się różnić,
4. drugi typ ciała pokazuje, co jest naprawdę wspólne (abstrakcja przy drugim przypadku, nie przy pierwszym).

Generator pojawia się w etapie 6. Od etapu 3 piszemy jednak kod tak, żeby nim się stał: biblioteka części zamiast jednorazowego szkicu.

## Stan dziś

| Co | Jak jest | Problem |
|---|---|---|
| Ok. 25 postaci i stworzeń | każde to osobna funkcja w skryptach Blendera; wspólne są tylko klocki (`Builder`, `tube`, `lathe`, `lsphere`, `ellip_tube`) | każdy nowy stwór to kilkaset linii od zera |
| Wygląd stworów | ziemskie zwierzęta w innych kolorach (żaba, ważka, ptaki, krokodyl, pijawka, nietoperz, kleszcz, meduza) | nie czuć obcej planety (ocena autora) |
| Farmer | siatka z metaball, 20 kości, animacje liczone matematycznie (`player_locomotion.py`), 18 materiałów | sylwetka i ruch wyglądają sztucznie (ocena autora) |
| Szkielety | farmer (20 kości, 6 animacji), Thornback (15 kości, 6 animacji); reszta bez szkieletu | różne nazwy kości (`thigh.L` u farmera, `upper_f.L` u Thornbacka); większości stworów nie da się animować porządnie |
| Źródła | Thornback, Pollenbug, Muncher, Lumimoth, Drifter i siatka farmera powstały ręcznie w Blenderze, bez skryptu | nie da się ich odtworzyć ani zmienić parametrem |
| Animacje stworów | w kodzie każdego stwora: obrót `WingL` / `WingR`, `Jaw`, podmiana całych modeli (żaba, sęp) | wygląd splątany z zachowaniem: nowy model = zmiany w AI |
| Punkty na modelu | część na sztywno w kodzie (oczy Bogmawa `EYE_LOCAL`, punkt pyska) | zmiana modelu po cichu psuje rozgrywkę; dobry wzorzec już jest: węzeł `Grip` u Bonepickera |
| Szkice a modele | `marsh_creatures.py` importuje `marsh_stage1_sketch.py` jako bibliotekę | poprawka szkicu może zmienić model w grze |
| Jakość | stwory łąki pochodzą z okresu „low poly” (12.11), Sporekiny mają kanciaste głowy i płaskie poncho | postacie odstają od otoczenia z generatorów |

## Zasady, które chronią przed długiem

1. **Jedno źródło prawdy:** skrypt, ziarno i parametry. Pliki `.glb` i `.blend` to wynik, nigdy nie poprawiamy ich ręcznie (tak jest dziś przy otoczeniu i to działa). Dotyczy też nowego farmera.
2. **Kontrakt postaci spisany przed pierwszą postacią:** skala, przód, początek układu, nazwy kości, materiałów i gniazd, budżety. Walidator sprawdza go przy eksporcie i w teście Godota.
3. **Rozgrywka nie dotyka siatki.** Skrypt stwora mówi: „idź 3 m/s”, „atak”, „patrz na gracza”, „trafiony”. Jak to wygląda, decyduje wspólny komponent postaci. Wymiana modelu nie rusza AI.
4. **Gniazda zamiast liczb:** punkty w modelu (`Socket_Mouth`, `Socket_WeakSpot`, `Socket_HandR`, `Socket_Head`, `Socket_Back`) zamiast `Vector3(0.82, 2.0, 3.0)` w kodzie.
5. **Jeden szkielet na typ ciała, wspólny zestaw animacji.** Nowy stwór tego typu dostaje animacje za darmo.
6. **Wymiana po kawałku:** nowy model obok starego (przełącznik jak `use_model` w `DetailGen`), porównanie w tym samym kadrze, akceptacja, potem **usunięcie starego** modelu i kodu. Bez martwego kodu.
7. **Budżety mierzone od razu** na GTX 1050, nie na końcu.
8. **Biblioteka oddzielona od szkiców:** nowy pakiet `tools/blender/chars/`; szkice tylko go wołają.
9. **Przypięte wersje narzędzi:** Blender 5.2 i Godot 4.7.2 do końca tej pracy (eksporter glTF i format `.blend` zmieniają się między wersjami). Aktualizacja to osobne, zaplanowane zadanie.
10. **Tylko to, czego potrzebują najbliższe dwie postacie.** Jeśli etap trwa 2x dłużej niż plan, tniemy połowę jego listy (zasada z ToDo).
11. **Testy gry po każdej większej zmianie** (`tests/run_tests.ps1`), szczególnie przy farmerze: dotyka go najwięcej kodu.

## Co generujemy, a co nie

- **Generator:** zwykłe stwory i ludki, czyli wszystko, czego jest dużo (stada, wioski, plemiona, wrogowie reżysera). Warianty z ziarna świata.
- **Ręcznie (skryptem, jak dziś), ale na wspólnym kontrakcie:** farmer (postać wzorcowa) i bossowie. Mają te same szkielety, gniazda i walidator, ale unikatowy kształt.
- **Gdzie powstaje siatka:** w Blenderze, nie w grze. Remesh i wygładzanie dają gładkie, organiczne ciała, a Blender sam liczy wagi kości. Pula wariantów trafia do `art/models/chars/`, gra wybiera wariant z ziarna świata, tak jak przy drzewach. Generowanie siatek ze szkieletem w trakcie gry wydłużyłoby wczytywanie (już ok. 6 s przy pierwszej wyprawie) i jest dużo trudniejsze.
- **Ruch:** kilka podstawowych animacji na typ ciała (liczonych w Blenderze, z opóźnieniami i dobieganiem ruchu) plus warstwa liczona w grze: stopy dopasowane do terenu (`TwoBoneIK3D`, `FABRIK3D`), głowa śledząca gracza (`LookAtModifier3D`), sprężyste czułki, ogony, worki, plecak i kapelusz (`SpringBoneSimulator3D`). Wszystkie te węzły są w Godocie 4.7.2 (sprawdzone).

## Kosmiczny język stworów (punkt wyjścia do etapu 1)

Propozycja; kierunek rozstrzygną szkice.

**Czym robimy obcość:**
- **Plan ciała:** 3, 5 albo 6 kończyn, symetria promienista, głowa zrośnięta z tułowiem, chodzenie na mackach albo „dłoniach”, worki z gazem.
- **Sposób ruchu:** toczenie się, ślizg po tafli, skoki na jednej nodze-sprężynie, pulsujący odrzut jak meduza w powietrzu, koziołkowanie. Ruch zdradza obcość z 30 m, zanim widać szczegóły.
- **Materiał:** przeświecająca skóra ze świecącymi narządami w środku, kryształowe i grzybowe części, opalizujący pancerz.
- **Twarz:** oczy na słupkach albo w nietypowej liczbie, pyski otwierane promieniście, pulsujące otwory oddechowe.
- **Ekologia:** stwór związany z systemami planety (grzybnia, kryształy, mgła, olbrzymie drzewa), a nie z ziemską niszą.
- **Jedna rzecz znajoma:** zostaje jeden czytelny sygnał dla rozgrywki, czyli gdzie stwór patrzy i co zaraz zrobi. Reszta jest obca.

**Przykłady na obecnych rolach** (do szkicu, nic nie jest przesądzone):
- **Puffer Frog:** worek gazu na trzech szczudłach, przez skórę prześwitują świecące gruczoły, nadyma się i pęka.
- **Razorwing:** pierścień z wirującymi płetwami-ostrzami i jednym okiem w środku, kręci się jak nasiono klonu.
- **Stilt Shoebill:** trójnóg bez głowy, z długiej szyi zwisa haczykowata „latarnia” jak wabik żabnicy; stoi jak martwa trzcina.
- **Bog Basilisk:** sześcionóg ślizgający się po wodzie, z wachlarzem oczu na słupkach (hipnotyczne spojrzenie dostaje sens w budowie).
- **Bogmaw Elder:** zostaje ogromna paszcza, ale otwiera się promieniście, kilkoma płatami jak kwiat.

## Etapy

Każdy etap kończy się czymś widocznym i akceptacją autora (najpierw szkic, potem wdrożenie).

### Etap 0. Przegląd (zrobione 2026-11-29)

Line-up skali, sylwetki, kamera gry z 5, 15 i 30 m, spis postaci i pomiar budżetu: sekcja „Etap 0: wyniki” niżej. Zasady wyglądu w wersji 1 nieprzyjęte (stwory za bardzo ziemskie, farmer sztuczny); arkusze, spis i pomiar zostają jako stan wyjściowy do porównań.

### Etap 1. Kosmiczny język stworów (szkice)

- **Arkusz A:** 5–6 obecnych ról w obcej wersji obok farmera, z tym samym zadaniem w grze (zasadzka w wodzie, nurkujący latacz, stojący w płyciźnie, szarżujący średni stwór, boss-paszcza). Bryły w Blenderze, render z kilku stron.
- **Arkusz B:** 3–4 nowe plany ciała (np. trójnóg, promienisty, worek z gazem, toczący się).
- **Ruch:** krótkie animowane bryły (GIF) sposobu poruszania się każdego planu ciała, bo obcość widać przede wszystkim w ruchu.
- **Test sylwetki** szkiców: czarne cienie obok obecnych stworów.
- **Zasady wyglądu v2:** zasady z wersji 1 (skala, oczy, świecenie, kolor, ruch) plus obcość, spisane po wyborze kierunku.
- **Gotowe, gdy:** autor wybiera kierunek i 1–2 plany ciała na pierwszy typ, zasady v2 przyjęte.

#### Szkice (2026-11-29, czekają na ocenę)

Pliki w `art/source/sketches/`:
- `alien_1_lineup_day.png`, `alien_1_lineup_night.png`: wszystkie propozycje obok farmera, w dzień i w nocy (nocą świecą tylko stwory),
- `alien_2_silhouettes.png`: z boku jako czarne cienie, na górze dzisiejsze modele, na dole propozycje,
- `alien_3_<muncher|puffer|razorwing|thornback|basilisk|stiltlure>.gif`: sposób poruszania się (bryła, pętla 2 s; podłoże przesuwa się pod stworem).

Skrypt: `tools/blender/alien_sketch.py`. Arkusze A i B połączone: każda z sześciu ról dostała inny plan ciała, więc szkic pokazuje od razu sześć planów.

| Rola w grze (bez zmian) | Dziś | Propozycja | Plan ciała | Ruch | Co zostaje znajome |
|---|---|---|---|---|---|
| **Muncher** („Śpioch”, przyjęty przez autora 2026-12-22): roślinożerca w stadku, objada krzewy, najeżdża farmę | kulka z uszami | pulchny, zaspany wężyk z 3–4 miękkich fałd, bez nóg i części mechanicznych; dwa malutkie palczaste skrzydełka, gruby ogon zwinięty w spiralę nad grzbietem; ciało niebieskie, skrzydełka i ogon koralowe; czuły punkt: wypukły niebieski guzek na czole z kremową obwódką | pełzak | leży na brzuchu i pełza; spłoszony unosi przód i rozwija ogon | śpi: zamknięte oczy i uśmiech; je: równe powieki i wypchany policzek; spłoszony: wielkie oczy i małe „o”; nocą widać guzek i błysk w oczach |
| **Puffer Frog**: susami ku graczowi, z bliska nadyma się i pęka chmurą | ropucha | pęcherz z gazem na jednej sprężystej nodze, przez skórę widać świecące gruczoły, nadęty stawia kolce; ok. 1,4 m (wyższy niż dziś: widać go z dalej) | skoczek | przysiad, wybicie, lot, przysiad przy lądowaniu | skacze jak żaba |
| **Razorwing**: krąży nisko, skoki w bok, zawis i atak na wylot | ważka | cztery płetwy-ostrza na pierścieniu kręcą się wokół ciała z jednym wielkim okiem, pomarańczowe pasy ostrzegają, ogonek ze świecącym końcem; rozpiętość ok. 1,7 m | wirnik | wiruje, przechylony w lot, ogonek się wlecze | jedno oko pokazuje kierunek |
| **Thornback** (WSTRZYMANY 2026-12-23: autor go pomija, prawdopodobnie wypadnie z gry; nowego wyglądu nie robić, kodu na razie nie usuwać): śpi w legowisku, atakuje z bliska, szarżuje | jaszczur z kolcami | rozgwiazda na palcach: płaska kopuła i pięć grubych ramion-łuków z grzebieniami kolców (bursztynowe końce), troje oczu na słupkach, szczęki od spodu; ok. 2,9 m szerokości | promienisty | chód falą po pięciu ramionach; szarża: koziołkuje na ramionach jak koło, śpi zwinięty w kolczastą kulę (te dwa ruchy jeszcze bez szkicu) | kolce, czyli „thorn back” |
| **Bog Basilisk**: zygzakiem po wodzie i lądzie, spojrzenie spowalnia | jaszczurka z grzebieniem | gładkie ciało na sześciu wiciach ze świecącymi dyskami-płozami, rzędy świecących porów; na głowie korona dziewięciu oczu na słupkach jak ukwiał, rozkłada się, gdy gracz patrzy; ok. 2,7 m długości | sześcionóg ślizgacz | środkowe wici wiosłują, ciało sunie zrywami, korona otwiera się i składa | spojrzenie, czyli oczy |
| **Stilt Shoebill**: stoi jak gałąź w płyciźnie, zapowiada i dziobie | trzewikodziób | trójnóg bez głowy: trzy szczudła jak trzciny (kolana wyżej niż ciało), korpus jak kora z porostami, wianuszek drobnych oczu; z przodu zwisa wić ze świecącą paszczą-wabikiem; ok. 3,2 m | trójnóg | stoi, wabik buja się jak wahadło; dziobnięcie: wić cofa się, strzela naprzód, płatki paszczy otwierają się | stoi jak martwa trzcina |

Co widać (ocena przy szkicach):
**Latające stworzenia łąki (przyjęte przez autora 2026-12-23).** Szkice: `art/source/sketches/meadow_flyers_3_day.jpg` i `meadow_flyers_4_night.jpg`. Model do gry w kolejce łąki.

- **Pollenbug** (tylko dzień): liliowy, dwie grube płetwy, jeden zwinięty koralowy pęd na głowie, przyjazna twarz. Czuły punkt: niebieski worek z żółtymi ziarnami pyłku, wyrasta płynnie z ciała.
- **Lumimoth** (tylko noc): kremowy, z trzema grubymi koralowymi płatami; leci z rozłożonymi, zwija się, składając je wokół światła. Czuły punkt: złote jądro pod ciałem, najjaśniejsze w całej postaci. Poświata i plama światła na ziemi są słabe.
- **Drifter** (tylko noc, parzy z bliska): morski niebieski, przygarbiony, kaptur z grubych zachodzących płatów, spirala na czubku, trzy grube ramiona różnej długości z limonkowymi końcówkami, zmrużone limonkowe oczy. Ma wyglądać groźnie, nie przyjaźnie. Czuły punkt: nierówna błękitna kropla w piersi.
- Do sprawdzenia przy modelach: ruch, widok z boku i z tyłu, czytelność płatów kaptura Driftera nocą.

> Uwagi niżej opisują szkice z 2026-11-29. Muncher-obręcz z tych szkiców jest odrzucony, nowy wygląd: `art/source/sketches/muncher_sleeper_3_day.jpg` i `muncher_sleeper_4_night.jpg` (źródło: `mood_bur` w `art/source/look_frames/godot_src/main5.gd`).

- **Sylwetki** różnią się od siebie i od dzisiejszych. Najmocniej czytają się obręcz (koło zębate z dziurą w środku), skoczek (balon na nodze) i trójnóg.
- **Nocą każdy stwór ma własny podpis świecenia:** pierścień różowych pyszczków, limonkowe gruczoły w balonie, jedno turkusowe oko i świecący koniec ogonka, troje oczu i świecące stopki, korona żółtych oczu i świecące obręcze płóz, jeden bursztynowy wabik. Warto zrobić z tego zasadę v2: każdy stwór ma swój wzór świecenia, rozpoznawalny po ciemku.
- **Słabsze miejsca:** Thornback widziany z ukosa nadal trochę przypomina pająka albo kosarza (wygięte ramiona); można skrócić i pogrubić ramiona albo zwinąć ich końce. Ciało Basiliska ma lśniący pancerz jak u chrząszcza. Trójnóg kojarzy się z kosarzem albo trójnogiem z „Wojny światów”.

Ocena autora (2026-11-30): **kierunek przyjęty** („Idziemy w to”). Otwarte, do etapu 5:
- Który plan ciała zrobić do końca jako pierwszy? **Pełzak (Muncher „Śpioch”)**. Tocznik (obręcz) autor odrzucił 2026-12-22 jako mechaniczny, a promienisty (Thornback) jest wstrzymany od 2026-12-23.
- Nazwy: zostają (Muncher, Puffer Frog, Stilt Shoebill...) czy nowe, pasujące do wyglądu?
- Poprawki przy modelowaniu: Thornback mniej pajęczy (krótsze, grubsze ramiona albo zwinięte końce), Basilisk bez pancerza jak u chrząszcza.

#### Zasady wyglądu postaci v2 (z przyjętego kierunku, 2026-11-30)

Obowiązują dla każdej nowej i przerabianej postaci. Od 2026-12-22 punkty 9–11 są dopasowane do [Styl_graficzny.md](Styl_graficzny.md).

1. **Obcość przede wszystkim.** Żadnych ziemskich zwierząt w innych kolorach. Każdy stwór ma:
   - nieziemski plan ciała (pełzak, skoczek, wirnik, promienisty, ślizgacz, trójnóg i kolejne),
   - ruch, którego nie ma na Ziemi,
   - co najmniej jeden obcy materiał: przeświecająca skóra ze świecącymi narządami, kryształ, grzybnia, opalizujący pancerz.
2. **Jedna rzecz znajoma.** Jeden czytelny sygnał dla gracza: gdzie stwór patrzy i co zaraz zrobi (oczy, zapowiedź ataku). Reszta jest obca.
3. **Podpis świecenia.** Każdy stwór ma własny wzór świecenia (kształt, kolor, rytm), rozpoznawalny po ciemku i we mgle. Świeci to, co ma znaczenie w grze: oczy, słaby punkt, zapowiedź ataku.
4. **Sylwetka.** Stwora da się poznać po samym cieniu, z boku i z ukosa. Ma jeden wyróżnik kształtu. Wariant (zarażony, elitarny) zmienia sylwetkę, nie tylko kolor.
5. **Ruch pokazuje plan ciała.** Pełzak faluje fałdami, wirnik kręci, skoczek odbija się od nogi-sprężyny. Ruch zdradza obcość z daleka, zanim widać detal. Nic nie stoi nieruchomo (oddech, mrugnięcie, kołysanie słupków i wici), a zapowiedź ataku jest czytelna z 15 m.
6. **Język kształtów.** Przyjazne: koła, miękkie krzywe, duże oczy. Groźne: kolce, zęby, ostre końcówki. Ciężkie: szeroka podstawa. „Trochę strasznie, trochę uroczo”.
7. **Skala.** W każdym biomie trzy klasy: drobne (do 0,6 m, zawsze ze świeceniem albo wyraźnym dźwiękiem), średnie (0,7–1,8 m), duże (2–4 m, jedna albo dwie na biom).
8. **Oczy.** Wrogowie: świecące, z pionową źrenicą. Przyjaciele i NPC: białko, źrenica i błysk; mrugają.
9. **Kolor.** Jeden kolor rządzi krainą, a stwór się od niego odcina. Na stworze najwyżej dwie duże plamy koloru i jeden mały akcent; ciepły akcent (bursztyn, pomarańcz) ostrzega. Kamuflaż zawsze ma coś, co go zdradza. Bryła odcina się od tła biomu co najmniej jednym wyraźnym stopniem jasności.
10. **Najpierw gruba, prosta bryła.** Detal jej służy: mniej elementów, za to większych, i malowany wzór zamiast drobnicy. Bez płaskich ścianek na krzywiznach; kończyny mają masę i stawy, a nie są prętami.
11. **Styl gry.** Bajkowy film z siłą Raymana 2: malowane plamy, jasna krawędź od światła zza postaci, świeci tylko to, co ważne. Kadry wzorcowe w [Styl_graficzny.md](Styl_graficzny.md).
12. **Proces.** Każdy nowy plan ciała zaczyna się od szkicu bryły i GIF-a ruchu; dopiero po akceptacji model.

### Etap 2. Farmer: diagnoza ruchu i sylwetka

- **Nagranie obecnego ruchu w grze:** bieg, sprint, skręt w miejscu i w biegu, start i hamowanie, skok i lądowanie, dash, zbocze, brodzenie. Z kamery gry i z boku (GIF-y), jako stan wyjściowy do porównań.
- **Lista, co wygląda sztucznie, z przyczyną.** Hipotezy do sprawdzenia na nagraniu:
  - siatka z metaball daje nadmuchane „kiełbaski” bez anatomii i bez fałd ubrania,
  - 20 kości: tułów rusza się jednym blokiem, nie ma palców, plecak, kapelusz i rurka wiszą sztywno,
  - animacje liczone matematycznie: każdy krok identyczny, brak opóźnień i dobiegania ruchu,
  - w grze brakuje pochylenia przy przyspieszaniu i skręcie, startu i hamowania, stóp dopasowanych do terenu.
- **2–3 warianty sylwetki farmera** obok obecnego (proporcje, kombinezon z fałdami, hełm, plecak, rurka, kapelusz): z przodu, z boku, z tyłu i z kamery gry, plus test sylwetki.
- Przy okazji do decyzji: doświetlenie farmera nocą (dziś w lesie to czarna sylwetka ze świecącym plecakiem).
- **Gotowe, gdy:** autor wybiera wariant sylwetki i zatwierdza listę poprawek ruchu.

#### Hełm (poprawka autora, 2026-11-30)

Autor: hełm ładny i nieprzezroczysty, mniejszy, kapelusz zostaje. Szkic (`tools/blender/helmet_sketch.py`, otwiera `art/source/player.blend`, ale go nie zapisuje): `art/source/sketches/helmet2_body.png` (cała postać), `helmet2_head.png` (głowa z ukosa, z boku, od tyłu jak kamera gry), `helmet2_night.png` (nocą). Skorupa ma promień ok. 0,19 m zamiast bańki 0,27 m (ok. 30% mniejsza) i siedzi na obecnym kołnierzu; kapelusz bez zmian.
- **A, wizjer:** kremowa skorupa, duży ciemny wizjer z pomarańczowym obramowaniem (kolor jak chustka i wstążka kapelusza), słuchawki po bokach, antena ze świecącą kulką, lampa na czole (pasuje do latarki na hełmie w grze).
- **B, retro:** miedziana skorupa z okrągłym okienkiem (widać twarz), nity, małe boczne bulaje, zawór na czubku.
- **C, gogle:** jasna skorupa, dwa okrągłe szkła z turkusową obwódką, która świeci nocą (podpis świecenia farmera, lekarstwo na czarną sylwetkę po zmroku), kratka oddechowa.

**Runda 2 (2026-11-30).** Autor odrzucił A, B i C: „taki jak jest, czyli bańka, ale nieprzezroczysta”, z inspiracją Commando z Risk of Rain 2. Bierzemy zasady (gładka kula, duży, jednolity wizjer w jednym mocnym kolorze, mało czystych detali), nie wygląd. Szkic `helmet3_body.png`, `helmet3_head.png`, `helmet3_night.png`. Kula ma R = 0,22 m zamiast 0,27 m (ok. 20% mniejsza), dół na kołnierzu, czubek pod kapeluszem. Wizjer to zaokrąglony prostokąt z cienką linią łączenia; do tego śruby po bokach, linia przez tył i kratka na karku.
- **D:** ciepła biel i bursztynowy wizjer, który nocą lekko świeci (podpis świecenia farmera, ciepły jak latarka).
- **E:** łupkowy, niebieskoszary hełm z bursztynowym wizjerem.
- **F:** ciepła biel i ciemny, lustrzany wizjer z turkusowym połyskiem; nocą prawie znika.

**Wybór i wdrożenie (2026-12-01): wariant D**, kapelusz 5 cm niżej, żeby nachodził na bańkę („niech nachodzi na hełm trochę niżej”).
- **Skrypt:** `tools/blender/player_helmet.py` (bańka z biblioteki `tools/blender/chars/helmet.py`, wspólnej ze szkicem). Usuwa szklaną bańkę i dokłada nową do `Player_Mesh` z wagą 1 na kość `head`, obniża kapelusz (`HAT_DROP`, licząc od oryginału) i eksportuje `player.glb` ustawieniami z `player_locomotion.py`. Kolejne uruchomienia dają ten sam wynik. Kopia sprzed zmiany: `art/source/player_before_bubble.blend`.
- **Nowe materiały:** `PL_HelmetShell`, `PL_VisorAmber` (lekko świeci), `PL_HelmetDark`; `PL_Glass` usunięty. Kod gry hełmu nie dotyka (kombinezon Waders zmienia tylko `PL_Overalls` i `PL_Boots`).
- **W grze** (`helmet_ingame_day.png`, `helmet_ingame_night.png`): w dzień wizjer ma złoty odcień, nocą świeci ciepło i odcina farmera od tła (`farmer_motion_idle_front_night.gif`, `farmer_motion_run_side_night.gif`). Testy gry po zmianie: 17/17, 925 sprawdzeń. GIF-y `farmer_motion_idle_front`, `run_side` i `turn_back` pokazują już nowy hełm; ruch i pomiar ślizgania bez zmian.

Plan wdrożenia z czasu szkicu (zrealizowany): hełm skryptem do `art/source/player.blend` (przypięty do kości `head`, materiał `PL_Glass` usunięty), eksport `player.glb`, zrzuty z gry w dzień i w nocy, testy gry.

#### Warianty sylwetki (2026-12-06)

**Wybór autora: A (krępy).** Proporcje A to cel dla nowego modelu farmera w etapie 4. Liczby (skale kości względem dzisiejszego modelu) są w `VARIANTS` w `tools/blender/farmer_silhouette_sketch.py`: nogi krótsze o 16%, barki o 28% szersze, klatka i ręce o 20–25% grubsze, dłonie i buty o 38% większe, szyja o 20% krótsza; wzrost z kapeluszem 1,80 m. Lista poprawek ruchu (niżej, przy diagnozie) przeszła bez uwag autora. **Etap 2 zamknięty.**

Studium proporcji: kości obecnego modelu skalowane w pozie A (bez dziedziczenia skali, więc bez ścinania brył), postać stoi stopami na podłodze. Hełm D, kapelusz, ogrodniczki i plecak bez zmian; detal (anatomia, fałdy ubrania) przyjdzie z nowym modelem w etapie 4. Skrypt `tools/blender/farmer_silhouette_sketch.py` (otwiera `player.blend`, nie zapisuje go; wspólne narzędzia renderu w `tools/blender/chars/sketch.py`). Arkusze: `art/source/sketches/farmer_sil_1_views.png` (z ukosa, z przodu, z boku, od tyłu jak kamera gry) i `farmer_sil_2_black.png` (czarne sylwetki z przodu i z boku); kolumny: dziś, A, B, C.

| Wariant | Wzrost z kapeluszem | Co zmienione |
|---|---|---|
| dziś | 1,90 m | długie, cienkie nogi, wąskie barki, małe dłonie |
| **A, krępy** | 1,80 m | nogi krótsze o 16%, barki i klatka szersze o ok. 25%, grubsze ręce i nogi, dłonie i buty o 38% większe: bohater z kreskówki |
| **B, smukły** | 2,00 m | nogi dłuższe o 12%, węższy tułów, cieńsze ręce i nogi, mniejsze dłonie |
| **C, uroczy** | 1,61 m | nogi krótsze o 30%, krótki tułów i szyja, dłonie i buty o 55% większe: bańka z kapeluszem względnie duża |

Ocena przy szkicu: A czyta się najlepiej z kamery gry (szerokie barki, duże dłonie i buty widać z daleka) i pasuje do „trochę strasznie, trochę uroczo”. C jest najbardziej zabawkowy. B wygląda najbardziej realistycznie, ale z daleka znika najszybciej (cienkie kończyny).

Doświetlenie nocą (pytanie z diagnozy): świecący wizjer hełmu D w dużej mierze to załatwia; do potwierdzenia w grze przy nowym modelu.

#### Nagranie i diagnoza (2026-11-30)

Nagranie: `art/source/sketches/farmer_motion_<ujęcie>.gif`, 11 ujęć. Łąka: `run_side`, `sprint_side`, `run_front`, `turn_back`, `turn_curve`, `strafe`, `jump_side`, `dash_side`, `idle_front`. Bagno: `slope_side` (zbocze Kościanego Kurhanu), `wade_side` (brodzenie).

Skrypt `tests/_farmer_motion.tscn`: stały czas gry (`--fixed-fps 30`, nagranie nie zależy od komputera), udawane klawisze, kamera gry albo kamera z boku lub z przodu idąca za farmerem. W konsoli mierzy ślizganie stóp, czyli prędkość stopy względem ziemi, kiedy powinna stać. To ten sam pomiar co przed i po poprawkach; liczby są przybliżone, bo stopa w locie nisko nad ziemią też się czasem liczy.

**Poprawka 2026-12-11: liczby w tej tabeli są zawyżone.** Pomiar brał próbki w takcie fizyki (60 na sekundę), a pozy liczą się raz na klatkę nagrania (30 na sekundę), więc stojącej stopie doliczał ruch całego ciała. Poprawne liczby v1 i v2 są w etapie 4c.

| Ujęcie | Ślizganie stóp: średnio / najgorzej (m/s) |
|---|---|
| Idle | 0,00 / 0,02 |
| bieg z boku (start, bieg, hamowanie) | 1,47 / 7,1 |
| sprint z boku | 2,37 / 8,5 |
| bieg z przodu | 2,74 / 6,0 |
| zawrócenie | 1,67 / 9,5 |
| łuk (kamera się obraca) | 3,11 / 6,6 |
| bieg w bok | 1,49 / 13,3 |
| skok | 2,44 / 6,6 |
| dash | 3,96 / 23,8 |
| zbocze | 2,70 / 5,8 |
| brodzenie | 1,99 / 6,0 |

**Co wygląda sztucznie i dlaczego:**
1. **Tułów zawsze pionowy.** Farmer nie pochyla się przy ruszaniu, w biegu, na zboczu ani w skręcie. Animacje mają małe, stałe pochylenie, a gra nie dokłada nic od przyspieszenia i skrętu.
2. **Obrót jak na obrotnicy.** Przy zawróceniu i biegu w bok model obraca się wokół pionowej osi w ok. 0,2 s, bez kroków obrotu, a nogi dalej grają bieg do przodu. Przyczyna: obrót modelu jest tylko interpolowany (`turn_speed` 12), nie ma animacji skrętu ani biegu w bok. Stopy „przeskakują” wtedy z prędkością do 9–13 m/s.
3. **Start i hamowanie bez kroków.** Prędkość rośnie i spada w ok. 0,25 s, bieg przenika się z Idle w 0,15 s i gra zwolniony, więc stopy suną po ziemi. Ziemię trzymają tylko w środku biegu, przy pełnej prędkości. Nie ma chodu: przy każdej prędkości powyżej 0,6 m/s gra zwolniony bieg.
4. **Ręce przed sobą.** Dłonie z narzędziami są cały czas przed brzuchem, łokcie zgięte, zamach mały.
5. **Zbocze, nierówności i woda.** Ten sam bieg co na płaskim: na zboczu tylna stopa wchodzi w ziemię, przednia wisi, ciało stoi pionowo. Nie ma IK stóp ani pochylenia pod górę. W wodzie po pierś gra zwykły, zwolniony bieg, a ręce zostają przed sobą nad wodą. Brakuje brodzenia: wysokich kolan, rąk uniesionych w górę i rozgarniania wody.
6. **Skok jedną pozą, lądowanie bez amortyzacji.** Skok trzyma ostatnią klatkę aż do ziemi, a po lądowaniu od razu wraca bieg.
7. **Dash to rozciągnięcie całego modelu** (skala 0,8 / 0,9 / 1,3) i jedna poza; stopy jadą z prędkością dasha.
8. **Idle jak manekin.** Proste, złączone nogi, ręce zwisają prosto, ruchu prawie nie widać z kamery gry. Twarz w bańce jest jasnoszara i bez wyrazu.
9. **Brak ruchu wtórnego.** Plecak, kapelusz, rurka i szelki nie bujają się, hełm siedzi sztywno.
10. **Siatka i sylwetka.** Nadmuchane kończyny z metaball bez anatomii i fałd ubrania; długie nogi i tułów, mała głowa w dużej bańce; 18 materiałów.

**Lista poprawek ruchu (propozycja do zatwierdzenia):**
- pochylenie do przodu i przechył w skręcie liczone w grze, z przyspieszenia i skrętu,
- krótkie animacje startu, hamowania, skrętu w miejscu i zawrócenia,
- bieg w bok i do tyłu (mieszanie kierunków) zamiast obracania modelu,
- chód przy małej prędkości zamiast zwolnionego biegu, a prędkość animacji dopasowana do prędkości postaci w całym zakresie,
- IK stóp na zboczu i nierównościach, pochylenie pod górę i z góry,
- brodzenie w głębokiej wodzie (wysokie kolana, ręce w górze), mieszane z biegiem według głębokości,
- skok w fazach (wybicie, lot, opadanie, lądowanie z ugięciem),
- dash z pozą wypadu zamiast rozciągania modelu,
- Idle z lekko ugiętymi kolanami i ciężarem na jednej nodze, z wariantami (rozglądanie się, poprawienie kapelusza, otrzepanie rąk),
- ruch wtórny: plecak, kapelusz, rurka i szelki na sprężystych kościach,
- ręce: większy zamach, narzędzia trzymane luźniej.

### Etap 3. Kontrakt, szkielet dwunożny, komponent postaci

Podzielony na dwie części: 3a to umowa i kod gry, 3b to szkielet i ruch proceduralny.

**Zmiana kierunku po teście UAL (2026-12-06):** nowe szkielety dostają nazwy kości z profilu humanoida Godota (`Hips`, `LeftUpperArm`...), a nie nazwy farmera. Dzięki temu animacje z bibliotek przechodzą bez map i przemianowywania przy imporcie. Farmer v1 zostaje na swoich nazwach do etapu 4: kod pyta o kości nazwami z profilu, a mapa w `PlayerAnimator.BONES` tłumaczy je na nazwy farmera.

#### 3a. Kontrakt, komponent, walidator (zrobione 2026-12-06)

- **Kontrakt:** [Postacie_kontrakt.md](Postacie_kontrakt.md) (wersja 1): układ i jednostki, szkielet (nazwy z profilu, poza T, osie, przedrostki `Spring_` i `Mech_`), gniazda `Socket_*`, materiały, animacje, budżety, pliki, reguły walidatora, wyjątki starszych modeli.
- **Komponent `CharacterVisual`** (`scripts/characters/character_visual.gd`): jedyna droga od gry do modelu postaci.
  - Konfiguracja: stany ruchu, zapętlone klipy, przenikanie, akcje nakładane na część ciała (filtr kości w nazwach z profilu), poza siedząca, mapa nazw dla starszych modeli.
  - API: `set_state(stan, szybkość)`, `fire(akcja)`, `set_seated(on)`, `bone(nazwa z profilu)`, `socket(nazwa)`, `skeleton()`.
  - Stała `UPPER_BODY`: górna połowa ciała w nazwach profilu; kości, których model nie ma (np. `UpperChest` u farmera v1), są pomijane.
- **Farmer przez komponent:** `PlayerAnimator` dziedziczy po `CharacterVisual` i podaje konfigurację farmera oraz mapę `BONES`; z gameplayu zostało w nim tylko wybieranie stanu z prędkości gracza. `player.gd` i testy bez zmian.
  - Drzewo animacji jest takie samo jak wcześniej: te same nazwy węzłów, czasy przenikania i 9 kości w filtrze strzału. Pilnuje tego test.
  - Nagranie przed zmianą i po niej (bieg, sprint, skok, dash, Idle, 520 klatek przy stałym czasie gry) porównane klatka po klatce.
- **Walidator** (`tests/test_characters.gd`): sam wykrywa każdy `.glb` w `art/models/chars/`, a starsze modele bierze z listy wyjątków.
  - Wyjątki działają jak zapadka: wyjątek, który przestał być potrzebny, też jest błędem.
  - Test sprawdza też sam walidator: poprawny model testowy (zbudowany w kodzie) przechodzi bez uwag, a każdy z 12 rodzajów zepsucia jest łapany.
- `tests/retarget/_setup_retarget.gd` bierze mapę farmera z `PlayerAnimator.BONES` (jedno źródło) i działa jako scena, bo kod gry potrzebuje autoloadów.
- **Budżet farmera:** 40 tys. trójkątów zamiast zakładanych 35 tys. Farmer v1 z bańką hełmu ma 35,1 tys., a bohater jest zawsze w kadrze, z bliska i tylko jeden.

#### 3b. Szkielet i ruch proceduralny (zrobione 2026-12-06)

- **Profil z Godota jako jedno źródło:** `tests/_dump_humanoid_profile.gd` zrzuca `SkeletonProfileHumanoid` (56 kości: nazwy, rodzice, osie pozy referencyjnej) do `tools/blender/chars/humanoid_profile.json`.
  - Z osi wyszła zasada zginania: obrót o dodatni kąt wokół +X przesuwa koniec kości wzdłuż jej osi Z. Kolano zgina się wtedy do tyłu, łokieć i udo do przodu, stopa palcami w górę, palce do dłoni.
  - Liczby kontraktu (budżety, gniazda, wymagane kości, tolerancje) są w `tools/blender/chars/contract.json`. Czytają go Blender i test Godota.
- **Biblioteka Blendera:**
  - `chars/skeleton.py`: szkielet z osiami dokładnie z profilu i stawami z proporcji; `FARMER_A` to pomiar farmera v1 ze skalami wariantu A. Do tego łańcuchy `Spring_` i gniazda.
  - `chars/contract.py`: sprawdzenie przed eksportem, które przy błędzie przerywa skrypt.
  - `chars/export.py`: wspólne ustawienia glTF.
- **Manekin** `tools/blender/mannequin.py` → `art/models/chars/farmer/mannequin_a.glb` (podgląd `art/source/sketches/mannequin_a_views.png`):
  - 61 kości: profil bez oczu i szczęki plus plecak 2, kapelusz 2 i rurka 4;
  - 17 tys. trójkątów, 2 materiały, 5 gniazd;
  - przechodzi kontrakt w Blenderze i walidator w Godocie bez wyjątków;
  - surowy GLB różni się od osi profilu o 0,000°, więc „Overwrite Axis” przy imporcie niczego nie zmienia.
- **Import postaci:** `tests/_setup_char_imports.tscn` (kod `tests/char_import.gd`, wspólny z testem UAL) ustawia mapę 1:1 i nazwę `%GeneralSkeleton`. Usuwa też ścieżki kości spoza mapy, np. końcówki palców UAL.
- **`CharacterVisual`, nowe moduły:**
  - `libraries`: np. cała biblioteka UAL;
  - `foot_ik` → `FootPlanter` (`scripts/characters/foot_planter.gd`): promień pod stopą, biodra w dół, IK dwóch kości z kolanem jak w animacji, stopa pochylona do zbocza, gdy stoi;
  - `look` → `LookAtModifier3D` na szyi (40%) i głowie;
  - `springs` → `SpringBoneSimulator3D`;
  - nowe metody: `set_look_target`, `set_grounded`, `set_foot_ik`.
  - Godot po każdej klatce przywraca pozę z animacji, więc poprawki się nie nawarstwiają. Pozę końcową widać w `skeleton_updated` i w gniazdach.
- **Test** `tests/test_character_motion.gd`:
  - każda z 2236 ścieżek UAL trafia w kość manekina;
  - chód porusza udem o 48°, a biodra zostają na wysokości manekina;
  - stopy: na płaskim bez zmian (1 mm), na zboczu 20° kostki 0,157 i 0,166 m nad terenem (w spoczynku 0,170), biodra niżej o 7 cm, kolano zgina się do przodu, na schodku 15 cm stopa wyżej o 15,9 cm;
  - patrzenie: cel 45° daje obrót o 45°, przy celu za plecami głowa zostaje w granicy względem szyi;
  - sprężyny: plecak zostaje w tyle o 61° przy szarpnięciu i wraca.
- **Pokaz w grze** `tests/_char_walk.tscn` (wtedy `_mannequin_walk`) na Bagnach Mgieł. GIF-y `art/source/sketches/mannequin_slope_ik.gif`, `mannequin_slope_noik.gif`, `mannequin_look.gif`, `mannequin_springs.gif` i porównanie `mannequin_slope_compare.png`.
  - Prędkość chodu z animacji mierzy się po nasadzie palców, bo kostka przetacza się nad stopą i zawyża wynik. Chód UAL na nogach wariantu A to 0,84 m/s (spokojny chód), a trucht 5,27 m/s.
  - Manekin idzie z tą prędkością, więc stopy mało się ślizgają: 0,17 m/s w chodzie (poprawka 2026-12-11; wcześniej podane 0,08–0,09 było zaniżone o połowę przez błąd pomiaru).
- **Wnioski na etap 4:**
  - Chód UAL jest wolny jak na farmera. Potrzebny szybszy chód: UAL Pro albo własny klip.
  - W truchcie UAL stopa ślizga się w samej animacji (podparcie ok. 0,08 s), więc do biegu farmera trzeba lepszego klipu albo dopasowania długości kroku (stride warping).
  - Kapelusz przy 5 m/s odchyla się mocno; usztywnić.
  - Palce stopy UAL schodzą ok. 2 cm pod ziemię. Do sprawdzenia przy prawdziwym bucie.

#### Test przenoszenia animacji Quaternius UAL na farmera (2026-12-05)

Droga jak w planie: wbudowany w Godota retargeting przy imporcie (`SkeletonProfileHumanoid`). Oba szkielety dostają mapę kości do profilu humanoida, a importer przemianowuje kości na nazwy z profilu, nazywa szkielet `GeneralSkeleton` (unikalny węzeł) i nadpisuje osie spoczynkowe (`retarget_method` = Overwrite Axis). Ścieżki animacji celują wtedy w `%GeneralSkeleton:<kość>`, więc biblioteka animacji UAL działa na farmerze bez żadnych przeróbek.
- **Pliki:**
  - `tests/retarget/_setup_retarget.gd`: mapy kości `art/third_party/quaternius_ual1/ual_bone_map.tres` (53 kości z palcami) i `tests/retarget/farmer_bone_map.tres` (20 kości), opcje importu w plikach `.import` z kluczami z kodu Godota 4.7,
  - kopia farmera `tests/retarget/farmer_retarget.glb`: gra dalej używa `player.glb` bez zmian, bo przemianowane kości zepsułyby `PlayerAnimator`; skrypt odświeża kopię, gdy `player.glb` jest nowszy,
  - `tests/retarget/_retarget_test.tscn`: obok siebie farmer z własną animacją, farmer z UAL i manekin UAL; GIF-y `art/source/sketches/retarget_<ruch>.gif`, kadr porównawczy `retarget_compare.png`.
- **Poza spoczynkowa:** UAL stoi w pozie T, farmer w pozie A (ręce ok. 50° w dół). Dla farmera włączona poprawka sylwetki (`fix_silhouette`, bez stóp); po imporcie ramię farmera stoi poziomo jak w UAL.
- **Wynik:** przeniesienie działa we wszystkich 10 sprawdzonych ruchach (Idle, chód, jog, sprint, skok, przewrót, celowanie z pistoletu, naprawa na klęczkach, podnoszenie, jazda).
  - Chód, jog i sprint z UAL wyglądają na farmerze wyraźnie naturalniej niż jego własny bieg: pochylenie, zamach rąk, przenoszenie ciężaru.
  - Klęczenie, podnoszenie i siedzenie trafiają w ziemię i siedzisko.
- **Do poprawy:**
  - Dłonie: kości dłoni farmera są inaczej skręcone niż w UAL, więc trzymane przedmioty (pistolet, narzędzie) obracają się źle, najmocniej przy celowaniu. Lekarstwo w etapie 3: osie dłoni zgodne z profilem w nowym szkielecie.
  - Farmer nie ma kości `UpperChest`, więc wyginanie tułowia z UAL jest częściowo gubione. Do dodania w szkielecie.
  - Darmowa wersja UAL nie ma ruchu w 8 kierunkach ani kroków startu i zatrzymania; są w płatnej Pro (ok. 10 USD, decyzja autora).
- **Wniosek:** UAL nadaje się na bazę animacji farmera i ludków. Szkielet z etapu 3 projektujemy od razu pod profil humanoida: poza T, osie zgodne z profilem, `UpperChest`, palce.

### Etap 4. Farmer: postać wzorcowa

Podzielony na cztery części; każda kończy się czymś, co autor ocenia.

#### 4a. Szkic nowego farmera (zrobione 2026-12-06, wybrany wariant B)

- Szkic jest od razu modelem 3D na szkielecie z kontraktu (proporcje A), więc wybrany wariant przechodzi do 4b bez przerysowywania.
  - Kod: `tools/blender/chars/farmer.py` (części), `tools/blender/chars/meshkit.py` (bryły z kolorem i kością), `tools/blender/chars/skin.py` (wagi skóry).
  - Szkic: `tools/blender/farmer_v2_sketch.py`.
- **Zostaje z farmera v1:**
  - sylwetka A, bańka D z bursztynowym wizjerem, kapelusz nisko na bańce;
  - kolory: kremowa koszula, niebieskie ogrodniczki, czerwona chustka i wstążka, żółte guziki, oliwkowy plecak ze świecącą kapsułą nasion, rurka powietrza do kołnierza, gadżety na nadgarstkach, jasnobrązowe rękawice, brązowe buty.
- **Znika:** twarz pod nieprzezroczystą bańką (skóra, oczy, blask oczu, włosy, usta: 5 materiałów, których nie widać).
- **Materiały: 6 zamiast 20:**
  - tkanina z kolorem w wierzchołkach (koszula, ogrodniczki, rękawice, buty, chustka);
  - twarde części z kolorem w wierzchołkach (plecak, klamry, gadżety, kołnierz, rurka);
  - słoma, skorupa hełmu, wizjer (świeci), blask (kapsuła nasion, ekran gadżetu).
- Trzy warianty detalu, ten sam układ kolorów:
  - **A „v1 dopracowany”:** napierśnik z kieszenią i ołówkiem, szelki z przeszyciem na krzyż, łaty na kolanach, kieszeń z tyłu, mankiety, buty z podeszwą, noskami i sznurówkami, plecak z kapsułą, kieszeniami i wentylacją, rurka powietrza;
  - **B „polowy”:** A + pas z sakwami (kielnia, świecące nasiona), nakolanniki, podwinięte rękawy (pod spodem ciemny kombinezon), większy plecak ze zwiniętym wężem i anteną, szelki plecaka ze spięciem na piersi;
  - **C „pionier”:** A + pikowane rękawy, naramienniki, dwa wskaźniki na napierśniku, plecak z dwoma zbiornikami i dwiema rurkami, grubsze buty ze świecącym paskiem.
- **Szkic (2026-12-06):** `art/source/sketches/farmer2_1_views.png` (z ukosa, z przodu, z boku, od tyłu; kolumny A, B, C) i `farmer2_2_close.png` (góra z przodu i z tyłu).
  - Wszystkie warianty mają 6 materiałów.
  - Trójkątów jest 74–83 tys., bo ciało z metakul ma gęstą siatkę; do 40 tys. zejdzie w 4b (rzadsza siatka i uproszczenie).
- **Wnioski z budowy:**
  - Bańka hełmu zwisa nad barkami (przy z = 1,40 m promień ok. 0,20 m). Wszystko, co ma być widać na górze tułowia (szelki, guziki, napierśnik), musi leżeć niżej albo dalej od szyi niż w v1.
  - Detale na ciele (napierśnik, łaty, kieszenie, szelki, pas) kładzie się promieniami na gotową powierzchnię (drzewo BVH), więc same przylegają do brył.

#### 4b. Model w docelowej jakości (zrobione 2026-12-10, wariant B „polowy” zaakceptowany)

- Wybrany wariant: gęsty detal (szwy, fałdy, przetarcia), budżet: 40 tys. trójkątów, 8 materiałów, 80 kości. Kontrakt w Blenderze i walidator bez wyjątków.
- Kości sprężyste: plecak, kapelusz, rurka, końce chustki; gniazda: dłonie, głowa, lampa, plecy.
- **Model (2026-12-10):** `tools/blender/farmer_v2.py` → `art/models/chars/farmer/farmer_b.glb` (źródło `art/source/farmer_b.blend`).
  - Liczby: 37,9 tys. trójkątów, 6 materiałów, 67 kości, 5 gniazd, jedna siatka.
  - Przechodzi kontrakt w Blenderze i walidator w Godocie bez wyjątków.
  - Podgląd: `art/source/sketches/farmer_b_views.png`, `farmer_b_close.png`.
- **Co doszło względem szkicu:**
  - fałdy: zebrane nogawki nad mankietami, fałda w zgięciu łokcia, łagodna pacha;
  - szwy boczne nogawek, nity, guziki boczne;
  - przeszycie przy podeszwie, oczka sznurówek, przeszycia na grzbiecie rękawic;
  - lamówka i uchwyt plecaka, naszywka na lewym ramieniu;
  - zużycie w kolorze wierzchołków (brud na dole nogawek, kurz na butach, ciemniejsze dłonie, plamistość tkaniny);
  - kości sprężyste: plecak, kapelusz, rurka, oba końce chustki, antena, obie sakwy.
- **Budżet:**
  - ciało z metakul uproszczone przed liczeniem wag (koszula 6,2 tys., ogrodniczki 5,8 tys., rękawice 2,8 tys., buty 1,9 tys.);
  - mnożnik segmentów drobnych części 0,7.
- **Wnioski z budowy:**
  - Nogawki muszą mieć owalny przekrój, węższy w bok: udo 0,085 m przy głębokości 0,115 m.
    - Przy x nogi 0,11 m szersze nogawki łączyły uda błoną, bo pola metakul obu nóg sumują się pośrodku.
    - W rozkroku z animacji UAL błona rwała się na odwrócone ściany, które w grze wyglądały jak dziury za kolanami.
    - Do tego wagi nie mieszają stron (lewa nogawka bez prawej nogi).
    - Pomiar: kolano zgięte o 35° ma 0 odwróconych ścian, o 50° ok. 20 (zwykłe zapadanie stawu).
  - Części na ciele dostają wagi z ciała. Sztywna naszywka chowała się pod rękawem w pozie A.
  - Importer glTF włączał kolor z wierzchołków tylko w części materiałów: tkanina wyszłaby biała, a hełm czarny. Naprawione skryptem po imporcie i regułą `vertex_color` w walidatorze.
  - Cienka fałda pod kolanem zapadała się w zgiętym kolanie i przebijała siatkę; usunięta.
  - Kapelusz na kości sprężystej musi być sztywny (siedzi na bańce), inaczej przechyla się przy każdym obrocie głowy.
- **W grze:** `tests/_char_walk.tscn -- model=farmer_b` (bagno: zbocze ze stopami na terenie i bez, patrzenie, trucht z zatrzymaniem, kamera krążąca wokół). GIF-y `art/source/sketches/farmer_b_*.gif`. Ślizganie stóp 0,17 m/s jak u manekina (poprawka 2026-12-11).
- **Ząbki koszuli pod pachą** (widoczne z bliska przy szelce plecaka): poprawione w 4c (wagi pachy, niżej).

#### 4c. Animacje warstwami i farmer w grze (zrobione 2026-12-12, czeka na ocenę autora)

- **Klipy:** UAL dla bazy; szybszy chód i bieg do decyzji (UAL Pro albo własne klipy z Blendera); oddech z wariantami, skok, dash, strzał.
- **Start, hamowanie, skręt w miejscu.**
- **W grze:** pochylenie przy przyspieszaniu i skręcie, stopy na terenie, patrzenie, sprężyny, łagodniejsze przejścia, prędkość odtwarzania z prędkości kroku.
- `PlayerAnimator` na `CharacterVisual` bez mapy `BONES`; nowy model w grze obok starego (przełącznik).
- Konfiguracja sprężyn farmera (dziś w `tests/_char_walk.gd`, `MODELS["farmer_b"]`) przechodzi do `PlayerAnimator`.

**Wynik (2026-12-10):**
- **W grze gra farmer v2** (`scenes/player/player.tscn` → `farmer_b.glb`). **F7** przełącza na farmera v1 i z powrotem w każdej chwili (porównanie); `-- farmer=v1` przy starcie. Przy zmianie pijawki przenoszą się na nowy model, woderki i siedzenie w traktorze zostają.
- **Kod:**
  - `PlayerAnimator` (farmer v2, bez mapy kości, sprężyny przeniesione z `_char_walk.gd`);
  - `PlayerAnimatorV1` (stary farmer, osobny plik do usunięcia w 4d);
  - w `CharacterVisual` doszły: klipy stanów (`clips`), synchronizacja cykli kroku (`sync`), czasy przejść (`xfade_to`) z krzywą wolno-szybko-wolno, siedzenie z klipu (`seat_state`) i warstwy ciała (`layers`);
  - nowy modyfikator `BodyLayers`;
  - w `FootPlanter` doszły: długość kroku, pochylenie całego ciała, przysiad i stopy w miejscu.
- **Klipy UAL (darmowe) na stanach gry:**
  - Idle; Walk (do ok. 1,8 m/s); Run = Jog_Fwd (5,27 m/s bez ślizgania, gra biega 5,0); Sprint (7,35 m/s, gra 8,5);
  - Jump: pętla w powietrzu; Dash: Roll, czyli nurek z przewrotem, 2× szybciej, co najmniej 0,42 s; Seat: Driving, ręce na kierownicy traktora;
  - strzał: Pistol_Shoot na górze ciała;
  - lądowanie po długim locie w miejscu: Jump_Land, przerywane, gdy farmer rusza.
- **Dopasowanie kroku:**
  - Różnicę między prędkością farmera a klipu dzielą po równo szybkość odtwarzania (0,6–1,45×) i długość kroku (0,6–1,3×, przez IK stóp).
  - Trucht w głębokiej wodzie (2,25 m/s) to zwolniony trucht krótkimi krokami, a nie animacja w zwolnionym tempie.
  - Na zboczu krok skraca się z nachyleniem (cos²), więc farmer nie kuca tak nisko.
- **Synchronizacja:** przejście trucht ↔ sprint ↔ chód zaczyna nowy klip w tej samej fazie kroku (lewa stopa z przodu: Walk 0,0, Jog 0,915, Sprint 0,85).
- **Warstwy ciała:**
  - pochylenie z przyspieszenia: tan(kąta) = a/g × 0,35, do ok. 13°, przez sprężynę z odbiciem po zatrzymaniu; zakręt wychodzi sam, z przyspieszenia dośrodkowego;
  - oddech: w spoczynku 0,24 Hz, po sprincie do 0,7 Hz i mocniej, uspokaja się przez ok. 20 s;
  - przysiad po lądowaniu: biodra w dół, kolana zgina IK, tułów lekko do przodu.
- **Stopy w miejscu, gdy farmer stoi:**
  - Stopa trzyma się ziemi, a po obrocie ciała o ponad 22° albo przesunięciu o 13 cm robi krok (0,2 s, łuk 7 cm, nogi na zmianę).
  - Gdy ciało przestanie się ruszać, stopa skręcona o ponad 8° dostawia się jeszcze jednym krokiem.
  - Po zatrzymaniu z biegu stopy same robią krok dostawiający.
- **Patrzenie:**
  - po strzale głowa patrzy w cel kamery, z jej pochyleniem;
  - w miejscu głowa patrzy tam, gdzie kamera, jeśli jest przed farmerem;
  - po 5 s bezruchu farmer rozgląda się na boki co 3,5–7 s.
- **Woderki na farmerze v2:** część ubrania w UV2 (kontrakt). Trójkąty ogrodniczek i butów idą do osobnej powierzchni z gumą, z jasnością brudu z koloru wierzchołków.
- **Pacha:** bok tułowia pod barkiem bez wag ramienia, więc koszula nie przebija szelki plecaka przy opuszczonych rękach. Przed (góra) i po (dół): `art/source/sketches/farmer_b_armpit_fix.png` (Blender, ramiona 78° w dół).
- **Nagranie:** `tests/_farmer_motion.tscn -- tag=v2`, te same ujęcia co w etapie 2 plus `turn_place` (obrót w miejscu z góry) i `shoot_run` (strzały w biegu). GIF-y: `art/source/sketches/farmer_motion_<ujęcie>_v2.gif`.

**Ślizganie stóp, pomiar równy dla obu modeli (2026-12-11).** Tabela z 2026-12-10 (np. bieg 1,47 → 0,65) była błędna: v1 mierzono starą, zawyżającą metodą, a v2 nową. Teraz oba modele są mierzone tak samo: raz na klatkę, od ziemi pod każdą stopą (`tests/_farmer_motion.tscn -- shots=0 farmer=v1`).

| Ujęcie | v1 (m/s) | v2 z klipami UAL (m/s) |
|---|---|---|
| bieg z boku (start, bieg, hamowanie) | 0,56 | 0,67 |
| sprint z boku | 0,82 | 1,11 |
| bieg z przodu | 0,96 | 0,73 |
| zawrócenie | 0,70 | 1,36 |
| łuk (kamera się obraca) | 1,17 | 1,30 |
| bieg w bok | 0,78 | 0,88 |
| skok | 1,12 | 2,22 |
| dash | 2,28 | 1,65 |
| strzały w biegu | 1,16 | 1,13 |
| zbocze | 1,99 | 0,83 |
| brodzenie | 0,67 | 0,55 |
| obrót w miejscu | 0,13 | 0,04 |
| Idle | 0,00 | 0,00 |

- **Wniosek:** farmer v2 z klipami UAL trzyma ziemię lepiej tylko na zboczu, przy dashu, w brodzeniu i przy obrocie w miejscu. W zwykłym biegu jest podobnie jak w v1, a w sprincie, skoku i przy zawracaniu gorzej. Zysk v2 to wygląd ruchu, a nie ślizganie. Ślizganie w biegu mają poprawić własne klipy (niżej).
- Próbek jest mało (25–240 na ujęcie), więc różnice rzędu 0,1–0,2 m/s nic nie znaczą.
- **Strzał (poprawka 2026-12-11):** 2026-12-10 animacja strzału na farmerze v2 w ogóle nie grała. Filtr kości miał ścieżki `Rig/GeneralSkeleton:…`, a klipy `%GeneralSkeleton:…`, a test sprawdzał tylko długość listy. Teraz filtr bierze ścieżki z klipu, a test sprawdza, czy ręka się rusza. Doszły też:
  - poza `Pistol_Idle` między strzałami (`hold`), żeby ręce nie opadały przy każdym strzale;
  - celowanie tułowiem (`BodyLayers.aim`): klip strzału liczy się względem skręconej miednicy, więc w biegu w bok dłonie celowały 28° obok, teraz na wprost.

- **Czego nie da darmowy UAL:**
  - biegu w bok i do tyłu: przy celowaniu i biegu w bok nogi dalej biegną do przodu, a model się obraca;
  - kroków startu i zatrzymania z klipów (teraz robią je warstwy);
  - chodu szybszego niż 0,84 m/s.
  - **Decyzja autora (2026-12-11): własne klipy z Blendera.**

##### Własne klipy (szkic 2026-12-11 zaakceptowany, w grze od 2026-12-12)

- **Klipy (12):**
  - bieg 5 m/s w ośmiu kierunkach (`Run`, `Run_FL`, `Run_L`, `Run_BL`, `Run_B`, `Run_BR`, `Run_R`, `Run_FR`): ten sam cykl 0,67 s i ta sama faza, więc można je mieszać;
  - chód 1,5 m/s (`Walk`, UAL 0,84 m/s);
  - start biegu (`Run_Start`, 0,4 s: odbicie prawą nogą, pierwszy krok lewą, kończy się w fazie 0,3 biegu);
  - stop (`Run_Stop_L`, `Run_Stop_R`, 0,7 s: noga hamuje z przodu, ciało w tył, dostawienie drugiej nogi; lustrzane odbicia).
- **Jak powstają:** klip to przepis w kodzie (`tools/blender/farmer_clips.py`, generator `tools/blender/chars/anim.py`).
  - Stopa w podparciu jedzie po ziemi dokładnie z prędkością klipu: pięta, cała stopa, nasada palców.
  - Wymach idzie krzywą przez zadane punkty; biodra, tułów i ręce mają własne fale przesunięte w czasie.
  - Bieg w bok: miednica skręcona o 48° w stronę ruchu, nogi się krzyżują, tułów zostaje na wprost. Tyłem w bok miednica skręca się w drugą stronę.
  - Start i stop znają rozpędzanie farmera z gry (5 m/s, 12 /s), więc kroki są postawione na świecie, a nie na oko.
- **Podgląd:** `tests/_clip_sketch.tscn` → `art/source/sketches/farmer_clips_<run|walk|dirs|shoot|startstop>.gif`.
- **Ślizganie samych klipów** (nasada palców, bez IK gry):

| Ruch | dziś (UAL) | własny klip |
|---|---|---|
| bieg | 0,25 m/s, stopa na ziemi przez 32% cyklu | 0,11 m/s, 51% |
| bieg w lewo | 7,13 m/s (nogi biegną w przód, ciało w bok) | 0,19 m/s |
| bieg tyłem | jak wyżej | 0,29 m/s |
| chód 1,5 m/s | 0,19 m/s | 0,06 m/s |

**W grze (2026-12-12):**
- **Bieg, chód, start i stop to własne klipy.** Idle, sprint, skok, przewrót, jazda i strzał zostają z UAL.
- **Osiem kierunków tylko przy celowaniu**, bo wtedy model celowo nie patrzy tam, gdzie biegnie.
  - Kierunek względem przodu modelu miesza klipy (`CharacterVisual.spaces`, `AnimationNodeBlendSpace2D`), a długość kroku liczy się wzdłuż ruchu (`FootPlanter.stride_dir`).
  - Bez celowania model obraca się w stronę ruchu i gra bieg w przód. Mieszanie kierunków w czasie obrotu ślizgało stopami (zawrócenie 1,98 m/s).
- **Start:** tylko z biegu prosto przed siebie, po co najmniej 0,2 s stania, przy rozpędzaniu do 4–6,1 m/s i pełnej przyczepności (nie na lodzie, nie przy celowaniu).
  - Bieg wchodzi 0,1 s przed końcem startu, w odpowiadającej fazie. Przejście dopiero na końcu zatrzymywało nogi w ostatniej klatce, a ciało już biegło 5 m/s.
  - Start się przerywa, gdy ciało nie nadąża za klipem (wbiegnięcie w ścianę).
- **Stop:** z biegu w przód od 3 m/s po puszczeniu klawiszy. Lewa albo prawa wersja zależy od tego, która noga jest bliżej wysunięcia w przód.
- **Obrót przy małej prędkości** (poniżej 1,6 m/s, szybciej niż 3 rad/s, np. zawrócenie): stopy trzymają ziemię i robią kroki jak przy obrocie w miejscu.
- `-- clips=ual` przy starcie wraca do klipów kroku z UAL. Służy tylko do porównań A/B i znika w etapie 4d.

**Ślizganie w grze, A/B (UAL i własne klipy na farmerze v2, ten sam pomiar, 2026-12-12).**
- **Metoda:** `tests/_farmer_motion.tscn -- shots=0 clips=ual|own`. Mierzony jest punkt podeszwy, który dotyka ziemi (pięta albo nasada palców). Liczą się klatki, w których ten sam punkt jest nisko i nie rusza się w pionie.
- Bez tych dwóch warunków pomiar liczył przetaczanie stopy i stopę tuż nad ziemią jako ślizganie, a karał klipy z dłuższym podparciem.
- Liczby w m/s:

| Ujęcie | UAL | własne |
|---|---|---|
| bieg z boku (start, bieg, stop) | 0,46 | 0,25 |
| sprint z boku (sprint z UAL) | 0,73 | 0,63 |
| bieg z przodu | 0,25 | 0,25 |
| łuk | 0,78 | 0,65 |
| bieg w bok (bez celowania) | 0,49 | 0,53 |
| bieg w bok i tyłem z celowaniem | 2,62 | 0,75 |
| skok | 1,26 | 0,46 |
| dash | 0,53 | 0,38 |
| strzały w biegu | 0,83 | 0,62 |
| zawrócenie | 0,64 | 1,24 |
| zbocze | 0,35 | 0,64 |
| brodzenie | 0,29 | 0,35 |
| obrót w miejscu | 0,10 | 0,12 |

- **Pewne:** lepiej w biegu, w biegu z celowaniem, w skoku i w dashu; gorzej w zawróceniu.
- **Rozrzut pomiaru:** ten sam kod daje powtarzalne liczby, ale zależą od tego, co farmer robił w poprzednim ujęciu. Przy nagraniu wybranych ujęć bieg z przodu wyszedł 0,71 zamiast 0,25, więc różnice poniżej ok. 0,3 m/s nic nie znaczą.
- **Zawrócenie z pełnej prędkości:** model obraca się o 180°, gdy ciało już przyspiesza w drugą stronę, a własny bieg ma dłuższe podparcie niż UAL. Lekarstwem byłby klip skrętu z poślizgiem (pomysł do szkicu).
- **Zbocze:** pięta przy lądowaniu wchodzi ok. 2 cm w teren i jedzie ok. 2 m/s przez jedną klatkę (IK stóp nie nadąża za terenem). Do poprawy w FootPlanter.
- **Nagranie:** `art/source/sketches/farmer_motion_<run_side|run_front|strafe_aim|shoot_run|turn_back|wade_side>_own.gif`.

#### 4d. Porównanie i wymiana

- Nagranie porównawcze jak w etapie 2 (te same ujęcia, ślizganie stóp).
- **Gotowe, gdy:** autor akceptuje w ruchu w grze, testy gry zielone, budżet trzymany; stary model, stare animacje i wyjątek farmera v1 w walidatorze usunięte.

### Etap 5. Pierwszy obcy typ ciała do końca

- Typ wybrany w etapie 1. Zastępuje 1–2 obecne stwory o tej samej roli w grze: rozgrywka bez zmian, inny wygląd i ruch.
- Na kontrakcie: szkielet typu, gniazda, komponent postaci, walidator; dużą część ruchu liczy gra (IK nóg, sprężyste części).
- **Gotowe, gdy:** autor akceptuje w grze; stary model i kod animacji usunięte ze skryptu stwora.

### Etap 6. Generator pierwszego typu

- Z gotowego stwora wyciągamy parametry (proporcje), części z biblioteki i palety.
- Ziarno → wariant; pula np. 24 wariantów na gatunek, wersja generatora w nazwie pliku i w manifeście.
- Arkusz 8 wariantów do akceptacji. Pilnujemy „proceduralnej owsianki”: warianty różnią się sylwetką, nie tylko kolorem.
- **Gotowe, gdy:** jedno polecenie tworzy całą pulę, walidator zielony, różnorodność zaakceptowana.

### Etap 7. Drugi obcy typ ciała i wspólny kod

- Drugi przypadek pokazuje, co jest naprawdę wspólne; dopiero teraz wydzielamy wspólne części generatora i komponentu.
- **Gotowe, gdy:** nowy stwór drugiego typu to głównie parametry i części, a nie nowy kod.

### Etap 8. Wymiana reszty i kolejne typy

- Stare stwory po jednym: nowy obok starego, przełącznik, zrzuty z gry, akceptacja, usunięcie starego. Najpierw najbardziej ziemskie i najsłabsze.
- Ludki i NPC (Sporekin, plemiona) na szkielecie dwunożnym farmera.
- Bossowie dalej ręcznie, na kontrakcie.
- Nowe typy ciała tylko wtedy, gdy biom ich potrzebuje.

## Gotowe części z sieci (przegląd 2026-11-30)

Licencje sprawdzone na stronach źródeł, chyba że zaznaczono inaczej. Nic jeszcze nie jest pobrane.

**Do wzięcia:**

| Co | Licencja | Co daje | Do czego u nas |
|---|---|---|---|
| [Quaternius Universal Animation Library](https://quaternius.com/packs/universalanimationlibrary.html) (UAL 1) | CC0 („Free to use in personal, educational and commercial projects”) | 120+ animacji na jednym szkielecie humanoida: ruch w 8 kierunkach, jog, sprint, czołganie, pływanie, siadanie, emocje; wersje z ruchem korzenia i bez; FBX, GLB, .blend. Za darmo 45 animacji, pełny zestaw za ok. 10 USD, z plikiem .blend za ok. 15 USD | bieg w bok i do tyłu zamiast obracania modelu, chód, ruszanie z lewej nogi; podstawa animacji farmera i ludków |
| [Quaternius Universal Animation Library 2](https://quaternius.com/packs/universalanimationlibrary2.html) | CC0 | 130+ animacji na tym samym szkielecie: walka, parkour, **farming, wędkowanie**, ruch zombie; za darmo ok. 70% | czynności na farmie (sadzenie, podlewanie), NPC |
| [Godot: retargeting szkieletów](https://docs.godotengine.org/en/4.7/tutorials/assets_pipeline/retargeting_3d_skeletons.html) (w silniku) | MIT (silnik) | `SkeletonProfileHumanoid` i `BoneMap`: animacje humanoida z dowolnego źródła przenoszone na nasz szkielet przy imporcie | wspólny zestaw animacji dla farmera i ludków |
| [100STYLE](https://www.ianxmason.com/100style/) (Ian Mason) | CC BY 4.0, wymaga podpisu, np. „The 100STYLE Dataset - Ian Mason” | motion capture 100 stylów chodzenia: chód i bieg do przodu i do tyłu, kroki w bok, idle i przejścia; BVH, 60 kl./s, szkielet 28 kości | przejścia (start, hamowanie, zawrócenie) i style chodu dla różnych NPC; wymaga obróbki |
| [MPFB 2](https://github.com/makehumancommunity/mpfb2) (MakeHuman w Blenderze) | kod GPL, wygenerowane postacie CC0 | ludzkie ciało z czystą siatką do zginania i szkieletem, proporcje suwakami | baza anatomii i siatki pod nowego farmera (lekarstwo na „kiełbaski”), potem stylizacja |
| [Godot Motion Matching](https://godotengine.org/asset-library/asset/3822) | MIT | eksperymentalny motion matching dla Godota 4.4+ | na później; dziś za wcześnie (autor pisze, że wciąż w budowie) |

**Nie bierzemy:**
- Zbiory **tylko do niekomercyjnego użytku**, czyli wykluczone, jeśli gra kiedyś trafi do sprzedaży: [Bandai Namco Research Motiondataset](https://github.com/BandaiNamcoResearchInc/Bandai-Namco-Research-Motiondataset) (CC BY-NC 4.0), [Ubisoft LaFAN1](https://github.com/ubisoft/ubisoft-laforge-animation-dataset) (CC BY-NC-ND 4.0), AMASS.
- **Mixamo:** za darmo i bez opłat w grach, ale to nie open source, a surowych plików nie wolno rozpowszechniać. Kłopot, gdyby repozytorium było publiczne.
- **CMU Motion Capture:** licencji nie udało się sprawdzić u źródła (błąd certyfikatu strony), a źródła wtórne są sprzeczne. Do sprawdzenia, jeśli będzie potrzebne.
- **Gotowe paczki stworów** ([Quaternius Ultimate Monsters](https://quaternius.itch.io/lowpoly-animated-monsters), [Kenney Animated Characters](https://kenney.nl/assets/animated-characters-1), oba CC0): niska szczegółowość i ziemskie potwory, sprzeczne z zasadami wyglądu v2. Co najwyżej podgląd, jak zbudowano ich szkielety.
- Narzędzia Blendera do konwersji szkieletów ([Retarget](https://extensions.blender.org/add-ons/retarget/), fork Expy Kit): licencji nie udało się pobrać; to tylko narzędzie, na nasze pliki nie wpływa.

**Wniosek dla planu:** szkielet farmera w etapie 3 nazywamy i ustawiamy zgodnie z `SkeletonProfileHumanoid` Godota (poza T, przód +Z). Wtedy animacje z UAL i innych źródeł CC0 przechodzą na farmera i ludki automatycznie. Każdy pobrany zasób trafia do spisu licencji (jak `audio/LICENSES.md`), z autorem, adresem i datą.

## Etap 0: wyniki (2026-11-29)

Arkusze (w `art/source/sketches/`):
- **Line-up skali:** `chars_0_lineup_meadow.png`, `_forest`, `_marsh`, `_bosses`. Postacie zbudowane klasami z gry, czyli w tych samych skalach i z tymi samymi doczepianymi częściami co w grze. Rzut prostokątny, linie co 0,5 m, farmer na początku każdego rzędu.
- **Sylwetki:** `chars_1_silhouette_*.png`.
- **Kamera gry:** `chars_2_<marsh|forest>_<day|night>_<5|15|30>m.png`. Odległość liczona od farmera, kamera 4,5 m za nim, 1920 × 1080. Bagno: Puffer Frog, Razorwing, Stilt Shoebill, Bog Basilisk. Las: Spore Tick, Sporebat, Rotling, Sporekin, Rot Thornback.

Skrypty: `tests/_char_shots.tscn` (arkusze, zrzuty i spis) i `tests/_char_bench.tscn` (pomiar).

### Spis postaci

| Postać | Wys. m | Dł. m | Trójkąty | Materiały | Kości |
|---|---|---|---|---|---|
| Farmer | 1,95 | 0,65 | 32 400 | 18 | 20 |
| Thornback | 1,35 | 2,81 | 6 700 | 5 | 14 |
| Muncher | 0,76 | 0,78 | 2 000 | 5 | – |
| Pollenbug | 0,56 | 0,82 | 1 700 | 4 | – |
| Lumimoth | 0,27 | 0,77 | 1 800 | 4 | – |
| Drifter | 2,36 | 1,00 | 2 100 | 3 | – |
| Sporekin (handlarz / zwykły) | 1,75 / 1,72 | 0,9 | 7 400 / 7 100 | 12 / 9 | – |
| Rot Thornback | 1,56 | 3,24 | 14 700 | 8 | 14 |
| Rotling | 1,33 | 1,22 | 4 700 | 8 | – |
| Spore Tick | 0,57 | 0,91 | 5 500 | 3 | – |
| Sporebat | 0,40 | 0,51 | 2 600 | 3 | – |
| Lantern Moth | 0,19 | 0,54 | 1 800 | 4 | – |
| Puffling | 1,34 | 1,91 | 4 700 | 6 | – |
| Stilt Shoebill | 3,12 | 1,83 | 3 400 | 4 | – |
| Bog Basilisk | 2,78 | 5,90 | 7 500 | 5 | – |
| Puffer Frog | 0,57 | 0,91 | 3 100 | 3 | – |
| Razorwing | 0,50 | 1,86 | 2 700 | 3 | – |
| Leech | ok. 0,12 | 0,59 | 700 | 1 | – |
| Rot Shepherd (boss) | 3,72 | 1,97 | 15 800 | 6 | – |
| Bonepicker (boss; w locie rozpiętość 10,3 m) | 3,21 | 2,85 | 8 400 | 5 | – |
| Hammer Cap | 4,95 | 4,60 | 2 700 | 3 | – |
| The Puffking (boss) | 6,31 | 7,69 | 9 500 | 6 | – |
| Bogmaw Elder (boss) | 3,01 | 11,45 | 27 900 | 7 | – |

### Co widać

1. **Skala.** Na 17 zwykłych postaci 8 ma do 0,6 m. W kadrze z gry drobne giną: Puffer Frog we mgle bagna jest niewidoczny już z 15 m, a Razorwing z 30 m to dwa świecące punkty. Sporekiny mają 1,7 m, prawie tyle co farmer z kapeluszem (1,95 m), choć w opisie to „krępe ludki”.
2. **Sylwetki.** Mocne: farmer (bańka i kapelusz), Thornback i Basilisk (kolce, grzebień), Shoebill (szczudła i dziób), Drifter, Bonepicker, Rot Shepherd (kapelusz i kostur), Hammer Cap. Słabe:
   - Muncher, Rotling, Puffling i Puffer Frog to ta sama sylwetka: koło.
   - Puffling to bezkształtny wielokąt, z daleka wygląda jak kamień.
   - Rot Thornback ma sylwetkę zwykłego Thornbacka z naroślami.
   - Drobne latacze (Sporebat, Lumimoth, Lantern Moth, Razorwing) widziane z ukosa to płaskie smugi.
   - Handlarza od zwykłego Sporekina odróżnia tylko lampion.
3. **Jakość z trzech epok.**
   - Łąka (12.11): gładkie, pastelowe, bez detalu (Thornback liliowy, Muncher prawie biały).
   - Las: duże, kanciaste ścianki (Puffking, Puffling, głowy Sporekinów, trzon Hammer Capa) i płaskie poncho.
   - Bagno: lepsze ciała, ale nogi Basiliska i Shoebilla to proste pręty, bez stawów i mięśni.
   - Poprzeczkę wyznaczają Bonepicker (pióra ułożone jak dachówki) i Bogmaw (płyty, zęby, oczy): kilka warstw detalu i wzór w kolorze wierzchołków.
4. **Oczy.** Każdy stwór ma inną konwencję: kreskówkowe z błyskiem u Sporekinów, świecące szparki u Puffkinga, żółte pierścienie u Basiliska, turkusowe fasetki u Razorwinga, a u Thornbacka, Munchera i Shoebilla oczu prawie nie widać. Nocą i we mgle widać właśnie oczy i świecące akcenty: z 15 m nocą Basiliska i Razorwinga rozpoznajesz po oczach, Shoebilla i żaby nie widać wcale.
5. **Kolor a tło.** Stwory bagna są ciemnozielone i szare i giną we mgle. Stwory lasu są fioletowo-brązowe na fioletowym tle, więc w dzień pod kapeluszami kontrast jest słaby, a nocą czyta się tylko świecenie. Farmer nocą w lesie to czarna sylwetka ze świecącym plecakiem.
6. **Ruch (z kodu, na zrzutach nie widać).** Szkielet mają tylko farmer i Thornback (z nim Rot Thornback). Reszta przesuwa części albo kołysze się cała.

### Pomiar budżetu

GTX 1050, 1920 × 1080, bagno przy lądowisku, kopie Thornbacka (6,7 tys. trójkątów, 5 materiałów, 14 kości, animacja Walk) 6–40 m przed farmerem:

| Stwory w kadrze | GPU ms | CPU (rysowanie) ms | Trójkąty w klatce | Wywołania rysowania |
|---|---|---|---|---|
| 0 | 16,8 | 1,6 | 1494 tys. | 371 |
| 10 | 16,9 | 2,0 | 1512 tys. | 471 |
| 30 | 16,8 | 2,4 | 1560 tys. | 671 |
| 60 | 17,4 | 3,3 | 1627 tys. | 972 |
| 100 | 17,8 | 3,8 | 1706 tys. | 1371 |
| 100, animacje stoją | 17,5 | 3,7 | 1706 tys. | 1371 |
| 100, bez cieni stworów | 17,6 | 3,4 | 1600 tys. | 871 |
| 100, ta sama siatka bez szkieletu | 17,3 | 1,9 | 1706 tys. | 412 |

- **GPU nie jest problemem.** 100 animowanych stworów to ok. +1 ms. Godot sam upraszcza odległe siatki: średnio ok. 2,1 tys. trójkątów na stwora zamiast 6,7 tys. Klatkę bagna ogranicza otoczenie (ok. 16,8 ms GPU).
- **Liczą się wywołania rysowania.** Stwór ze szkieletem kosztuje 2 wywołania na każdy materiał (kolor i cień), czyli ok. 0,023 ms CPU przy 5 materiałach. Te same siatki bez szkieletu Godot łączy w jedno wywołanie (100 sztuk: +41 wywołań), ze szkieletem nie potrafi.
- **Animacja i skinning przy 14 kościach mieszczą się w szumie pomiaru.**
- **Wniosek:** budżet postaci liczymy przede wszystkim w materiałach, a nie w trójkątach. Farmer ma 18 materiałów (36 wywołań), najwięcej w grze.

### Zasady wyglądu

Obowiązują zasady v2 (etap 1, wyżej) i [Styl_graficzny.md](Styl_graficzny.md).

Do decyzji później: wzrost ludków (Sporekin 1,7 m czy krępy, ok. 1,1–1,3 m; przy etapie 8).

## Kontrakt postaci

Przeniesiony do osobnego dokumentu: [Postacie_kontrakt.md](Postacie_kontrakt.md) (wersja 1, 2026-12-06). Zmiany względem zarysu z etapu 0:
- nazwy kości z profilu humanoida zamiast nazw farmera (powód: test UAL),
- budżet farmera to 40 tys. trójkątów, 8 materiałów i 80 kości,
- pliki w `art/models/chars/<klasa budżetu>/` (`creature`, `npc`, `farmer`, `boss`), żeby walidator wiedział, który budżet sprawdzić,
- latacze też mają początek układu na ziemi (pod ciałem), żeby gra stawiała każdy model tak samo.

## Decyzje do podjęcia

1. Kierunek obcości i pierwszy obcy typ ciała: po szkicach z etapu 1.
2. ~~Wariant sylwetki farmera i lista poprawek ruchu: po etapie 2.~~ Rozstrzygnięte 2026-12-06: proporcje A (krępy), lista poprawek ruchu bez uwag.
3. Stare stwory: propozycja: wymiana wszystkich ziemskich po kolei od etapu 5, najpierw najbardziej ziemskie i najsłabsze.
4. Blender na żywo przy szkicach: podgląd (`look`) wymaga aktualizacji dodatku MCP (`uvx mcp-for-blender install-addon`, potem włączyć dodatek w Blenderze i Start MCP Server). Bez tego wszystko działa z linii poleceń, tylko wolniej się iteruje.
