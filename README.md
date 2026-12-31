# Dell G15 5530 — OpenCore EFI (macOS Tahoe `26.7.5` & Sequoia `15.8.x`)

> OpenCore `1.0.8` EFI (SMBIOS `MacBookPro16,1`) e scripts de pós-instalação para o **Dell G15 5530** rodando **macOS Tahoe `26.7.5` (`25G450`)** — com suporte dual-OS para **macOS Sequoia `15.8.x`**, aceleração total na **Intel UHD (`8086:A78B`) @ 120 Hz**, **NVIDIA RTX 3050 6 GB (Metal 4 via NullMoth)**, **P-cores/E-cores nativos (`IntelHybridCores 0.5.2`)**, **Wi-Fi 6 + AirDrop + Continuidade (`ForbiddenItlwm 0.8.0-alpha.2`)**, **áudio interno + microfone (`AudShim`)** e **AMFI completo (`AMFIAnchor`)**.
>
> *English readers: this EFI is sanitized (generate your own `MacBookPro16,1` SMBIOS before booting). Use `EFI/OC/config-install.plist` for macOS installation/major upgrades, and `EFI/OC/config.plist` after installing `WhateverXe-Graphics 0.4.6`.*

---

## Hardware testado

| Componente | Especificação |
| --- | --- |
| **Notebook** | Dell G15 5530 |
| **CPU** | Intel Core i5-13450HX (10 núcleos / 16 threads: 6P + 4E, Raptor Lake-HX) |
| **iGPU** | Intel UHD Graphics (`8086:A78B`, 8 GB VRAM compartilhada, Metal 2) |
| **dGPU** | NVIDIA GeForce RTX 3050 6 GB Laptop (`10DE:25EC`, Ampere GA107-B, Metal 4 via NullMoth `3.4.1`) |
| **Tela interna** | 15,6" BOE `1920 × 1080 @ 120 Hz` eDP |
| **RAM** | 24 GB DDR5 |
| **Wi-Fi / Bluetooth** | Intel AX201 CNVi (`8087:0026`) — Wi-Fi 6 `160 MHz` + BT LE |
| **Ethernet** | Realtek RTL8111 |
| **Touchpad** | Synaptics I2C HID (`VoodooI2C` + `VoodooI2CHID`) |
| **Armazenamento** | Dual NVMe (Windows + macOS separados) |
| **macOS testado** | **macOS Tahoe `26.7.5` (`25G450`, Darwin `25.6.0`)** e Sequoia `15.8.3` (`24H241`) |
| **Bootloader** | OpenCore `1.0.8` — SMBIOS `MacBookPro16,1` |

---

## O que funciona

- **CPU híbrida (P-cores & E-cores)** no Tahoe via `IntelHybridCores 0.5.2`: `hw.nperflevels = 2` (6 Performance / 4 Efficiency), alternância automática bateria/tomada (`hcpower=4,2`) e desbloqueio de PL1 (`hcpl1=55,157`).
- **Intel UHD Graphics acelerada** (`WhateverXe 0.9.0` fork G15 + `WhateverXe-Graphics 0.4.6` + `XeGuC 0.2.0` estável):
  - **GuC 70 + SLPC + Scheduler 3** (`-xeguc-modo3 -xeguc-prio`) com economia **GuC RC6** ativa.
  - **8191 MB VRAM**, QE/CI, tela interna **120 Hz**, brilho (teclas + slider), Night Shift.
  - Decodificação/codificação **H.264 / HEVC**, **Live Text / Vision** (via patches `post-install/`), e **VP9 4K por hardware** (com [XeVP9](https://github.com/rodgod-rr/XeVP9) opcional).
- **NVIDIA RTX 3050 6 GB** via [NullMoth 3.4.1](https://github.com/nullmoth/nvidia-macos-driver) (em modo eGPU `-g15egpu`):
  - **Metal 4** (Tahoe) / **Metal 3** (Sequoia), OpenGL/OpenCL/Core ML.
  - **Desligamento automático da RTX em repouso** via `G15Fan` (`-g15fan-rtxpm-corte` + `SSDT-RTXKEXT`), economizando bateria e reduzindo temperatura.
- **Wi-Fi 6 + AirDrop + Continuidade + Bluetooth** via [ForbiddenItlwm 0.8.0-alpha.2](https://github.com/RetroPineaple/ForbiddenItlwm) + `BTLEAdvFixup 0.9.15`:
  - Kexts **dual-OS** já configuradas na EFI (`24.2.0–24.99.99` para Sequoia e `25.0.0–25.99.99` para Tahoe).
  - Wi-Fi 6 `160 MHz` + WPA3 + TX A-MSDU (`-itlwmamsdutx`), AirDrop bidirecional (canal 149), Câmera de Continuidade (`llw0`), Hotspot Instantâneo (`-btleadvlocalkeys -btleadvirklist -btleadvswirk`) e fones Bluetooth.
- **Áudio & Microfone** via `AudShim 0.9.10` + `XeSpeakers.driver` (alto-falantes internos, microfone interno com DeepFilterNet3 e saída P2).
- **Energia, Sono e Ventoinhas:** bateria, HWP/C-states (`G15PM`), Deep Idle S0 (`SSDT-DeepIdle` + `SSDT-LIDWAKE`) e perfis térmicos Dell WMAX (`G15Fan`).
- **AMFI completo** via `AMFIAnchor 0.1.2` + `AMFIAnchorInjector.kext` (mantendo DRM Widevine no Chrome e prompts nativos de permissão de câmera/microfone).

### Limitações conhecidas
- **Vídeo protegido FairPlay** (Safari / Apple TV+): não funciona em Hackintosh sem chip T2/Apple Silicon (Chrome/Widevine funciona com AMFI ativo).
- **AV1 por hardware** e **hibernação (`hibernatemode 0`)**: não suportados.
- **Saída de vídeo USB-C:** o Dell G15 5530 não possui vídeo no USB-C por hardware; a saída HDMI é ligada fisicamente à RTX.

---

## Configuração obrigatória da BIOS

Antes de dar boot pela EFI, configure na BIOS do Dell G15 5530 (`F2`):
- **Secure Boot:** `OFF` (Desativado)
- **Storage / SATA Operation:** `AHCI / NVMe` (nunca `RAID On` / VMD)
- **Video → Enable Hybrid Graphics / Advanced Optimus:** `ON` (obrigatório para a tela interna ficar na Intel UHD)

---

## Avisos importantes antes de usar esta EFI

1. **Gere seu próprio SMBIOS (OBRIGATÓRIO):**
   - Os valores em `PlatformInfo → Generic` (`SystemSerialNumber`, `MLB`, `SystemUUID`, `ROM`) estão com placeholders (`W00000000001`, `M0000000000000001`, etc.).
   - Use o [GenSMBIOS](https://github.com/corpnewt/GenSMBIOS) para gerar um **`MacBookPro16,1`** exclusivo e coloque os **mesmos valores** em `EFI/OC/config.plist` e `EFI/OC/config-install.plist` (em `ROM`, coloque o endereço MAC real da placa de rede/Wi-Fi).
2. **`ACPI/DSDT.aml` depende da versão da BIOS:**
   - O `DSDT.aml` incluído contém os patches `_OSI → XOSI` (teclas de brilho) e remoção de `_S3` para a BIOS deste Dell G15 5530.
   - Se a sua BIOS for diferente e der panic no boot, remova/desative `DSDT.aml` em `ACPI → Add` (ou faça o dump do seu próprio DSDT e aplique os mesmos 2 patches).
3. **`ForbiddenItlwm` depende do build exato do macOS:**
   - A versão `0.8.0-alpha.2` incluída suporta oficialmente **Tahoe `26.7.5` (`25G450`)** e **Sequoia `15.8.0–15.8.5`**.
   - **Antes de qualquer atualização do macOS**, remova temporariamente as flags `-btleadv*` dos `boot-args` e reinicie 1 vez antes de atualizar (regra oficial do `ForbiddenItlwm`).

---

## Como usar (Instalação limpa ou Upgrade Sequoia → Tahoe)

Esta EFI traz **dois arquivos de configuração** em `EFI/OC/`:

| Arquivo | Quando usar |
| --- | --- |
| `EFI/OC/config-install.plist` | **Instalação limpa, upgrade principal (ex.: Sequoia → Tahoe) e pendrive de resgate.** Usa `WhateverGreen` + `-igfxvesa -wegnoegpu` (modo VESA seguro, sem bloqueio de `IONDRVSupport`) para garantir vídeo mesmo sem drivers gráficos instalados. |
| `EFI/OC/config.plist` | **Uso diário acelerado** após instalar o `WhateverXe-Graphics 0.4.6` (e opcionalmente `NullMoth 3.4.1`). |

### Passo a passo — Instalação limpa do macOS Tahoe
1. Crie o pendrive de instalação do macOS Tahoe (via `macrecovery.py` do OpenCore ou instalador completo) e copie a pasta `EFI/` deste repositório para a partição EFI/FAT32 do pendrive.
2. Preencha seu SMBIOS (`MacBookPro16,1`) em `config.plist` e `config-install.plist`.
3. **No pendrive**, renomeie `config.plist` → `config-system.plist` e `config-install.plist` → `config.plist`.
4. Dê boot pelo pendrive (`F12`), instale o macOS Tahoe e conclua o Assistente de Configuração.
5. Já no desktop do Tahoe, execute a **Pós-instalação** abaixo.
6. Copie a pasta `EFI/` para a partição EFI do SSD usando o **`config.plist` completo** (acelerado) e reinicie pelo SSD. *(Mantenha o pendrive com o `config-install.plist` VESA guardado como resgate!)*

### Passo a passo — Upgrade do macOS Sequoia → Tahoe `26.7.5`
1. **Sempre prepare um pendrive de resgate** com `config-install.plist` renomeado para `config.plist`.
2. Antes de iniciar o update no Sequoia, remova dos `boot-args` as 5 flags `-btleadv*`, `nvfb=1`, `nvaccel=1`, `nvfbheads=4`, `-g15fan-rtxpm-corte`, adicione `-nvrmnogo -xegucoff -disablegfxfirmware`, desative o bloqueio de `IONDRVSupport` e reinicie **1 vez no Sequoia**.
3. Inicie a atualização para o **macOS Tahoe `26.7.5`** em Ajustes do Sistema.
4. No 1º boot após a atualização, o `WindowServer` pode falhar ao carregar o driver antigo do Sequoia que ficou em `/Library/GPUBundles` — basta dar boot pelo **pendrive de resgate VESA (`config-install.plist`)**, entrar no desktop do Tahoe `26.7.5` e rodar a pós-instalação abaixo para instalar os payloads do Tahoe 26!

---

## Pós-instalação (no macOS Tahoe `26.7.5`)

> Por questões de licença e direitos autorais, nenhum binário da Apple ou firmware da NVIDIA é redistribuído neste repositório. Baixe os instaladores diretamente dos repositórios oficiais abaixo.

### 1. Instalar aceleração da Intel UHD (`WhateverXe-Graphics 0.4.6`)
1. Baixe `WhateverXe-Graphics-0.4.6.pkg` em [b00t0x/WhateverXe-Graphics](https://github.com/b00t0x/WhateverXe-Graphics/releases/tag/v0.4.6).
2. Instale normalmente (no terminal ou clicando duas vezes):
   ```bash
   sudo installer -pkg WhateverXe-Graphics-0.4.6.pkg -target /
   ```
   > Se você **não** for aplicar os patches opcionais nem o NullMoth, o `WhateverXe-Graphics 0.4.6` já vem assinado pelo anchor `b00t0x` e funciona imediatamente com **AMFI completo**!

### 2. Escolher seu modo de AMFI (para patches locais e NullMoth)
Ao modificar os drivers Metal/VA/Framebuffer ou instalar o NullMoth, os binários precisam ser aceitos pelo AMFI. Você tem duas opções:
- **Opção A — AMFI Completo (Recomendada, padrão desta EFI):**
  1. Crie sua própria CA local de assinatura seguindo [AMFIAnchor Docs/Signing.md](https://github.com/b00t0x/AMFIAnchor/blob/main/Docs/Signing.md) e adicione o anchor em `EFI/OC/Kexts/AMFIAnchorInjector.kext/Contents/Info.plist`.
  2. Assine todos os binários/bundles/kexts modificados com sua identidade local (`codesign --force --sign "Sua Identidade" --keychain /Library/Keychains/System.keychain --timestamp=none ...`).
- **Opção B — AMFI Relaxado (mais simples):**
  1. Em `EFI/OC/config.plist`, ative `AMFIPass-Mod.kext` (já incluso na EFI, desativado por padrão).
  2. Adicione `amfi_get_out_of_my_way=1` aos `boot-args`.

### 3. Aplicar patches do Dell G15 (`post-install/`)
Dentro da pasta `post-install/` deste repositório:
```bash
# 3 patches de Metal compute (estabilidade + Live Text / Vision na UHD)
sudo bash post-install/macos-mtl-btprefetch.sh aplicar
sudo bash post-install/macos-mtl-sba3d.sh aplicar
sudo bash post-install/macos-mtl-wino16-sel.sh aplicar

# Patch VA (corrige H.264 por hardware e crashes no VTDecoderXPCService no Tahoe)
sudo bash post-install/macos-patch-wex-va.sh apply

# Patch 120 Hz eDP DPCD 0x2200 (apenas para painel interno BOE 120 Hz)
sudo bash post-install/patch-dpcd2200-120hz.sh apply
```
*(Se usar a **Opção A — AMFI Completo**, passe `SIGN_IDENTITY="Sua Identidade"` no `patch-dpcd2200-120hz.sh` e re-assine `AppleIntelTGLGraphicsMTLDriver.bundle` e `AppleIntelTGLGraphicsVADriver.bundle` com sua identidade local antes do rebuild do AuxKC!)*

### 4. Instalar driver da NVIDIA RTX 3050 (`NullMoth 3.4.1`)
1. Baixe `nullmoth-nvidia-3.4.1.tar.gz` (ou o app `1401`) em [nullmoth/nvidia-macos-driver](https://github.com/nullmoth/nvidia-macos-driver/releases/tag/v3.4.1).
2. No Tahoe 26, o instalador seleciona automaticamente `/Library/NullMoth/kexts/26/NVAccel.kext` (build específico para macOS 26).
3. Se usar a **Opção A (AMFI Completo)**, assine os Mach-O dentro de `/Library/GPUBundles/NVMTLDriver.bundle`, `/Library/GPUBundles/nvmtl/*.dylib` e `/Library/Extensions/NV*.kext` com sua identidade local.

### 5. Reconstruir o `AuxiliaryKernelExtensions.kc`
```bash
sudo bash post-install/rebuild-auxkc.sh
```
Verifique na saída do script se todas as kexts (`AppleIntelTGL*` e `NVRM/NVAccel/NVRMFB/NVRMAGDC`) aparecem listadas no AuxKC e reinicie pelo SSD!

### 6. Opcionais recomendados
- **Áudio interno + microfone:** instale o `XeSpeakers.driver` em `/Library/Audio/Plug-Ins/HAL/` (do repositório [rodgod-rr/Dell-G15-5530-Hackintosh](https://github.com/rodgod-rr/Dell-G15-5530-Hackintosh)).
- **VP9 4K por hardware (YouTube):** compile e instale [rodgod-rr/XeVP9](https://github.com/rodgod-rr/XeVP9) (a flag `-wex-g15-vp9` já está ativa em `config.plist`).

---

## Principais componentes na EFI

| Kext / Componente | Versão | Função |
| --- | --- | --- |
| `OpenCore` | `1.0.8` | Bootloader |
| `Lilu.kext` | `1.7.3` | Patcher base do kernel |
| `AMFIAnchor.kext` + `AMFIAnchorInjector.kext` | `0.1.2` | Confiança criptográfica para drivers com AMFI ativo |
| `IntelHybridCores.kext` | `0.5.2` | Topologia e escalonador P-cores / E-cores + PL1 (Tahoe) |
| `WhateverXe.kext` (fork G15) | `0.9.0` | Aceleração Intel UHD Xe (12ª/13ª gen) |
| `XeGuC.kext` + `XeGuCFirmware.kext` | `0.2.0` / `0.1.0` | Firmware GuC 70 + SLPC + Scheduler 3 + GuC RC6 |
| `WhateverGreen.kext` *(só no `config-install`)* | `1.7.1` | Modo VESA seguro para instalação/resgate |
| `ForbiddenItlwm.kext` + `ForbiddenItlwm-Tahoe.kext` | `0.8.0-alpha.2` | Wi-Fi 6 + AirDrop + Continuidade (Sequoia & Tahoe) |
| `BTLEAdvFixup.kext` + `BTLEAdvFixup-Tahoe.kext` | `0.9.15` | Publicidade BLE / AirDrop / Hotspot (Sequoia & Tahoe) |
| `IntelBluetoothFirmware.kext` + `BlueToolFixup.kext` | `2.5.4` / `2.7.3` | Firmware e pilha Bluetooth Intel |
| `AudShim.kext` | `0.9.10` | Shim de áudio/SOF para `XeSpeakers.driver` |
| `G15PM.kext` + `G15Fan.kext` | `1.0.0` | Energia HWP/C-states + ventoinhas Dell WMAX + corte RTX |
| `VirtualSMC` + `SMCProcessor` + `SMCBatteryManager` | `1.3.8` | Sensores SMC e bateria |
| `VoodooI2C` + `VoodooI2CHID` / `VoodooPS2Controller` | `2.9.1` / `2.3.7` | Touchpad I2C e teclado PS/2 |
| `USBToolBox` + `UTBMap` / `RealtekRTL8111` | `1.2.0` / `3.0.0` | Mapeamento USB e Ethernet |
| `RestrictEvents` + `BrightnessKeys` | `1.1.6` / `1.0.3` | Compatibilidade de sistema e teclas de brilho |

---

## Créditos

Este repositório reúne, integra e documenta o trabalho incrível dos seguintes projetos open-source:

- **[rodgod-rr/Dell-G15-5530-Hackintosh](https://github.com/rodgod-rr/Dell-G15-5530-Hackintosh)** — base da EFI Dell G15 5530, fork `WhateverXe`, **[XeGuC](https://github.com/rodgod-rr/XeGuC)**, **[IntelHybridCores](https://github.com/rodgod-rr/IntelHybridCores)**, **[XeVP9](https://github.com/rodgod-rr/XeVP9)**, `AudShim`/`XeSpeakers`, `G15PM`, `G15Fan` e scripts de patch Metal/VA.
- **[b00t0x/WhateverXe](https://github.com/b00t0x/WhateverXe)**, **[WhateverXe-Graphics](https://github.com/b00t0x/WhateverXe-Graphics)** e **[AMFIAnchor](https://github.com/b00t0x/AMFIAnchor)** — aceleração Intel Xe no macOS e confiança criptográfica com AMFI ativo.
- **[RetroPineaple/ForbiddenItlwm](https://github.com/RetroPineaple/ForbiddenItlwm)** — Wi-Fi 6, AirDrop, Câmera de Continuidade e Hotspot Instantâneo em placas Intel.
- **[nullmoth/nvidia-macos-driver](https://github.com/nullmoth/nvidia-macos-driver)** — driver Metal para GPUs NVIDIA Turing/Ampere/Ada/Blackwell no macOS.
- **[Acidanthera](https://github.com/acidanthera)** (`OpenCorePkg`, `Lilu`, `VirtualSMC`, `WhateverGreen`, `VoodooPS2`, `BrcmPatchRAM/BlueToolFixup`, `RestrictEvents`, `BrightnessKeys`), **[VoodooI2C](https://github.com/VoodooI2C/VoodooI2C)**, **[OpenIntelWireless](https://github.com/OpenIntelWireless)** e **[USBToolBox](https://github.com/USBToolBox/kext)**.

---

*Fornecido "como está", apenas para fins educacionais e de pesquisa. Faça backup dos seus dados e mantenha sempre um pendrive de resgate antes de alterar sua partição EFI.*
