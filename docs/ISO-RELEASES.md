# ISO e Releases — FoxOS

A ISO do FoxOS é gerada **direto no GitHub** pelo workflow
`.github/workflows/build-iso.yml` (GitHub Actions) e publicada na
página de **Releases** do repositório. Não é preciso compilar no seu
notebook.

> ⚠️ Honestidade: o workflow e o script de build foram escritos e
> validados em sintaxe, mas **nenhuma ISO foi gerada ainda** — nem no
> GitHub nem localmente. A primeira release vai ser o primeiro teste
> real do build completo (ver "Se o workflow falhar").

## Como gerar uma release com ISO

### Opção A — por tag (recomendado)

```bash
git tag v0.4.1
git push origin v0.4.1
```

O push da tag dispara o workflow `build-iso` sozinho. A versão da ISO
vem da tag: `v0.4.1` gera `out/foxos-0.4.1-amd64.iso`.

Use a próxima versão seguindo o `VERSION` do repo (hoje `0.4.0`):
a primeira release pode ser `v0.4.1` (ou `v0.5.0` se for a fase 5).

### Opção B — manual (sem criar tag antes)

1. GitHub → repositório FoxOS → aba **Actions** → workflow **build-iso**
   → **Run workflow**.
2. Informe a tag (ex.: `v0.4.1`) e, se quiser, marque **pre-release**.
3. O workflow cria a tag e a release sozinho.

## Onde a ISO aparece

- **Releases:** `https://github.com/pp4ppphelipe88/FoxOS/releases`
  → release `FoxOS v0.4.1` → arquivos `foxos-0.4.1-amd64.iso` e
  `SHA256SUMS` (confira o checksum antes de usar).
- **Artefato do workflow (backup):** na aba **Actions**, na execução do
  `build-iso`, em **Artifacts** → `foxos-iso` (fica 7 dias). Serve para
  baixar a ISO mesmo se a publicação da release falhar.

## Baixar e testar em VM

```bash
# conferir o checksum
sha256sum -c SHA256SUMS

# boot em VM UEFI (QEMU + OVMF; ver installer/README.md)
qemu-system-x86_64 -enable-kvm -m 8192 -smp 4 \
  -cdrom foxos-0.4.1-amd64.iso -boot d \
  -drive if=pflash,format=raw,readonly=on,file=/usr/share/OVMF/OVMF_CODE_4M.fd \
  -drive if=pflash,format=raw,file=/tmp/OVMF_VARS_4M.fd
```

Ou, com a ISO já no repo local: `make vm` (usa o nome da ISO do
`VERSION` atual).

Checklist do que testar: `docs/TESTING-LOQ.md` e
`installer/README.md` (instalação via Calamares).

## Quanto tempo leva / quanto custa

| Item | Valor |
|---|---|
| Tempo de build | 20–60 min (debootstrap + ~4–6 GB de pacotes + squashfs xz) |
| Timeout do job | 6 h (`timeout-minutes: 360`) — folga grande, mas o build não pode travar |
| Minutos Actions (plano free) | 2.000 min/mês; cada build consome 20–60 min |
| Disco do runner | ~14 GB livres; o workflow apaga caches de ferramentas antes do build |
| Tamanho da ISO | precisa ser **< 2 GiB** (limite por arquivo de release do GitHub) |

## Se o workflow falhar

Abra a execução em **Actions → build-iso** e veja em qual passo parou:

| Falha | Causa provável | O que fazer |
|---|---|---|
| `Instalar dependencias` | apt instável / rede | Re-execute o workflow (Re-run jobs) |
| `Build da ISO` — `debootstrap` | rede ou espelho Ubuntu fora | Re-execute; se persistir, troque o espelho em `build/build-iso.sh` |
| `Build da ISO` — disco cheio | chroot + squashfs + ISO passam de ~14 GB | Veja "ISO maior que 2 GiB" abaixo; reduza `build/packages.txt` |
| `Build da ISO` — `grub-mkrescue` | falta pacote grub no runner | O workflow já instala `grub-common grub-pc-bin grub-efi-amd64-bin`; se falhar, abra uma issue com o log |
| `Verificar tamanho` — ISO > 2 GiB | pacotes demais (NVIDIA + firmware) | Veja abaixo |
| `Publicar release` — 403 | `GITHUB_TOKEN` sem `contents: write` | O workflow já define `permissions: contents: write`; se o repo tiver restrição de Actions em Settings → Actions → General, libere |
| Workflow nem aparece / não dispara | arquivo `.github/workflows/build-iso.yml` ausente no `main` | O app do GitHub usado para subir arquivos **bloqueia escrita em `.github/workflows`** (403 visto antes no `check.yml`). Adicione o arquivo pela interface web — ver "Adicionar o workflow manualmente" |

### ISO maior que 2 GiB

O GitHub não aceita asset de release acima de 2 GiB. Opções, nesta ordem:

1. **Enxugar `build/packages.txt`** (tirar pacotes pesados que a Fox
   Store instala depois, ex.: jogos/ferramentas opcionais) e gerar outra
   tag.
2. **Baixar a ISO pelo artefato** da execução (aba Actions → Artifacts
   → `foxos-iso`, limite maior) e distribuir por outro lugar.
3. **Dividir a ISO** (`split -b 1900M`) e publicar as partes — funciona,
   mas é chato de remontar (`cat x* > foxos.iso`); só se as opções
   1–2 não resolverem.

### Adicionar o workflow manualmente

Se o upload pelo conector falhar com 403 em `.github/workflows/`:

1. GitHub → FoxOS → **Add file → Create new file**.
2. Caminho: `.github/workflows/build-iso.yml` (e, se faltar,
   `.github/workflows/check.yml`).
3. Cole o conteúdo do arquivo local (mesmo caminho em
   `~/workspace/foxos/`) e faça **Commit directly to the main branch**.
4. Depois disso, as próximas alterações via conector continuam bloqueadas
   nessa pasta — o fluxo normal é editar pela web.

## Alternativa — build local + upload manual

Se o Actions não for viável (sem minutos, ISO grande, etc.):

```bash
git clone https://github.com/pp4ppphelipe88/FoxOS.git
cd FoxOS
sudo apt-get install -y debootstrap squashfs-tools xorriso \
  grub-common grub-pc-bin grub-efi-amd64-bin mtools dosfstools
sudo ./build/build-iso.sh        # gera out/foxos-<versao>-amd64.iso
# publicar:
gh release create v0.4.1 out/*.iso --generate-notes
# (sem gh: Releases → Draft a new release → arraste a ISO)
```

## Arquivos envolvidos

- `.github/workflows/build-iso.yml` — workflow (tag `v*` + manual).
- `.github/workflows/check.yml` — checagem rápida (`make check`) em
  push/PR (não gera ISO).
- `build/build-iso.sh` — build real; versão via `FOXOS_VERSION` ou
  arquivo `VERSION`; ISO via `grub-mkrescue` (BIOS + UEFI).
- `build/packages.txt` — pacotes que entram na ISO.
