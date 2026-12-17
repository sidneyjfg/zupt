# Publicar o Zupt na Play Store

## O que já está pronto
| Item | Arquivo |
|---|---|
| Pacote para enviar | `build/app/outputs/bundle/release/app-release.aab` (com anúncios de TESTE) |
| Identificador | `com.zupt.game` (não muda depois do primeiro envio) |
| Chave de envio | `D:\Projetos\zupt-keys\` — **faça backup fora deste PC** |
| Ícone 512 | `docs/loja/icone-512.png` |
| Banner 1024x500 | `docs/loja/banner-1024x500.png` |
| Capturas | `docs/loja/capturas/` |
| Política e termos (web) | `docs/site/privacidade.html` e `termos.html` |

## O que só você pode fazer, em ordem
1. **Conta Play Console** (taxa única de US$ 25) e verificação de identidade.
2. **Link da política** (a Play exige). O site sai do branch `gh-pages` do repositório:
   - https://sidneyjfg.github.io/zupt/privacidade.html
   - https://sidneyjfg.github.io/zupt/termos.html
   - Se der erro 404: GitHub > Settings > Pages > branch `gh-pages`, pasta `/`.
   - O AdMob pede depois um `app-ads.txt` na raiz do domínio: crie o repositório `sidneyjfg.github.io`
     e coloque nele o arquivo com a linha que o AdMob mostrar.
3. **Conta AdMob**: criar o app, um bloco *intersticial* e um *premiado*.
   - Trocar o id do app em `android/app/src/main/AndroidManifest.xml`.
   - Gerar o pacote com os blocos reais:
     `flutter build appbundle --dart-define=ADMOB_INTERSTITIAL=ca-app-pub-... --dart-define=ADMOB_REWARDED=ca-app-pub-...`
   - Em *Privacidade e mensagens*, criar a mensagem de consentimento (GDPR).
   - Não clique nos seus próprios anúncios reais: o AdMob suspende a conta. Para testar, use os ids de teste.
4. **Perfil de pagamentos** (para vender gemas) e, no app, criar 4 produtos consumíveis:
   `gems_20`, `gems_60`, `gems_150`, `gems_400`, com os preços que quiser. Eles só aparecem no app
   depois de enviar o primeiro pacote a uma faixa de teste.
5. **Teste fechado**: contas pessoais novas precisam de um teste fechado antes da produção
   (hoje, cerca de 12 testadores por 14 dias; confirme o número na Play Console).

## Ficha da loja
**Nome:** Zupt: Bolinhas na Trilha

**Descrição curta:** Aperte a cor certa antes que as bolinhas cheguem. 500 fases e modo arcade!

**Descrição completa:**
As bolinhas descem pela trilha e só você pode pará-las. Toque na cor da bolinha da frente, o canhão
dispara, o tiro percorre a trilha e... zupt!

• 500 fases em 10 cenários, do campo ao espaço
• Uma novidade a cada 50 fases: gelo, cores escondidas, camaleões, duas cores e mais
• Fases contra o relógio
• Modo arcade sem fim, cada vez mais rápido
• Bomba, câmera lenta, coringa e vida extra
• Missões diárias, semanais e mensais, presente diário e baú de estrelas
• Modo daltônico com um símbolo por cor
• Jogue sem internet

O jogo é gratuito, com anúncios e compras opcionais.

**Categoria:** Jogos > Casual

## Formulários
**Contém anúncios:** sim. **Compras no app:** sim.

**Público-alvo:** 13 anos ou mais (incluir menores ativa as regras de Famílias, que mudam os anúncios).

**Classificação de conteúdo:** jogo casual, sem violência, sem apostas, sem conteúdo gerado por usuário,
com compras digitais.

**Segurança dos dados** (vem do AdMob; confira em
https://developers.google.com/admob/android/privacy/play-data-disclosure):
| Tipo | Coletado e compartilhado | Para quê |
|---|---|---|
| Localização aproximada (pelo IP) | sim | publicidade, análise, prevenção de fraude |
| Identificadores do dispositivo (ID de publicidade) | sim | os mesmos |
| Interações no app | sim | os mesmos |
| Diagnóstico | sim | os mesmos |

Dados criptografados em trânsito: sim. Progresso do jogo fica só no aparelho e não conta como coleta.

**ID de publicidade:** declarar que o app usa (permissão `AD_ID`).

## Como o dinheiro chega até você
São duas fontes, com cadastros e pagamentos separados, os dois ligados à sua conta Google.

| | Anúncios | Compras de gemas |
|---|---|---|
| Onde cadastrar | admob.google.com | play.google.com/console (perfil de pagamentos) |
| Quanto fica com você | o valor que o AdMob repassa | o preço menos a taxa do Google (hoje 15% no primeiro US$ 1 milhão por ano no Brasil; o Google anunciou mudanças) |
| Quando paga | mensal, por volta do dia 21, ao passar de US$ 100 acumulados | mensal, por volta do dia 15 |
| O que pede | identidade, dados fiscais, conta bancária e um PIN enviado por carta | identidade, CPF/CNPJ e conta bancária |

Sem cadastro, nada é pago: hoje o app usa anúncios de teste, que não rendem.
Receber do exterior conta como renda no Brasil (Carnê-Leão); confirme com um contador.
