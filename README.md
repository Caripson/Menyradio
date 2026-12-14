# Menyradio

[Besök nedladdningssidan för Menyradio](https://caripson.github.io/Menyradio/)

Menyradio är en fristående macOS-app för att lyssna på Sveriges Radio direkt från menyraden. Den är inspirerad av **Svensk Radio**, en klassisk Mac-app som fanns i Mac App Store för ungefär 14 år sedan. Menyradio kom till när den gamla appen nyligen slutade fungera efter många år utan uppdateringar. [Den ursprungliga App Store-länken till Svensk Radio](https://apps.apple.com/se/app/svensk-radio/id469403276?mt=12)

Välj P1, P2, P3, en lokal P4-kanal eller en av de övriga kanalerna. Du kan ändra volym och starta eller stoppa uppspelningen direkt i menyn. Appen kommer ihåg kanal och volym mellan starterna.

**Nytt i Menyradio:** Du kan ändra liveströmmens adress för varje kanal. Om en kanal byter adress kan du uppdatera länken direkt i appen.

## Systemkrav

Samma app är en universell macOS-app och körs direkt på båda arkitekturerna.

| Mac | Lägsta macOS-version |
| --- | --- |
| Intel (64 bitar) | macOS Sierra 10.12 |
| Apple Silicon | macOS Big Sur 11 |

Direktsändningarna kräver internetanslutning.

## Installera

1. Hämta [Menyradio-1.0.zip](https://github.com/Caripson/Menyradio/releases/download/v1.0/Menyradio-1.0.zip) och packa upp den. Zip-filen innehåller samma app för Intel och Apple Silicon.
2. Dra `Menyradio.app` till **Program** och öppna appen därifrån.
3. Godkänn första starten om macOS ber om det. Menyradio är ad hoc-signerad och saknar Apple-notarisering. Om macOS blockerar appen och du litar på källan, öppna **Systeminställningar → Integritet och säkerhet** efter startförsöket. Klicka på **Öppna ändå** och bekräfta att du vill öppna Menyradio. På äldre macOS-versioner kan inställningen heta **Säkerhet och integritet**. [Apples anvisningar för att öppna en blockerad app](https://support.apple.com/sv-se/102445)
4. Klicka på radioikonen i menyraden och välj en station under **Kanal**. Uppspelningen börjar direkt.

Om en sändning avbryts kan du välja **Spela** för att ansluta igen.

## Ändra en kanals liveström

1. Klicka på radioikonen i menyraden och välj kanalen du vill ändra under **Kanal**.
2. Öppna **Kanalinställningar…** för den valda kanalen.
3. Ange den nya HTTPS-adressen och klicka på **Spara**.

Välj **Återställ till standard** i samma dialog om du vill gå tillbaka till den förvalda adressen. [Sveriges Radios länkar till ljudströmmar](https://om.sverigesradio.se/lankar-till-ljudstrommar-for-alla-kanaler)

## Bygg från källkod

Installera Apples kommandoradsverktyg om de saknas.

```sh
xcode-select --install
```

Kör sedan det här från projektets rot.

```sh
./bygg.sh
open -R build/Menyradio.app
```

Byggskriptet skapar och verifierar en universell app i `build/Menyradio.app`. Installera den genom att dra den till **Program** i Finder.

## Projektstruktur

| Sökväg | Innehåll |
| --- | --- |
| [Sources/Menyradio.m](Sources/Menyradio.m) | Menyradsgränssnitt i Cocoa och ljuduppspelning med AVFoundation |
| [Resources/](Resources/) | Appmetadata, ikon och förvalda kanaladresser |
| [bygg.sh](bygg.sh) | Byggskript för Intel och Apple Silicon |
| [LICENSE](LICENSE) | MIT-licensen för Menyradio |

## Licens

Menyradio släpps under [MIT-licensen](LICENSE). Radiosändningarna tillhandahålls av Sveriges Radio.
