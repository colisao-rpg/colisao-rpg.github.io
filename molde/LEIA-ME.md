# Molde do criador de token

O criador (`criador.html`) monta o token juntando imagens PNG em camadas.
Tudo que ele mostra vem de `catalogo.json` e das imagens desta pasta. Para trocar o molde não precisa mexer no código.

## Estado atual
Hoje o catálogo tem só o corpo (`corpo-molde.png`): o molde do personagem, já isolado e sem fundo. As outras categorias (roupa, cabelo, arma, cabeça...) entram quando os desenhos ficarem prontos, sempre desenhados por cima desse corpo, no mesmo quadro.

## Como são os desenhos
- PNG com fundo transparente, todos do mesmo tamanho (hoje 512 x 512 pixels).
- Vista de cima, no mesmo ângulo do corpo-molde.
- Todas as peças ocupam o mesmo quadro e ficam no lugar certo uma sobre a outra (cabelo no lugar da cabeça, arma na mão).
- O personagem inteiro cabe no quadro; o token é cortado em círculo na mesa, então deixe o rosto e o centro bem visíveis.

## Peças que mudam de cor
Se uma categoria tem `"tingivel": true`, o criador pinta a peça com a cor escolhida.
Para o relevo continuar bonito, desenhe essas peças em tons de cinza claro (o tom mais claro perto de #F6F6F6, sombras em cinza mais escuro, contornos escuros). A cor é multiplicada sobre o desenho: um cinza médio escurece a cor escolhida.
Peças com `"tingivel": false` (armas, por exemplo) aparecem exatamente como foram desenhadas.

## catalogo.json
- `tamanho`: lado do quadro, em pixels.
- `provisorio`: `true` mostra o aviso "peças de teste". Troque para `false` quando os desenhos forem os definitivos.
- `categorias`: cada uma tem `id`, `nome`, `z` (ordem das camadas: menor fica embaixo), `opcional` (permite "nenhum"), `tingivel`, `paleta` (cores de atalho), `corPadrao`, `padrao` (peça que já vem marcada) e `opcoes`.
- `opcoes`: cada uma tem `id`, `nome` e `arquivo` (caminho da imagem, por exemplo `molde/cabelo-longo.png`).

Para acrescentar uma peça: ponha o PNG na pasta e uma linha nova em `opcoes`.
Para acrescentar uma categoria (por exemplo "Acessório"): copie um bloco de `categorias` e escolha um `z`.

## Importante ao trocar peças
A "receita" de cada personagem guarda o `id` da categoria e da peça. Se uma peça mudar de `id` ou for removida, os tokens já montados continuam com a imagem salva, mas ao reabrir no criador essa escolha volta para o padrão.

## Peças militares (v3)
Calça, botas, camisa, cabelo e cabeça (3 opções cada), geradas sobre `corpo-molde.png`.
Opção com `"tingivel": false` (ex.: camuflados) mantém as cores próprias e esconde a paleta.
Para remover uma peça ruim: apague a opção em `catalogo.json` (e o PNG).
