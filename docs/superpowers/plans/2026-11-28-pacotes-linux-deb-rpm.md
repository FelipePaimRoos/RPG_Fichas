# Pacotes Linux (.deb e .rpm) — plano de implementação

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Gerar `.deb` e `.rpm` do app Linux no job `linux` do `build.yml` e anexá-los à release.

**Architecture:** Um `nfpm.yaml` declara conteúdo, dependências e metadados dos dois formatos. Um script em `packaging/linux/` entra na raiz do repositório e chama o nfpm (ele resolve `src` relativo ao CWD). O workflow define a versão, instala o nfpm pinado e publica um artefato com os dois pacotes, que o job `release` já coleta via `rpg-fichas-*`.

**Tech Stack:** Flutter 3.50.1, nfpm 2.49.0, GitHub Actions, dpkg/rpm.

**Spec:** `docs/superpowers/specs/2026-11-28-pacotes-linux-deb-rpm-design.md`

## Global Constraints

- nfpm **2.49.0**, baixado de `https://github.com/goreleaser/nfpm/releases/download/v2.49.0/nfpm_2.49.0_Linux_x86_64.tar.gz`.
- nfpm sempre executado a partir da raiz do repositório.
- Instalação em `/opt/rpg-fichas`; binário exposto em `/usr/bin/rpg-fichas`.
- `.deb` amd64; `.rpm` x86_64.
- Versão: tag `vX.Y.Z` → `X.Y.Z`; sem tag → `version` do `pubspec.yaml` sem `+build`.
- Dependências deb: `libgtk-3-0t64 | libgtk-3-0`, `liblzma5t64 | liblzma5`.
- Dependências rpm: `gtk3`, `xz-libs`.
- Não remover o `.tar.gz` nem o artefato `rpg-fichas-linux-x64`.

## Review Focus

- App instalado em `/opt` via symlink deve achar `lib/` e `data/` (`$ORIGIN`).
- Ubuntu 24.04 renomeou GTK/lzma para `*t64`; o deb precisa instalar nos dois.
- Janela GTK deve aparecer associada ao `.desktop` (X11 e Wayland).
- Tag pré-release (`v1.0.0-beta.1`) deve virar versão válida nos dois formatos.
- Execução manual (`workflow_dispatch`) sem tag deve usar a versão do `pubspec.yaml`.

---

### Task 1: Metadados e script de empacotamento

**Files:**
- Create: `packaging/linux/nfpm.yaml`
- Create: `packaging/linux/rpg-fichas.desktop`
- Create: `packaging/linux/build-packages.sh`

**Interfaces:**
- Produces: `packaging/linux/build-packages.sh [saida]` — gera `rpg-fichas_<versao>_amd64.deb` e `rpg-fichas-<versao>-1.x86_64.rpm` em `dist/` (ou no diretório informado). Lê `VERSION` do ambiente; se ausente, usa o `pubspec.yaml`.
- Produces: `packaging/linux/nfpm.yaml`, consumido pelo script.

- [ ] **Step 1: Criar `packaging/linux/rpg-fichas.desktop`**

```ini
[Desktop Entry]
Type=Application
Name=RPG Fichas
GenericName=Fichas de Personagem
Comment=Fichas de personagem para RPG de mesa
Exec=rpg-fichas
Icon=rpg-fichas
Terminal=false
Categories=Game;RolePlaying;
Keywords=rpg;ficha;personagem;
StartupWMClass=com.rpgfichas.app_flutter
```

- [ ] **Step 2: Criar `packaging/linux/nfpm.yaml`**

```yaml
name: rpg-fichas
arch: amd64
platform: linux
version: ${VERSION}
section: games
priority: optional
maintainer: Ed Ferreira <eduardoodferreiradev@gmail.com>
description: |
  Fichas de personagem para RPG de mesa.
vendor: RPG Fichas
homepage: https://github.com/FelipePaimRoos/RPG_Fichas
contents:
  - src: ./build/linux/x64/release/bundle/
    dst: /opt/rpg-fichas
  - src: /opt/rpg-fichas/rpg_fichas
    dst: /usr/bin/rpg-fichas
    type: symlink
  - src: ./packaging/linux/rpg-fichas.desktop
    dst: /usr/share/applications/rpg-fichas.desktop
  - src: ./assets/icons/icon-512.png
    dst: /usr/share/icons/hicolor/512x512/apps/rpg-fichas.png
depends:
  - libgtk-3-0t64 | libgtk-3-0
  - liblzma5t64 | liblzma5
overrides:
  rpm:
    depends:
      - gtk3
      - xz-libs
```

- [ ] **Step 3: Criar `packaging/linux/build-packages.sh`**

```bash
#!/usr/bin/env bash
# Gera os pacotes .deb e .rpm do app Linux. Requer nfpm no PATH.
# Uso: packaging/linux/build-packages.sh [diretorio-de-saida]
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
BUNDLE="$ROOT/build/linux/x64/release/bundle"
OUT="${1:-$ROOT/dist}"

if [[ ! -x "$BUNDLE/rpg_fichas" ]]; then
  echo "Bundle não encontrado em $BUNDLE. Rode 'flutter build linux --release' antes." >&2
  exit 1
fi

if [[ -z "${VERSION:-}" ]]; then
  VERSION="$(sed -nE 's/^version:[[:space:]]*([^+[:space:]]+).*/\1/p' "$ROOT/pubspec.yaml")"
fi

mkdir -p "$OUT"
OUT="$(cd "$OUT" && pwd)"
cd "$ROOT"

VERSION="$VERSION" nfpm package --config packaging/linux/nfpm.yaml --packager deb --target "$OUT"
VERSION="$VERSION" nfpm package --config packaging/linux/nfpm.yaml --packager rpm --target "$OUT"
```

Dar permissão de execução: `chmod +x packaging/linux/build-packages.sh`.

- [ ] **Step 4: Instalar o nfpm localmente (uma vez) e validar o desktop**

Run:
```bash
mkdir -p /tmp/nfpm && curl -sSfL \
  https://github.com/goreleaser/nfpm/releases/download/v2.49.0/nfpm_2.49.0_Linux_x86_64.tar.gz \
  | tar -xz -C /tmp/nfpm nfpm
install -m 0755 /tmp/nfpm/nfpm ~/.local/bin/nfpm
nfpm --version
desktop-file-validate packaging/linux/rpg-fichas.desktop
```
Expected: `2.49.0`; nenhuma saída do `desktop-file-validate` (exit 0).

- [ ] **Step 5: Buildar e gerar os pacotes**

Run:
```bash
flutter build linux --release
VERSION=0.1.0 packaging/linux/build-packages.sh
ls -1 dist
```
Expected: `rpg-fichas_0.1.0_amd64.deb` e `rpg-fichas-0.1.0-1.x86_64.rpm`.

- [ ] **Step 6: Conferir conteúdo e dependências**

Run:
```bash
rpm -qpR dist/*.rpm
rpm -qplv dist/*.rpm
ar p dist/*.deb control.tar.gz | tar -xzO ./control
ar p dist/*.deb data.tar.gz | tar -tzf -
```
Expected:
- `rpm -qpR`: `gtk3` e `xz-libs` (além de `rpmlib(...)`).
- `rpm -qplv` e `tar -tzf` incluem `/opt/rpg-fichas/rpg_fichas`, `/opt/rpg-fichas/lib/`, `/opt/rpg-fichas/data/`, `/usr/bin/rpg-fichas -> /opt/rpg-fichas/rpg_fichas`, `/usr/share/applications/rpg-fichas.desktop` e `/usr/share/icons/hicolor/512x512/apps/rpg-fichas.png`.
- Control do deb tem `Depends: libgtk-3-0t64 | libgtk-3-0, liblzma5t64 | liblzma5`.

- [ ] **Step 7: Validar pré-release**

Run:
```bash
VERSION=1.0.0-beta.1 packaging/linux/build-packages.sh dist-prerelease
ls -1 dist-prerelease
```
Expected: nomes com `1.0.0~beta.1` (nfpm troca `-` por `~`).

- [ ] **Step 8: Commit**

```bash
git add packaging/linux
git commit -m "build: adiciona empacotamento .deb e .rpm com nfpm"
```

---

### Task 2: Integrar no workflow

**Files:**
- Modify: `.github/workflows/build.yml` (job `linux`, depois do step `Empacotar`)

**Interfaces:**
- Consumes: `packaging/linux/build-packages.sh` da Task 1.
- Produces: artefato `rpg-fichas-linux-packages` contendo `dist/*.deb` e `dist/*.rpm`.

- [ ] **Step 1: Adicionar os steps ao job `linux`**

Logo após o step `Empacotar` (o do `tar -czf`), inserir:

```yaml
      - name: Definir versão dos pacotes
        id: version
        shell: bash
        run: |
          if [[ "${GITHUB_REF}" == refs/tags/v* ]]; then
            VERSION="${GITHUB_REF_NAME#v}"
          else
            VERSION="$(sed -nE 's/^version:[[:space:]]*([^+[:space:]]+).*/\1/p' pubspec.yaml)"
          fi
          echo "VERSION=$VERSION" >> "$GITHUB_ENV"
          echo "Empacotando versão $VERSION"

      - name: Instalar nfpm
        run: |
          curl -sSfL \
            https://github.com/goreleaser/nfpm/releases/download/v2.49.0/nfpm_2.49.0_Linux_x86_64.tar.gz \
            | tar -xz -C /tmp nfpm
          sudo install -m 0755 /tmp/nfpm /usr/local/bin/nfpm

      - name: Gerar .deb e .rpm
        run: packaging/linux/build-packages.sh

      - uses: actions/upload-artifact@v4
        with:
          name: rpg-fichas-linux-packages
          path: dist/*
          if-no-files-found: error
```

- [ ] **Step 2: Validar o YAML e simular o step de versão**

Run:
```bash
python3 -c "import yaml; yaml.safe_load(open('.github/workflows/build.yml'))"
GITHUB_REF=refs/heads/ed GITHUB_REF_NAME=ed bash -c '
  if [[ "${GITHUB_REF}" == refs/tags/v* ]]; then
    VERSION="${GITHUB_REF_NAME#v}"
  else
    VERSION="$(sed -nE "s/^version:[[:space:]]*([^+[:space:]]+).*/\1/p" pubspec.yaml)"
  fi
  echo "VERSION=$VERSION"'
GITHUB_REF=refs/tags/v1.2.3 GITHUB_REF_NAME=v1.2.3 bash -c 'echo "${GITHUB_REF_NAME#v}"'
```
Expected: YAML sem erro; `VERSION=0.1.0` no primeiro caso; `1.2.3` no segundo.

- [ ] **Step 3: Rodar o script como o CI roda (sem VERSION no ambiente)**

Run:
```bash
env -u VERSION packaging/linux/build-packages.sh dist-ci
ls -1 dist-ci
```
Expected: pacotes com versão `0.1.0` (lida do `pubspec.yaml`).

- [ ] **Step 4: Commit**

```bash
git add .github/workflows/build.yml
git commit -m "ci: publica .deb e .rpm na release linux"
```

---

### Task 3: Documentar instalação

**Files:**
- Modify: `README.md`
- Modify: `docs/arquitetura-flutter-mvvm.md` (tabela `build.yml — artefatos`, perto da linha 1058)

- [ ] **Step 1: Adicionar seção ao `README.md`**

Depois de "Como rodar" e antes de "Comandos":

```md
## Instalar no Linux

Baixe da release o `.deb` (Debian/Ubuntu) ou o `.rpm` (Fedora/RHEL):

```bash
sudo apt install ./rpg-fichas_<versao>_amd64.deb
sudo dnf install ./rpg-fichas-<versao>-1.x86_64.rpm
```

O app fica em `/opt/rpg-fichas`, com o comando `rpg-fichas` e entrada no menu.
```

- [ ] **Step 2: Atualizar a tabela de artefatos**

Na tabela do `build.yml`, trocar a linha do `linux` por:

```md
| `linux` | ubuntu | `rpg-fichas-linux-x64.tar.gz`, `rpg-fichas_<versao>_amd64.deb`, `rpg-fichas-<versao>-1.x86_64.rpm` |
```

E acrescentar em Observações:

```md
- Os pacotes Linux são gerados com `nfpm` 2.49.0; o `.deb` declara `libgtk-3-0t64 | libgtk-3-0` e o `.rpm` declara `gtk3`/`xz-libs`.
```

- [ ] **Step 3: Conferir os links e a formatação**

Run:
```bash
grep -n "Instalar no Linux" README.md
grep -n "rpg-fichas_<versao>_amd64.deb" docs/arquitetura-flutter-mvvm.md
```
Expected: as duas linhas aparecem.

- [ ] **Step 4: Commit**

```bash
git add README.md docs/arquitetura-flutter-mvvm.md
git commit -m "docs: instalação via .deb e .rpm no Linux"
```
