# Z branży: jak to robią studia

Ściągawka z ciekawostek o tym, jak powstają gry, zebranych przy przebudowie grafiki AstroFarmera
na generatory z ziarna (listopad 2026: drzewa, ziarna świata, skały, detale lasu i bagien,
Shelfcapy, jaskinie). Przy każdym punkcie, gdzie się dało, jest odniesienie do naszego projektu.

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
  gwarantować przejście poziomu dla każdego ziarna, a nie tylko dla większości.
- **Ziarno pomaga w błędach.** Zgłoszenie z ziarnem świata pozwala odtworzyć dokładnie tę mapę
  (u nas `GameState.new_game(ziarno)`).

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
- **Reguła z Samuraja Jacka.** Tło nie ma konturu, kontur mają tylko stworzenia i znajdźki, więc są
  czytelne od razu, nawet w nocy.
