# Z branży: jak to robią studia

Ściągawka z ciekawostek o tym, jak powstają gry, zebranych przy przebudowie grafiki AstroFarmera
na generatory z ziarna (listopad 2026: drzewa, ziarna świata, skały, detale lasu i bagien,
Shelfcapy, jaskinie, góry tła, ekran i czas wczytywania). Przy każdym punkcie, gdzie się dało, jest odniesienie do naszego projektu.

## 1. Produkcja i organizacja pracy

- **Najpierw szara makieta, potem grafika.** Poziom buduje się z szarych brył (grey box, blockout)
  i sprawdza, czy rozgrywka działa. Ładna grafika przychodzi dopiero potem.
- **Vertical slice.** Jeden kawałek gry robi się w finalnej jakości i to on wyznacza poziom dla
  całej reszty.
- **Szkic → akceptacja → produkcja.** Poprawka na szkicu kosztuje minuty, po modelowaniu dni.
  Dlatego studia pilnują tej bramki (u nas: każda nowa widoczna rzecz najpierw jako szkic).
- **Porównanie obok siebie przed podmianą.** Nowy zasób stawia się obok starego, w tym samym
  świetle (side-by-side review, turntable comparison). Zwykle zatwierdza go dyrektor artystyczny,
  zanim zasób wymieni się w całej grze. U nas: tryby `-- details` i `-- rest` w `tests/tree_lab.tscn`.
- **Lookdev w neutralnym laboratorium.** Obiekt ogląda się na obrotnicy, w dzień i w nocy, zanim
  trafi do gry. Tym jest nasz `tree_lab`.
- **Abstrakcja przy drugim przypadku, nie przy pierwszym.** Wspólny framework buduje się dopiero
  przy drugim generatorze. Przy jednym łatwo zrobić szkielet, który nie pasuje do reszty
  (u nas `ProcGen` powstał przy skałach i grzybach, nie przy pierwszych drzewach).
- **Kolizja oddzielona od wyglądu.** W platformówkach chodliwe powierzchnie ustala się na szarych
  bryłach, a grafikę zakłada się na nie bez ich przesuwania. Dlatego nowe Shelfcapy nie zepsuły
  wspinania.
- **Budżety.** Każda scena ma limit trójkątów, wywołań rysowania i milisekund na klatkę. Artysta
  wie z góry, że drzewo może mieć np. 8 tys. trójkątów z bliska i 300 z daleka. Mierzy się to na
  najsłabszym docelowym sprzęcie (u nas GTX 1050, `tests/_tree_timing.gd`).
- **Kształt w laboratorium, nastrój w kadrze z gry.** Art review rozdziela te dwie oceny: sylwetkę
  ocenia się w neutralnym świetle i rzadkiej mgle, a to, jak obiekt siedzi w scenie, dopiero
  w prawdziwym kadrze z gry (u nas `tree_lab -- mountains`: arkusze gatunków i panorama z bazy).
- **Dzień integracji.** Kiedy kilka strumieni pracy kończy się naraz, wszystko ląduje na jednym
  buildzie, leci pełny zestaw testów i dopiero wtedy jest zielone światło. Każdy strumień testował
  swój kawałek, a dopiero wspólny przebieg pokazuje, czy nie weszły sobie w drogę.

## 2. Proceduralność

- **Ziarna przez haszowanie, nie jeden wspólny generator liczb.** W No Man's Sky każdy obiekt
  dostaje ziarno wyliczone z ziarna świata i swojej pozycji, więc nowy gatunek nie zmienia układu
  planety. Tak samo działają mapy w Minecrafcie. U nas: `Seeds.derive()`.
- **Generowanie przy tworzeniu gry, a nie w trakcie.** Przy Horizon Zero Dawn rośliny rozmieszczają
  reguły, ale wynik jest zapisany albo liczony na karcie graficznej, żeby gra się nie zacinała.
- **Biblioteka wariantów, proceduralne rozmieszczenie.** Duże gry rzadko generują kształty
  „na żywo”. Gotowa pula wariantów plus losowy obrót, skala i kolor sprawiają, że gracz nie widzi
  powtórzeń (u nas pula 24 wariantów na gatunek, wspólna dla wszystkich światów).
- **„Proceduralna owsianka”.** Określenie Kate Compton: generator potrafi dać 10 000 misek owsianki,
  każdą inną, a wszystkie takie same. Różnorodność muszą nieść wyraźne różnice (gatunki,
  sylwetki), nie sam szum.
- **Najpierw kształt, potem struktura.** W algorytmie kolonizacji przestrzeni najpierw ustala się
  kształt korony, a gałęzie same do niego dorastają. Sylwetka jest pod kontrolą, a każde ziarno
  daje inną.
- **Proceduralność do reżyserowania.** Generator daje bazę, a artysta może coś przypiąć ręcznie
  (u nas `GenProp` działa i w rozsiewach, i w obiektach postawionych ręcznie).
- **Narzędzia studiów.** Do drzew często SpeedTree, do terenu i rozmieszczania Houdini
  (np. Ghost Recon Wildlands). Własny generator opłaca się, gdy styl jest nietypowy.
- **Testy ze stałym ziarnem i przebieg po tysiącach ziaren.** W Spelunky generator musi
  gwarantować przejście poziomu dla każdego ziarna, a nie tylko dla większości. Ziarna, które coś
  psują, trafiają na stałą listę regresji (u nas `tests/test_marsh_seeds.tscn`).
- **Ziarno pomaga w błędach.** Zgłoszenie z ziarnem świata pozwala odtworzyć dokładnie tę mapę
  (u nas `GameState.new_game(ziarno)`).
- **Zasady stałe, miejsca losowe.** Spelunky i Risk of Rain 2 losują teren według stałych reguł,
  a Hades ma ręcznie zrobione komnaty i losuje tylko ich kolejność. Mapa, do której gracz wraca,
  jest zwykle ręczna, żeby było jak w domu (u nas baza i łąka ręczne w środku, las i bagno w całości
  z ziarna, ale zawsze z kanionem, polaną, Kurhanem i areną).
- **Kompozycja z reguł, nie rozsypka.** Horyzont losuje się w ramach: dwa pasma z przerwami, przez
  które widać dalsze, i punkty orientacyjne w wyraźnie różnych kierunkach. Każdy świat ma inny
  widok, ale zawsze czytelny (u nas `MountainRange`).
- **Średnia z wielu światów, nie jeden przypadek.** Ustawienia generatora wybiera się po średniej
  z kilkudziesięciu ziaren. Pojedynczy świat potrafi zawyżyć zysk prawie dwukrotnie (przerzedzenie
  gór na bagnie: −63% w jednym świecie, −35% średnio).

## 3. Tech art i shadery

- **Liście jako karty.** Setki płaszczyzn z kształtem wyciętym przez przezroczystość to standard
  roślinności (tak robi SpeedTree).
- **Normalne wygięte na zewnątrz korony.** Korona cieniuje się wtedy miękko, jak jedna bryła,
  a nie jak kupa papierków.
- **Wiatr jak w Crysisie.** Są dwa ruchy: wolne gięcie całego drzewa, mocniejsze im wyżej,
  i szybkie drżenie liści z fazą zapisaną w wierzchołkach.
- **Ruch z danych zapisanych w siatce.** Wiatr, falowanie, flagi, sznury i wahadła liczy karta
  graficzna z kanałów siatki (kolor wierzchołka, drugi kanał UV), bez fizyki na procesorze
  (u nas lampiony: `art/materials/flora_pod.gdshader`).
- **Kształty liczone matematycznie zamiast tekstur.** Są ostre z każdej odległości i nie zajmują
  pamięci karty (u nas liście, kora, warstwy skał, blaszki grzybów).
- **Kolor w wierzchołkach.** Gry na PS2 i GameCube cieniowały całe poziomy samymi kolorami
  wierzchołków. Dziś kanały wierzchołków niosą maski: wilgoć, mech, glony, siłę wiatru.
- **Proceduralne i ręczne razem.** Teren, skały i roślinność dostają kafelkowe materiały mieszane
  maskami (trim sheets, shadery warstwowe), a postaci i kluczowe obiekty unikalne, malowane
  tekstury. Tak jest zbudowana większość świata w The Last of Us Part II i Horizon.
- **Udawane światło.** Część oświetlenia „maluje się” emisją w shaderze, bo każda dynamiczna
  lampa kosztuje GPU (u nas blask lampionów na pniu drzewa-latarni).
- **Własna mgła dla tła.** Mgłę silnika stroi się pod pierwszy plan. Góry na horyzoncie liczą ją
  same w shaderze, a nocą rzadszą, bo czarna nocna mgła zjadłaby ich świecenie 300 m dalej
  (u nas wyjście `FOG` w `art/materials/mountain.gdshader`).
- **Karty mgły.** Mgłę przy ziemi, dym i chmury robi się z czworokątów obróconych do kamery,
  z miękką maską i zanikaniem przy przecięciu z terenem (soft particles). Wstęga z geometrii zawsze
  zdradza się pionowymi krawędziami na bokach (u nas `mountain_mist.gdshader`).
- **Wypukłość bez tekstur normalnych.** Na powierzchniach proceduralnych bez UV rzeźbę liczy się
  z pochodnych ekranowych (metoda Mikkelsena, „bump mapping unparametrized surfaces”).
- **Warstwy po wysokości świata.** Pasy skał liczone od wysokości świata, a nie modelu, zgadzają się
  na sąsiednich górach jak prawdziwe warstwy geologiczne.
- **Wygaszanie drobnego wzoru z odległością.** Proceduralny wzór o kilku pikselach na okres migocze
  na horyzoncie. Shader mierzy, ile metrów przypada na piksel (`fwidth`), i z daleka zostawia same
  szerokie pasy.
- **Schodkowany szum.** Zaokrąglenie przesunięcia do stopni daje płaskie ścianki i krawędzie,
  czyli „ciosaną” skałę zamiast gumowej (u nas łuki i pierścienie skalne).

## 4. Zasoby i kontrakty danych

- **Asset spec.** Stałe nazwy materiałów, osie, punkt zaczepienia i znaczenie kanałów. Shader nie
  wie, czy siatka przyszła z Blendera, Houdiniego czy z kodu, i nie musi wiedzieć (u nas
  `DetailGen` trzyma konwencję modeli z Blendera, więc shadery lasu i bagien działają bez zmian).
- **Kontrakt w testach, nie tylko w dokumentacji.** Automatyczna walidacja zasobów sprawdza zakres
  kolorów, skalę, oś „do góry” i nazwy materiałów. Nasz błąd z kolorem liniowym (za jasne detale)
  to klasyczny przypadek, który taki skrypt łapie.
- **Wymiary są częścią animacji.** Gdy zasób zmieni skalę, efekty liczone w metrach (wiatr,
  zwisanie, kolizje, LOD) przestają pasować. Parametry ruchu trzyma się więc przy materiale
  (u nas `MarshProps.MOTION`), a skalę pilnuje specyfikacja.

## 5. Optymalizacja

- **Flyweight.** Tysiące obiektów dzielą jedną siatkę i jeden materiał, a każdy egzemplarz ma tylko
  własną pozycję, obrót i skalę.
- **Instancing (MultiMesh).** Zamiast tysięcy węzłów jest jedno wywołanie rysowania na kawałek mapy
  albo na wariant.
- **LOD według tego, co widać.** Z daleka najpierw znika to, co zasłonięte (konary pod igłami
  spiralnej sosny), dopiero potem upraszcza się resztę.
- **Pamięć podręczna z kluczem i wersją.** Działa jak Derived Data Cache w Unrealu: zmiana
  generatora oznacza podbicie wersji, a stare dane same wypadają (u nas `user://gen_cache`
  i `VERSION` w generatorach).
- **Tło jako osobna pozycja w budżecie.** Góry horyzontu mają sztywny limit trójkątów, jeden poziom
  szczegółów i zero cieni, bo zajmują dużo ekranu, a nie wolno im kosztować tyle, co pierwszy plan
  (u nas pasmo ok. 145 tys. trójkątów, 26 ms z dysku).
- **Zasłonięte piksele są tanie.** Karta najpierw rysuje samą głębię (Godot Forward+ zawsze), więc
  góry schowane za bliższym pasmem prawie nic nie kosztują. Liczy się, ile ekranu zajmują widoczne
  obiekty, a nie ile ich jest w scenie.
- **Zmierz wąskie gardło, zanim przepiszesz.** U nas przepisanie trawy na gotowy bufor MultiMesh nic
  nie dało, bo czas zjadało 1,4 mln losowań, a nie wywołania silnika. W dużych grach trawę liczy
  karta graficzna (Ghost of Tsushima generuje źdźbła w compute shaderze).

## 6. Jakość, kompozycja i styl

- **Automatyczne zrzuty ekranu w CI** z pomiarem klatek wyłapują regresje i ciche błędy, zanim
  zobaczy je gracz (u nas `tests/_tree_shots.tscn`).
- **„Weenie”.** Projektanci Disneylandu nazywali tak widoczny z daleka obiekt, który przyciąga
  ludzi, jak zamek na końcu alei. W grach charakterystyczny szczyt albo wieża prowadzi gracza bez
  strzałek.
- **Perspektywa powietrzna.** Im dalej, tym mniejszy kontrast i kolor bliższy mgle. Warstwy pasm
  sprawiają, że nawet tani model wygląda na ogromny.
- **Siatka czy skybox.** Dalekie góry często maluje się na niebie. Przy cyklu dnia i nocy,
  świeceniu i ruchu lepsza jest prawdziwa geometria.
- **Postać oddzielona od tła.** Bohatera i wrogów czyta się po jasnej krawędzi i różnicy jasności, a tło
  zostaje spokojniejsze. U nas bez konturów: robi to światło zza rzeczy (`Styl_graficzny.md`).
- **„Weenie” w praktyce.** Punkty orientacyjne stawia się w wyraźnie różnych kierunkach i daje im
  własny język: u nas łuk, pierścień i świderek, a nocą „brama świeci od środka”.
- **Testy niestabilne (flaky).** Test, który pada co trzeci raz, oznacza się i naprawia, a nie
  ignoruje. Pomaga stały krok czasu (`--fixed-fps 60` w Godocie) i kasowanie stanu ruchu przy
  teleporcie (Unreal ma do tego osobny tryb, który zeruje prędkość fizyki).

## 7. Wczytywanie i zależności

- **Twarde odwołania (hard references).** Jedno rzutowanie na klasę bossa we wspólnym skrypcie
  wczytuje bossa razem z modelami. W Unrealu pilnuje tego Size Map i Reference Viewer, a odwołania
  zamienia się na interfejsy albo tagi (w Godocie grupy). U nas `tools/gd_deps.py`: łąka kompiluje
  63 skrypty zamiast 75, pierwsza wyprawa o ok. 0,5 s szybciej.
- **Wczytanie przy użyciu zamiast `preload`.** Stała z `preload` wczytuje zasób razem ze skryptem,
  więc wspólna klasa znajdziek ciągnęła modele wszystkich biomów. Modele treści ładuje się przy
  pierwszym użyciu, a `preload` zostawia dla tego, co potrzebne zawsze.
- **Koszt jednorazowy i koszt każdej wizyty.** Pierwsza kompilacja skryptów i pierwsze wczytanie
  modeli płaci się raz na sesję, a budowę świata przy każdym wejściu. To dwa różne problemy z innymi
  lekarstwami (u nas łąka: 5,8 s za pierwszym razem, ok. 3,6 s za drugim).
- **Mierz po kawałkach.** Łączny czas wczytania skacze o sekundę między uruchomieniami, zależnie od
  kompilacji shaderów. Rozbicie na pliki, budowę i pierwsze klatki pokazuje, kto naprawdę zawinił
  (u nas `tests/_load_profile.tscn`).
- **Wczytywanie w kawałkach (time-sliced loading).** Konsole z jednym rdzeniem ładowały poziomy po
  kawałku między klatkami. Wiele silników nadal tak robi dla zasobów, których nie wolno dotykać
  z innego wątku (u nas `LevelLoader`, bo wczytywanie w wątku wywraca Godota 4.7.2).
- **Animacja „na dwójkach” podczas ładowania.** Pixel art i tak animuje się co 2–3 klatki ekranu,
  więc ekranowi wczytywania wystarczy ok. 10 klatek na sekundę, a budowa poziomu dostaje więcej
  czasu procesora.
- **Regresje czasu wczytywania łapie automat.** Pomiar wczytania kluczowych poziomów idzie po każdej
  zmianie, a skok o kilkaset milisekund blokuje wpuszczenie zmiany, dopóki ktoś go nie wyjaśni.

## 8. Postacie i stworzenia

Zebrane przy planie postaci ([Postacie_plan.md](Postacie_plan.md), 2026-11-29).

- **Najpierw postać wzorcowa, potem narzędzie.** Studia robią jedną postać do końca (hero asset):
  model, szkielet, animacje, zachowanie w grze, pomiar. Narzędzia i warianty wyciąga się z niej,
  bo dopiero wtedy wiadomo, co ma się różnić. Narzędzie zrobione przed wzorcem zwykle idzie do przeróbki.
- **Reguła trzech.** Kod kopiuje się raz, a przy trzecim powtórzeniu wydziela się wspólną część
  (Don Roberts, spopularyzował Martin Fowler w „Refactoring”). U nas: wspólny kod postaci dopiero przy
  drugim typie ciała.
- **Biblia postaci i arkusz modelu.** Przed produkcją powstają zasady wyglądu (proporcje, język
  kształtów, paleta) i model sheet: postać z przodu, z boku i z tyłu oraz arkusz min.
- **Line-up skali.** Wszystkie postacie stoją w rzędzie obok bohatera. Od razu widać, że coś jest za
  duże, za małe albo za podobne do sąsiada.
- **Test sylwetki.** Postać musi być rozpoznawalna jako czarny cień. Klasy w Team Fortress 2
  projektowano tak, żeby każdą poznać po sylwetce z daleka. U nas to podwójnie ważne w mgle bagna i nocą.
- **Język kształtów.** Koło czyta się jako przyjazne, trójkąt jako groźny, kwadrat jako ciężki
  i stabilny. Projektanci łączą je świadomie: miły stwór z jednym ostrym akcentem jest „trochę
  strasznie, trochę uroczo”.
- **Ocena z odległości gry.** Postać ogląda się z kamery gry z kilku odległości, nie tylko na
  zbliżeniu. Detal, którego z 15 m nie widać, kosztuje i nic nie daje.
- **Manekin.** Rozgrywkę buduje się na szarej postaci z docelowym szkieletem, zanim powstanie ładny
  model. Manekin w Unrealu to standardowy szkielet: animacje ze sklepu Epic są robione pod niego,
  więc pasują do tysięcy postaci.
- **Jeden szkielet, wiele ciał.** W Skyrimie wszystkie humanoidalne rasy dzielą szkielet i animacje,
  a zbroje są przypięte do tych samych kości. Nowy strój nie potrzebuje nowych animacji.
- **Przenoszenie ruchu na dowolne ciało.** Spore animował stworzenia z edytora, których nikt
  wcześniej nie widział: animacje opisywały role (stopa, dłoń, pysk), a gra dopasowywała je w locie
  (wykład Chrisa Heckera i zespołu, SIGGRAPH 2008).
- **Części na wspólnych szkieletach.** W No Man's Sky stworzenia składają się z kilku bazowych
  szkieletów na typ ciała i wymienianych na nich części w różnych proporcjach. Różnorodność dają
  części i sylwetki, a animacje są wspólne dla szkieletu.
- **Animacja w całości proceduralna.** W Rain World stworzenia nie mają nagranych animacji: ruch to
  fizyka i IK. Dlatego zachowują się żywo i nieprzewidywalnie, ale wymaga to dużo strojenia.
- **Warstwy ruchu.** Podstawowy klip (chód) plus warstwy addytywne (oddech, reakcja na trafienie)
  i warstwa proceduralna (stopy na terenie, patrzenie, sprężyste uszy i ogony). Mało klipów, dużo życia.
- **Animacja w miejscu.** Klip nie przesuwa postaci, przesuwa ją gra, a prędkość odtwarzania
  dopasowuje się do prędkości ruchu, żeby stopy się nie ślizgały (u nas bieg farmera z `player.gd`).
- **Rzadsza aktualizacja z daleka.** Unreal ma Update Rate Optimizations: odległe i niewidoczne
  postacie liczą animację rzadziej niż co klatkę. Przy stadach i wioskach to łatwy zysk procesora.
- **Specyfikacja i walidator przy podwykonawcach.** Studia, które zlecają modele na zewnątrz, wysyłają
  specyfikację (skala, nazwy, budżety, szkielet), a przy przyjęciu automat sprawdza każdy plik. U nas
  każda nowa sesja z Claude jest jak nowy podwykonawca, więc kontrakt postaci trzyma spójność.
- **Wymiana po kawałku.** Wzorzec „strangler fig” (Martin Fowler): nowy system rośnie obok starego
  i przejmuje go część po części, a stary znika dopiero, gdy nic go nie używa. U nas: nowy model obok
  starego, porównanie, akceptacja, usunięcie starego.
- **Zamrożone wersje narzędzi.** Projekt trzyma jedną wersję silnika i programów do grafiki od
  początku do końca etapu. Aktualizacja w trakcie to osobne, zaplanowane zadanie, bo eksportery
  i formaty plików zmieniają się po cichu.
- **Koszt postaci to wywołania rysowania, nie trójkąty.** Każdy materiał to osobne wywołanie, a z cieniem
  dwa. Postaci ze szkieletem silnik nie połączy w jedno wywołanie, statyczne kopie tej samej siatki tak
  (instancing). Dlatego studia łączą materiały postaci w jeden albo dwa atlasy. U nas pomiar w etapie 0:
  100 animowanych stworów to tylko +1 ms GPU, ale +1000 wywołań; farmer ma 18 materiałów.
- **Spis zasobów (asset census).** Przed planowaniem budżetów studia robią tabelę wszystkiego, co już jest:
  wymiary, trójkąty, materiały, kości. Plan zaczyna się od faktów, nie od życzeń (u nas `tests/_char_shots.tscn`
  wypisuje spis postaci przy arkuszach).
- **Komponent wyglądu oddzielony od gameplayu.** Kod rozgrywki nie dotyka kości ani klipów: mówi
  komponentowi wyglądu „biegnę z prędkością 6 m/s” albo „strzał”, a ten wybiera animacje. Model można
  wtedy wymienić bez ruszania gameplayu (w Unreal to podział na Character i Animation Blueprint).
  U nas `CharacterVisual`, a farmer to jego wersja `PlayerAnimator`.
- **Nazwy kości ze standardu, nie własne.** Studia trzymają jeden standard nazw (Unreal Mannequin,
  profil humanoida Godota, Humanoid w Unity), bo wtedy animacje z bibliotek i od innych zespołów pasują
  bez przemianowywania. Starszy model dostaje mapę nazw w kodzie, zamiast żeby cały nowy kod mówił jego
  językiem.
- **Walidator z zapadką (ratchet).** Starsze zasoby, które łamią nowe zasady, trafiają na listę wyjątków,
  żeby test od razu był zielony. Lista może tylko maleć: wyjątek, który przestał być potrzebny, też jest
  błędem, więc nikt nie zapomni go usunąć. Tak wprowadza się nowe reguły do dużych projektów bez
  zatrzymywania pracy.
- **Test testu.** Walidator, który zawsze mówi „ok”, jest gorszy niż żaden. Dlatego razem z nim sprawdza się
  zepsute dane: model testowy psuty na każdy z 12 sposobów musi zostać złapany (to mniejsza wersja
  testowania mutacyjnego).
- **Refaktor z dowodem.** Przy przepinaniu na nowy kod wygląd ma zostać ten sam, a „wygląda tak samo” to za
  mało. Studia nagrywają te same ujęcia przy stałym czasie gry przed zmianą i po niej i porównują je
  klatka po klatce (PSNR, mapa różnic). U nas farmer wyszedł identyczny piksel w piksel, a różniły się
  tylko losowe drobinki pyłku w tle. Losowość bez stałego ziarna to wróg takich porównań.
- **Manekin przed postacią.** Ruch (chód, IK, sprężyny) studia budują na szarym manekinie w docelowych
  proporcjach, zanim powstanie prawdziwy model (w Unreal: Manny i Quinn). Kod ruchu i model powstają wtedy
  równolegle i nie blokują się nawzajem. U nas `mannequin_a.glb` w proporcjach A farmera.
- **Osie kości ze standardu co do stopnia.** Jeśli szkielet ma dokładnie osie profilu, przenoszenie animacji
  przy imporcie nic nie zmienia, a kod proceduralny wie, że „zgięcie = obrót wokół X”. U nas Blender bierze osie
  z zrzutu profilu Godota (`humanoid_profile.json`), a surowy GLB różni się od profilu o 0,000°.
- **Stopy na terenie po kolei (foot placement).** Klasyka z wykładów GDC:
  1. promień pod każdą stopą;
  2. miednica schodzi o tyle, ile trzeba niższej stopie;
  3. IK dwóch kości z kolanem w stronę z animacji;
  4. stopa pochyla się do zbocza tylko wtedy, gdy stoi.

  Wysokość kroku z animacji zostaje, bo cel to „stopa z animacji + różnica terenu”, a nie „stopa na ziemi”.
- **Warstwa proceduralna nie zapisuje się w pozie.** Godot po każdej klatce przywraca kościom pozę z animacji,
  a IK, patrzenie i sprężyny liczy na nowo (podobnie Control Rig w Unreal). Poprawki nie nawarstwiają się i można
  je wyłączyć w każdej chwili. Pozę końcową czyta się w `skeleton_updated` albo przez gniazda (`BoneAttachment3D`).
- **Prędkość chodu z animacji (stride matching).** Zamiast zgadywać, z jaką prędkością gra animacja chodu,
  mierzy się ją: średnia prędkość stopy, która stoi na ziemi, względem ciała. Szybkość odtwarzania = prędkość
  postaci / prędkość z animacji, więc stopy się nie ślizgają (pełna wersja tego to stride warping).
- **Szkic na docelowym szkielecie.** Zamiast rysunku koncepcyjnego, który potem trzeba przenieść do 3D,
  szkic powstaje od razu jako prosty model na prawdziwym szkielecie i w prawdziwych proporcjach (blockout).
  Wybrany wariant przechodzi do produkcji bez przerysowywania, a od razu widać problemy, których rysunek
  nie pokaże. U nas: szelki chowały się pod bańką hełmu.
- **Detale kładzione na powierzchnię (shrinkwrap).** Kieszenie, łaty, paski i napisy na ubraniu nie są
  modelowane osobno: rzutuje się je na gotową bryłę ciała, więc przylegają same i idą za każdą zmianą
  proporcji. U nas promienie w drzewie BVH (`chars/farmer.py`, `panel`, `snapped`).
- **Wiele kolorów w jednym materiale.** Zamiast osobnego materiału na koszulę, spodnie, rękawice i buty jest
  jeden materiał tkaniny i kolor w wierzchołkach (albo atlas tekstur). To mniej wywołań rysowania przy tym samym
  wyglądzie. U nas farmer schodzi z 20 do 6 materiałów, w tym 5 niewidocznych pod bańką (twarz).
- **Ubranie dziedziczy wagi po ciele (weight transfer).** Szelki, łaty, guziki i szwy nie dostają własnych,
  ręcznie malowanych wag: kopiuje się je z najbliższego punktu ciała pod spodem. Sztywna łata na stawie
  chowałaby się pod rękawem albo odstawała w ruchu. U nas wyszło to na naszywce na ramieniu: w pozie A znikała
  pod rękawem, dopóki nie dostała wag z rękawa.
- **Najpierw uproszczenie siatki, potem wagi.** Decimate po skinningu psuje wagi (nowe wierzchołki dostają
  uśrednione wartości). Kolejność w potoku: kształt, uproszczenie do budżetu, kolor i zużycie, wagi, wygładzenie wag.
- **Importer to też kod, któremu się nie ufa.** Importery formatów (tu glTF w Godocie) mają swoje domysły:
  u nas jeden materiał dostał kolor z wierzchołków, a inny nie. Studia nie poprawiają tego ręcznie po każdym
  imporcie: piszą skrypt po imporcie (post-import) i walidator, który pilnuje wyniku.
- **Stride warping: część różnicy prędkości bierze długość kroku.** Gdy postać idzie wolniej albo szybciej niż
  klip, samo przyspieszenie animacji wygląda jak zwolnione albo przyspieszone tempo. Unreal (Animation Warping
  z Paragona i Fortnite) dzieli różnicę: trochę szybkości odtwarzania, trochę długości kroku przez IK stóp.
  U nas po równo (pierwiastek ze stosunku prędkości), więc trucht w głębokiej wodzie to krótkie kroki,
  a nie trucht w zwolnionym tempie.
- **Znaczniki synchronizacji (sync markers).** Przejście z truchtu w sprint w połowie kroku zaczynałoby sprint
  od pierwszej klatki i nogi przeskakiwałyby. W silnikach klipy kroku mają znaczniki „lewa stopa na ziemi”,
  a przejście ustawia nowy klip w tej samej fazie (sync groups w Unrealu). U nas faza lewej stopy z przodu
  mierzona na modelu i sprawdzana testem, a nowy klip zaczyna się w tej samej fazie.
- **Pochylenie z fizyki, nie z ręki.** Ciało w równowadze pochyla się tak, że tan(kąta) = przyspieszenie / g.
  Ta jedna zasada daje start (do przodu), hamowanie (do tyłu) i zakręt (do środka, bo przyspieszenie
  dośrodkowe = v·ω), bez osobnych reguł. Sprężyna z lekkim odbiciem dodaje dobicie po zatrzymaniu.
- **Stopy w miejscu i kroki proceduralne (foot locking).** Postać, która obraca się w miejscu, jakby stała
  na obrotnicy, zdradza grę od razu. Tańsza niż klipy skrętu jest blokada stóp: stopa trzyma się ziemi,
  a gdy ciało odjedzie od niej za daleko, robi krok łukiem. Po zatrzymaniu stopa dostawia się jeszcze raz,
  żeby nie stała skręcona.
- **Mieszanie wag w pasze to klasyczny problem skinningu liniowego.** Wierzchołek z wagą ramienia i tułowia
  przy opuszczonej ręce ląduje w średniej pozycji, poza ciałem (efekt „cukierka”). Lekarstwa: kość pomocnicza
  w pasze, poprawka kształtem (corrective blend shape) albo tułów bez wag ramienia, jeśli coś na nim leży.
  U nas to trzecie: koszula przestała przebijać szelkę.
- **Maski części w drugim kanale UV.** Zamiast osobnego materiału na każdą część, którą gra chce przemalować,
  studia trzymają numer części w kanale, którego shader i tak nie używa (UV2, alfa koloru, ID map).
  U nas woderki z bagna: ogrodniczki i buty mają w UV2 swój numer, a gra przy ulepszeniu dzieli siatkę
  na tkaninę i gumę.
- **Zmienne statyczne trzymające zasoby to częsta wywrotka przy wyjściu.** Silnik zwalnia je bardzo późno,
  już po zamknięciu systemu zasobów. Pamięć podręczną zasobów daje silnik (`load()`), a własna, jeśli
  potrzebna, siedzi w węźle albo autoloadzie, który znika razem ze sceną.
- **Mesh space rotation blend.** Strzał nałożony na górę ciała liczy się względem miednicy, więc gdy ta skręci się
  w biegu w bok, lufa leci razem z nią. Unreal ma na to przełącznik w „Layered Blend per Bone”: obrót w przestrzeni
  całego modelu, a nie kości-rodzica. U nas robi to warstwa celowania: 28° odchyłki spadło do zera.
- **Strafe to nie bieg bokiem.** W grach TPP postać biegnąca w bok skręca miednicę o 40–60° w stronę ruchu, krzyżuje
  nogi, a tułów trzyma na celu. Dlatego klipy strafe’u najczęściej robi się same od pasa w dół, a górę dokłada warstwa
  strzału. Wszystkie kierunki mają ten sam czas cyklu i fazę, bo inaczej nie dałoby się ich mieszać (blend space).
- **Długość nogi ogranicza bieg.** Stopa może jechać po ziemi tylko tak daleko, jak sięga noga. Krępy farmer (noga
  0,85 m) przy 5 m/s stoi na jednej stopie 0,17 s, resztę cyklu leci. Klip z biblioteki, zrobiony na dłuższe nogi,
  stoi krócej i wygląda na „unoszący się”, dlatego retargeting nigdy nie jest za darmo.
- **Pomiar też bywa zepsuty.** Porównanie „przed i po” ma sens tylko wtedy, gdy obie liczby powstały tym samym kodem.
  U nas nowy model mierzony nową metodą „wygrał” ze starym mierzonym starą, a po zrównaniu okazało się, że w biegu
  jest remis. W studiach profiluje się oba warianty w jednym przebiegu (A/B), a wynik zbyt dobry sprawdza dwa razy.
- **Test, który nie może się nie udać, nie jest testem.** Sprawdzenie „filtr strzału ma 10 kości” przechodziło, choć
  żadna z nich nie istniała pod tą nazwą. Pomocna sztuczka (mutation testing): zepsuć kod celowo i zobaczyć, czy test
  to zauważy. Najlepiej sprawdzać skutek (ręka się ruszyła), a nie konfigurację.
- **Strafe tylko wtedy, gdy postać celuje.** Mieszanie ośmiu kierunków działa, gdy model celowo nie patrzy tam,
  gdzie biegnie. Kiedy model sam obraca się w stronę ruchu, kierunek względem niego na chwilę „ucieka” w bok
  i w tył, mieszanie przeskakuje przez klipy boczne, a stopy jadą. Stąd w grach dwa tryby ruchu: swobodny
  (bieg w przód i obrót ciała) i celowania (strafe), przełączane stanem, nie prędkością.
- **Przejście z klipu, który się kończy, zaczyna się przed jego końcem.** Klip bez zapętlenia stoi na ostatniej
  klatce, więc przenikanie zaczęte na samym końcu „zamraża” nogi na czas przenikania, a postać już jedzie.
  Przejście startuje wcześniej, w fazie, w której oba klipy pokazują tę samą pozę (u nas 0,1 s przed końcem startu).
- **Kolejność w jednej klatce ma znaczenie.** Licznik „ile stoi” zerowany przed sprawdzeniem warunku startu
  wyzerował się zawsze w klatce ruszenia, więc start nigdy się nie odpalał. Zasada: najpierw decyzja na stanie
  z poprzedniej klatki, potem aktualizacja liczników.
- **Teren z mapy wysokości nie ma jaskiń, więc się go oszukuje.** Mapa trzyma jedną wysokość na punkt. U nas tunel to
  rów wycięty w ziemi i przykryty siatką z tych samych pól i tym samym shaderem. Ta sama sztuczka robi „nowe” szczeliny:
  są wycięte od początku, a przesunięcie lodowca tylko zdejmuje pokrywę.
- **Wnętrze większe niż budynek to norma.** Wiele gier trzyma wnętrza osobno i przenosi gracza w drzwiach; dzięki temu
  kadłub może mieć dowolny kształt, a wnętrze własne światło.
- **Testy z limitem w sekundach kłamią na zajętym komputerze.** Limit liczony w klatkach symulacji daje ten sam wynik
  przy 10 i przy 100 klatkach na sekundę.
