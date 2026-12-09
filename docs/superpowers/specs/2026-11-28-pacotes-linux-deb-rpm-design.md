# Pacotes Linux (.deb e .rpm) — design

**Data:** 2026-11-28
**Status:** aprovado

## Intenção

Distribuir o app Linux também como pacotes instaláveis, gerados pelo job
`linux` do `.github/workflows/build.yml` e anexados à release do GitHub,
sem substituir o `.tar.gz` que já existe.

## Objetivos

- Gerar `.deb` (amd64) e `.rpm` (x86_64) a partir de
  `build/linux/x64/release/bundle`.
- Instalar o bundle em `/opt/rpg-fichas`, expor `/usr/bin/rpg-fichas`,
  registrar entrada no menu e ícone.
- Declarar as dependências de runtime corretas em cada formato.
- Usar a versão da tag `v*` quando houver tag; em `workflow_dispatch`, a
  versão do `pubspec.yaml` (sem o sufixo `+build`).

## Não-objetivos

- Hospedar repositório apt/dnf (`apt install rpg-fichas` a partir de URL).
- Arquiteturas além de x86_64.
- Assinatura de pacotes.
- Substituir o `.tar.gz`.

## Abordagens consideradas

1. **nfpm 2.49.0 (escolhida).** Binário único, baixado e pinado no CI, com
   um `nfpm.yaml` declarativo que gera os dois formatos da mesma árvore.
   Dependências por formato via `overrides`. Menos duplicação.
2. **dpkg-deb + rpmbuild.** Só ferramentas nativas do runner, mas exige
   script de staging, `DEBIAN/control` e um `.spec` separados; mais
   manutenção para o mesmo resultado.

## Decisões

- `packaging/linux/nfpm.yaml` descreve os dois pacotes.
- `packaging/linux/rpg-fichas.desktop` registra o app no menu, com
  `StartupWMClass=com.rpgfichas.app_flutter` (id definido em
  `linux/CMakeLists.txt`).
- Ícone: `assets/icons/icon-512.png` em
  `/usr/share/icons/hicolor/512x512/apps/rpg-fichas.png`.
- `.deb`: `Depends: libgtk-3-0t64 | libgtk-3-0, liblzma5t64 | liblzma5`
  para cobrir Ubuntu 22.04 e 24.04+.
- `.rpm`: `Requires: gtk3, xz-libs` (Fedora/RHEL).
- `packaging/linux/build-packages.sh` entra na raiz do repositório e
  chama o nfpm, porque o nfpm resolve `src` relativo ao diretório atual —
  não ao arquivo de configuração.
- CI publica um artefato `rpg-fichas-linux-packages` com os dois arquivos;
  o job `release` já baixa tudo que casa com `rpg-fichas-*`.
- Versão: tag `vX.Y.Z` → `X.Y.Z`; sem tag → `version` do `pubspec.yaml`.
  O nfpm converte pré-release `1.0.0-beta.1` para `1.0.0~beta.1`.

## Restrições

- `nfpm` deve ser executado a partir da raiz do repositório.
- O step de empacotamento depende de `flutter build linux --release` já
  ter rodado.
- O runner Ubuntu já tem `ar`/`tar` para inspeção; `rpm` pode ser
  instalado se necessário para validar o `.rpm`.
