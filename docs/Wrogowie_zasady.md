# Zasady dla każdego nowego wroga

Decyzje autora. Każdy nowy wróg (stworzenie, mini-boss, boss, robot) musi je spełniać, zanim trafi do gry.

## 1. Mały czuły punkt (od 2026-12-19)

Każdy wróg ma **jedno małe miejsce, w którym dostaje obrażenia krytyczne**.

| Broń | Obrażenia w czułym punkcie |
|---|---|
| zwykła broń | **×2** (o 100% więcej) |
| snajperka (Longshot) | **×3** (300%), wartość na początek |

- **Miejsce:** najczęściej głowa albo oczy. U stworzeń bez głowy świecący rdzeń, organ albo narośl, coś, co od razu wygląda na czułe.
- **Rozmiar:** mały w porównaniu z ciałem, żeby trafienie wymagało celowania. Na razie promień 0,19-0,24 m u stworzeń wielkości do 2 m; u bossów odpowiednio większy.
- **Dostępność:** gracz może go trafić w normalnej walce, najlepiej od przodu. Boss może go na chwilę zasłaniać.
- **Ruch:** punkt jest przypięty do ruchomej części modelu, więc chodzi razem z animacją.
- **Luneta:** w lunecie snajperki czuły punkt świeci.
- **Bronie obszarowe** (wybuchy, prąd, cięcie sierpem, uderzenie w ziemię) nie trafiają krytycznie, bo się nimi nie celuje.

### Jak to dodać w kodzie

Klasa wroga dostaje jedną metodę:

```gdscript
## Czuły punkt: [węzeł, do którego jest przypięty; środek w układzie tego węzła (m); promień (m)].
func crit_spot() -> Array:
	return [_body, Vector3(0, 0.6, 1.0), 0.23]
```

Resztę robi `HeadSpot` (`scripts/combat/head_spot.gd`). Starsze stworzenia mają swoje punkty w tabeli `HeadSpot.SPOTS`.

### Stan

- [x] Arena walki: Rotling, Sporebat, Shardskipper, Rimecat i cel treningowy. Test `combat`.
- [ ] Zwykła gra: trafienia krytyczne dojdą razem z wybraną bronią z areny.
- [ ] Pozostałe stworzenia lasu, Szczytów, łąki i bagna.

## 2. Mało wrogów, za to silni i wielcy (od 2026-12-27)

Na mapie ma być mało wrogów, ale każdy ma być duży i groźny. Według autora dziś jest ich za dużo. Dokładne liczby i kolejność map są do ustalenia; obecnych map nie przerabiaj pod tę zasadę bez prośby autora.
