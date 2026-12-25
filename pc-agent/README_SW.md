# ORCA PC Agent — Windows + Linux

Toleo hili linaunganisha ORCA PC Agent na backend ya ORCA iliyotolewa. Lengo la biashara lililowekwa ni:

- Windows na Linux (Ubuntu/Debian x64 kwa package ya kwanza).
- Kila PC ina bei yake; admin anaweka `principal_amount` kama bei ya PC.
- Malipo ya siku moja = `bei ya PC / 180`, yakihifadhiwa hadi decimal mbili za TZS.
- Demo ya dakika 10, mara moja kwa PC, inahifadhiwa server-side.
- Malipo yaliyothibitishwa yanaongeza lease ya saa 24. Malipo mapya kabla ya expiry yanaongezwa baada ya muda uliopo.
- Offline lease inasainiwa na Ed25519 server private key; agent ina public key tu.
- ClickPesa USSD-PUSH inaombwa kutoka backend; token na secret hazikai kwenye PC.

## Muundo

- `src/OrcaPcAgent` — Avalonia/C# desktop app ya Windows na Linux.
- `scripts/build-linux-deb.sh` — hujenga DEB ya Ubuntu/Debian x64.
- `scripts/build-windows.sh` — hujenga EXE ya Windows x64 kutoka Linux/macOS yenye .NET SDK.
- `scripts/build-windows.ps1` — njia ya kujenga EXE kwenye Windows.
- `scripts/generate-lease-keys.sh` — hutengeneza signing key pair.
- `packaging/debian` — metadata ya DEB.

## Backend

Tumia backend folder iliyo ndani ya ZIP hii. Fuata `backend/README_ORCA_AGENT_SW.md`:

1. Backup database.
2. Run migration `007_daily_pc_access.sql`.
3. Production server tayari hutumia Ed25519 key iliyopo `/etc/orca-api/keys/private.pem`; usiizalishe upya wala kuiweka kwenye PC.
4. Weka ClickPesa Client ID, API Key na Checksum Key (kama checksum imewashwa).
5. Restart backend.
6. Admin atenge PC kwa mteja kwa `POST /api/admin/devices`.
7. Admin atampa mteja `activation_code` iliyorejeshwa mara moja. Mteja anaweza pia kutumia simu yake ikiwa ana PC moja tu isiyosajiliwa.

## Build

Kabla ya build, export public key:

```bash
export ORCA_LEASE_PUBLIC_KEY_RAW_BASE64="KC1oEd6rof3pmS8OtFlccPCdHeCV5x59F/Ed7U5ALM0="
export ORCA_LEASE_KEY_ID="orca-ed25519-2026-12"
export ORCA_API_BASE="https://orca.floatlink.online/api"
```

Linux DEB:

```bash
sudo apt install dpkg-dev libx11-6 libice6 libsm6 libfontconfig1
./scripts/build-linux-deb.sh
```

Windows EXE (cross-build kutoka Linux ikiwa .NET 10 SDK ina Windows RID packs):

```bash
./scripts/build-windows.sh
```

Au kwenye Windows PowerShell:

```powershell
$env:ORCA_LEASE_PUBLIC_KEY_RAW_BASE64 = 'KC1oEd6rof3pmS8OtFlccPCdHeCV5x59F/Ed7U5ALM0='
$env:ORCA_LEASE_KEY_ID = 'orca-ed25519-2026-12'
.\scripts\build-windows.ps1
```

Artifacts hutoka kwenye `artifacts/`.

## Kitu muhimu kuhusu OS locking

Programu hii ina registration, payment, lease verification na restricted payment screen. Hii peke yake **haiwezi kuzuia programu nyingine zote za Windows/Linux**. Kufunga OS nzima kunahitaji kuweka kompyuta kwenye managed kiosk/Assigned Access account inayomilikiwa na mteja/admin, pamoja na akaunti tofauti ya recovery/admin. Hatujafanyi registry/bootloader changes, hatufichi recovery, na hatufungi administrator nje ya kompyuta. Kiosk policy ya production lazima ipimwe kwa kila OS edition/desktop environment kabla ya kuwekwa kwa wateja.

## Offline limitation

Lease iliyosainiwa inafanya kazi bila internet hadi expiry. Bila hardware-backed trusted clock/TPM, programu ya kawaida haiwezi kutoa dhamana kamili dhidi ya mtu mwenye local administrator/root access anayerudisha clock au kurejesha disk image. Production deployment inahitaji secure boot/device-management policy na recovery procedure.

## ClickPesa

ClickPesa official documentation inasema hakuna sandbox; API calls zinaweza kusogeza fedha halisi. Demo ya ORCA ya dakika 10 ni demo ya app tu, si ClickPesa sandbox. Usifanye test ya malipo halisi mpaka merchant KYC, credentials, checksum configuration na webhook ziwe tayari.
