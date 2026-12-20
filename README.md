# RPG Fichas — app Flutter

Cliente desktop (Windows/Linux) e mobile (Android) do RPG Fichas. É um app
local-first: as fichas ficam em SQLite no dispositivo e os catálogos são os
JSONs autorais de [`json/`](json/), empacotados como assets somente leitura.

Este diretório é o projeto inteiro: código (`lib/`), catálogos (`json/`),
documentação (`docs/`), o app web legado (`web/`) e a configuração das
plataformas (`android/`, `linux/`, `windows/`). O projeto Flutter fica na raiz
do repositório, junto da infraestrutura de git (`.git/`, `.github/`,
`.githooks/`, `.gitignore`, `.gitmessage`).

## Estado atual

Implementação funcional da experiência desktop (réplica do app web):

- Dashboard "Minhas fichas" — criar, acessar, exportar (JSON) e excluir.
- Geração aleatória de ficha por nível e exportação para PDF.
- Ficha completa com as 15 seções + barras de vida/sanidade, escudo de
  defesa, dados de atributo, trilha paranormal e sumário lateral flutuante.
- Catálogos carregados de `json/` com pickers (armas, proteções, rituais,
  poderes, habilidades e itens), com os mesmos filtros do web.
- Persistência em SQLite via Drift; autosave com debounce de 600 ms.
- Vida e sanidade máximas acompanham o nível; capacidade de carga pode ser
  ajustada na ficha.

## Como rodar

```bash
flutter pub get
flutter run -d linux     # ou windows
flutter run -d <device>  # Android
```

Plataformas geradas: `android`, `linux` e `windows`. iOS/macOS ficam fora desta
entrega porque exigem toolchain Apple.

## Instalar no Linux

Baixe da release o `.deb` (Debian/Ubuntu) ou o `.rpm` (Fedora/RHEL):

```bash
sudo apt install ./rpg-fichas_<versao>_amd64.deb
sudo dnf install ./rpg-fichas-<versao>-1.x86_64.rpm
```

O app fica em `/opt/rpg-fichas`, com o comando `rpg-fichas` e entrada no menu.

## Comandos

```bash
flutter analyze
flutter test
dart run build_runner build --delete-conflicting-outputs  # codegen do Drift
dart format .
```

## Pré-requisitos de build

- **Linux:** `clang`, `cmake`, `ninja-build`, `pkg-config`, `libgtk-3-dev`,
  `build-essential`.
- **Windows:** Visual Studio 2022 com o workload *Desktop development with C++*.

Os valores automáticos da ficha são PV `10 + (Vigor x nível)`, SAN `10 + (Presença x nível)`, perícias treinadas `3 + Intelecto` e Carga `Força x 5`, sem bônus de perfil. Ao subir de nível, PV e SAN máximos aumentam pelo Vigor e Presença atuais, respectivamente; os valores atuais também recebem esse aumento se os campos estiverem no modo automático. A Defesa automática continua sendo `5 + Agilidade` e o bônus de proteções. Toda ficha deve escolher um perfil; a habilidade correspondente, incluindo seu efeito de `perfis.json`, é adicionada automaticamente. Analista possui marcadores de análise de 0 a 4, Executor possui uma barra de Ímpeto com 5 espaços e Vigilante não possui recurso adicional. A tabela de progressão de níveis 1 a 20 está em `json/progressao_niveis.json` e é exibida como referência na ficha. O contador informa slots de habilidades usados e livres, mas não impede registrar habilidades além dos slots nem limita a escolha a um Tier específico; os demais campos da ficha também podem ser preenchidos sem bloqueios de progressão. No nível 1, as perícias começam em Dado d4. Cada origem aplica as perícias listadas como Treinado e concede sua habilidade, sem aumentar o limite de perícias; a origem Amnésico informa que as duas perícias são escolhidas pelo Mestre. Artes é associada a Intelecto. As habilidades de origem são sincronizadas pelo backend ao salvar a ficha. Cada poder paranormal adquirido aumenta o NEX em 5 pontos percentuais e reduz a SAN atual em 1, sem alterar o nível de personagem. Os graus de pré-requisito exigem um poder anterior a menos do mesmo elemento (grau 1 não exige poder prévio); poderes variáveis usam o elemento selecionado no filtro. Os efeitos e bônus de afinidade ficam descritos nos cartões, e o bônus de afinidade recebe destaque quando corresponde à afinidade escolhida.
