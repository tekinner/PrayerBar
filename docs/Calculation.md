# How the times are calculated

Prayer times are astronomy: the sun's position gives them, and each authority publishes the angles and margins it uses.
`PrayerMethod.swift` lists the methods the app offers. All but two use Adhan's values unchanged. France (UOIF) is 12° for Fajr
and Isha, and Jafari is 16° Fajr, 4° Maghrib and 14° Isha. Umm al-Qura's Isha is 90 minutes after Maghrib, or 120 in
Ramadan. Every method uses the earlier Asr (shadow equal to the object's length). Only the Diyanet method was compared
with an official timetable; the rest of this page is about it.

## Diyanet

`PrayerCalculator` uses [Adhan](https://github.com/batoulapps/adhan-swift) 1.5.0 (MIT) with its Turkey method: Fajr at 18°,
Isha at 17°, and Diyanet's margins of -7 minutes for sunrise, +5 Dhuhr, +4 Asr and +7 Maghrib.

Two rules were added after comparing it with Diyanet's published year tables. Diyanet doesn't document them, so both are
inferred from the tables:

- **Isha at 16°** north of 45°, and throughout the countries listed in `earlyIshaCountries` (the US, Canada, France, Italy
  and others). The country list comes from sampled cities, plus Ukraine, Moldova and Mongolia, which are assumed.
- **A limit on Fajr and Isha** from 44.3° north, where summer twilight lasts very long. They may take up at most
  25.7% and 22.7% of the night at 45°, falling to 21.2% and 19.1% from 49°.

## How close it is

Compared with namazvakitleri.diyanet.gov.tr on 30 Dec 2026: 55 cities, every day of 2027. The constants were fitted to
these same tables, so other cities may differ slightly more.

| Time | Within 2 minutes | Largest difference |
|---|---|---|
| Dhuhr | 100% | 1 |
| Sunrise | 99.8% | 10 (Oslo and Helsinki in June, otherwise 2) |
| Maghrib | 99.8% | 3 |
| Asr | 97% | 4 |
| Fajr, normal days | 99.9% | 8 (a few May days near 45°) |
| Isha, normal days | 98% | 4 |
| Fajr, limited days | 45% (97% within 10) | 19 |
| Isha, limited days | 53% (97% within 10) | 20 |

Limited days are the summer days north of 44.3° on which the second rule applies.

Three more cities, Astana, Almaty and Rabat, were compared in a separate prototype of the same rules only, because the
test machine had outdated time zone data for Kazakhstan and Morocco.

`PrayerCoreTests` checks the 1st and 16th of each month for the 55 cities. The Hijri date (Umm al-Qura calendar) matched
Diyanet on every day of 2027.
