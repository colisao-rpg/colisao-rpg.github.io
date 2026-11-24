# COLISÃO RPG

Site de RPG de mesa para montar personagens, entrar em campanhas e organizar o arsenal.
Projeto acadêmico (A3 – banco de dados), feito por Kinitsu e Guilherme.

**Site:** https://colisao-rpg.github.io/

## O que dá para fazer

- **Criar conta e entrar** (abas *Entrar* / *Criar conta*). O login fica salvo no aparelho, então não precisa entrar toda vez.
- **Mudar o próprio nome:** clique no nome no topo de qualquer página.
- **Lobby** com três abas:
  - *Personagens:* lista, cria, salva (sobrescreve a ficha atual) e exclui, com confirmação dupla.
  - *Campanhas:* escolhe uma campanha para abrir, entra com um código de convite ou cria uma nova.
  - *Armas:* armas pessoais do jogador.
- **Página da campanha:** código de convite, membros, personagens, sair da campanha. Só o mestre pode excluí-la, e a exclusão vale para todos.
- **Ficha do personagem** em abas: *Atributos* (PV, RD, Humanidade, Fricção, Intelecto, Vigor, Motricidade), *Inventário* (14 posições) e *Descrição* (história e anotações). Aceita foto do personagem.
- Qualquer jogador cria campanha. Cada um só mexe no que é seu, e o mestre mexe livremente na própria campanha.

## Como funciona

| Parte | Tecnologia |
|---|---|
| Site | HTML, CSS e JavaScript puros (sem build), publicado no GitHub Pages |
| Banco de dados | Supabase (PostgreSQL) |
| Login | Supabase Auth (e-mail e senha) |
| Fotos | Supabase Storage (bucket `fotos-personagens`) |
| Permissões | Row Level Security (regras no próprio banco) |

O site usa apenas a chave pública (*publishable*) do Supabase. As regras de acesso ficam no banco, não no site.

## Arquivos

| Arquivo | Função |
|---|---|
| `index.html` | Tela de login e criação de conta |
| `lobby.html` | Personagens, campanhas e armas |
| `campanha.html` | Página de uma campanha (`?id=`) |
| `ficha.html` | Ficha do personagem |
| `comum.js` | Código compartilhado: conexão com o Supabase, login, avisos, janela de confirmação |
| `estilo.css` | Visual de todas as páginas |
| `fonte-titulo.woff2` | Fonte usada no site inteiro (Nocturna Serif) |
| `fundo.jpg` | Símbolo usado, camuflado, no fundo do login |
| `icone-*.png`, `apple-touch-icon.png`, `manifest.webmanifest` | Ícone do app e instalação no celular |

## Banco de dados

Tabelas: `jogadores`, `campanhas`, `campanha_jogadores`, `personagens`, `armas`, `personagem_armas`, `inventario`.

- Ao criar uma conta, um gatilho cria o jogador automaticamente.
- Cada campanha tem um código de convite de 6 caracteres, sorteado pelo banco.
- Funções chamadas pelo site: `entrar_na_campanha`, `sair_da_campanha`, `mover_personagem`, `personagens_da_campanha`.
- Os scripts SQL (`setup_supabase.sql` e as migrações) ficam fora deste repositório. O `setup_supabase.sql` recria as tabelas do zero, **apagando os dados**.

## Publicar uma mudança

1. Edite os arquivos.
2. Troque o número `?v=` nos links de `estilo.css` e `comum.js` nas quatro páginas HTML. Ele força o navegador a baixar a versão nova.
3. Envie para a branch `main`. O GitHub Pages republica em 1 a 2 minutos.

## Observações

- Nunca coloque a chave secreta (`service_role`) nem a senha do banco no site.
- O painel do Supabase (*Table Editor*) ignora as regras de permissão, porque entra como administrador.
- Para criar uma conta à mão: *Authentication → Users → Add user*, marcando *Auto Confirm User*.
