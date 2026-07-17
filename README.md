# Prancheta — Futebol Simulado

[Jogar a versão mais recente](https://edulongodevgeo.github.io/prancheta/)

Aplicativo Flutter mobile-first que simula uma partida automática de futebol 11 contra 11 em dois tempos de 15 segundos.

## Como jogar

1. Na tela inicial, escolha Amarelos ou Azuis.
2. Dê uma nota de 0 a 100 para cada jogador ou use os atalhos e o sorteio.
3. Toque em **Ir para o jogo**.
4. Na tela da partida, toque em **Jogar** e acompanhe a simulação.

As notas afetam velocidade, qualidade dos passes e chutes e a chance de vencer disputas de bola.

## Executar

```sh
flutter pub get
flutter run
```

Para gerar um APK, configure o Android SDK e execute `flutter build apk`.

## Publicação web

Todo envio para a branch `main` executa a análise do código e os testes, gera o
Flutter Web e publica automaticamente no GitHub Pages. O andamento pode ser
acompanhado na aba **Actions** do repositório.
