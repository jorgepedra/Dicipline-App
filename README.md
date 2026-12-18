# Status Window

**RPG de disciplina para a vida real.** Um app/jogo em Godot 4 com visual de janela de status de manhwa: tarefas e hábitos viram missões que dão XP, sobem de nível e evoluem seu personagem.

![Tela Hoje do Status Window](docs/screenshots/01-hoje.png)

## Sobre

O **Status Window** transforma sua rotina em um painel de RPG. Você cria tarefas e hábitos, conclui missões, ganha XP, sobe de nível e acompanha sua evolução em um calendário e em um diário com formatação. Tudo funciona offline, em português do Brasil, com salvamento automático local.

- **Engine:** Godot 4.7 (GDScript, sem C#)
- **Resolução base:** 1280×720, redimensionável (mínimo 1120×680)
- **Sem backend, login, multiplayer ou compras**

## Capturas

| Calendário (Mês) | Anotações com BBCode |
| --- | --- |
| ![Calendário mensal](docs/screenshots/02-calendario.png) | ![Anotações](docs/screenshots/03-anotacoes.png) |

## Funcionalidades

### Janela de status
- Nome, avatar (emoji), nível, classe e barra de XP animada.
- Sequência de dias em que você concluiu ao menos uma tarefa.
- Estatísticas: concluídas, XP total, taxa de conclusão, atrasadas e contagem por dificuldade.
- Títulos de classe que evoluem com o nível.
- Animação de **LEVEL UP** ao subir de nível.

### Hoje e tarefas
- Tarefas com título, descrição, emoji, dificuldade (Fácil, Médio, Difícil), data, hora e recorrência.
- Recorrências: **uma vez**, **diária**, **semanal** (dias da semana escolhidos) e **mensal** (dia do mês escolhido; se o mês não tiver o dia, vale o último dia).
- Status **pendente**, **concluída** e **atrasada**; tarefas de dias futuros não podem ser concluídas.
- Ao concluir, o cartão pisca em verde, o XP é somado, uma janela mostra a recompensa e o LEVEL UP aparece se o nível subir.
- **Desfazer** em até alguns segundos pelo aviso de recompensa ou pelo próprio cartão, enquanto a conclusão for do dia atual.
- Editar e excluir tarefas com confirmação. Excluir uma tarefa remove o XP ganho com ela e recalcula o nível.
- Tarefas de exemplo aparecem apenas no primeiro uso, quando ainda não existe save.

### Calendário
- Três visões navegáveis: **Dia**, **Semana** e **Mês**.
- Hoje fica destacado; dias com tarefas atrasadas ganham marcação própria.
- Células e colunas mostram indicadores das tarefas do dia.
- Painel lateral com as tarefas da data selecionada: concluir, desfazer, editar, excluir, criar tarefa no dia e abrir a anotação do dia.
- Navegação com botões anterior/próximo e botão **Hoje**.

### Anotações
- Anotações **gerais**, **do dia** e vinculadas a uma **tarefa**.
- Editor de BBCode com prévia formatada em tempo real.
- Formatação: **negrito**, *itálico*, <u>sublinhado</u>, destaque, cor do texto, tamanho, família de fonte, emojis, listas com marcadores e títulos.
- Barra de ferramentas: B, I, U, Destaque, Cor, Tamanho, Fonte, Emoji, Lista e Título.
- Busca simples por título e texto; a busca ignora as tags BBCode.
- Salvamento automático; nota de tarefa excluída vira nota geral para não perder o conteúdo.

### Configurações
- Nome e avatar do personagem.
- Som ligado/desligado (efeitos sonoros sintetizados, sem arquivos externos).
- Valores de XP por dificuldade (Fácil, Médio, Difícil).
- Tema de cor: Ciano, Roxo elétrico, Magenta, Verde neon e Amarelo.
- Fonte padrão do editor de anotações: Inter, Orbitron, Rajdhani ou JetBrains Mono.
- Exportar e importar o save em JSON.
- Apagar todos os dados com confirmação.

### Visual e interface
- Paleta neon: ciano `#00E5FF`, roxo `#A855F7`, magenta `#FF2E9A`, verde `#39FF14` e amarelo `#FFE600`.
- Fundo escuro animado com shader, partículas e scanlines.
- Painéis com cantos chanfirados, bordas luminosas e brilho pulsante.
- Transições com Tween; interface em português do Brasil.
- Layout responsivo em containers; a janela pode ser redimensionada.

## Como executar

1. Instale o **Godot 4.7** (testado na versão 4.7.2, renderizador GL Compatibility).
2. Abra o Godot, importe o arquivo `project.godot` desta pasta e pressione **F5**.
3. Ou rode pela linha de comando:

```bash
godot --path .
```

> **Observação:** as listas BBCode usam o formato do Godot 4.7: `[ul]` com um item por linha, sem `[*]`. Em versões anteriores do Godot, as listas não serão renderizadas do mesmo jeito.

## Como usar

- **Primeiro lançamento:** o app cria um save com quatro tarefas de exemplo para você testar.
- **Concluir:** clique em **CONCLUIR** no cartão da tarefa. O cartão pisca em verde e a janela de recompensa mostra o XP ganho.
- **Desfazer:** clique em **DESFAZER** na janela de recompensa ou no cartão concluído. Só funciona para conclusões registradas no dia atual.
- **Anotar:** use o ícone de nota no cartão, o botão de anotação do dia no calendário ou a aba **ANOTAÇÕES**. Selecione um trecho e use a barra de formatação para aplicar BBCode.
- **Configurar:** na aba **CONFIGURAÇÕES**, ajuste nome, avatar, som, XP, cor e fonte. Exporte o save para backup ou importe um arquivo `.json` exportado pelo app.
- **Recomeçar:** use **APAGAR TUDO** em Configurações. A ação pede confirmação e não pode ser desfeita.

## XP, níveis e títulos

Cada nível exige `100 + (nível − 1) × 50` XP:

| Nível | XP para o próximo | Título |
| --- | --- | --- |
| 1 | 100 | Iniciante |
| 2 | 150 | Aprendiz |
| 3 | 200 | Aprendiz |
| 4 | 250 | Disciplinado |
| 5 | 300 | Disciplinado |
| 6 | 350 | Guardião da Rotina |
| 7 | 400 | Guardião da Rotina |
| 8 | 450 | Guardião da Rotina |
| 9 | 500 | Mestre da Rotina |
| 10 | 550 | Mestre da Rotina |
| 11 | 600 | Mestre da Rotina |
| 12 | 650 | Lenda da Disciplina |
| 13 | 700 | Lenda da Disciplina |
| 14 | 750 | Lenda da Disciplina |
| 15 | 800 | Lenda da Disciplina |
| 16+ | 850 + … | Grão-Mestre do Tempo |

Valores padrão de XP: Fácil = 10, Médio = 25, Difícil = 50. O valor ganho fica registrado em cada conclusão; alterar a dificuldade de uma tarefa ou os valores em Configurações vale para as próximas conclusões, e desfazer devolve exatamente o XP registrado.

## Dados e backup

O progresso fica em um único arquivo JSON, salvo automaticamente após cada alteração:

- **Windows:** `%APPDATA%\Godot\app_userdata\Status Window\save_data.json`
- **Linux:** `~/.local/share/godot/app_userdata/Status Window/save_data.json`
- **macOS:** `~/Library/Application Support/Godot/app_userdata/Status Window/save_data.json`

O arquivo guarda personagem (`name`, `avatar`, `level`, `xp`, `total_xp`), configurações, tarefas, conclusões por tarefa/data (com o XP registrado) e anotações. Use **Exportar save** em Configurações para gerar uma cópia de backup e **Importar save** para restaurá-la. Um arquivo inválido é rejeitado sem alterar os dados atuais.

## Estrutura do projeto

```
.
├── project.godot            # Configuração da engine, autoloads e cena principal
├── icon.svg
├── assets/
│   └── fonts/               # Orbitron, Rajdhani, Inter, JetBrains Mono, Press Start 2P
├── autoload/
│   ├── game_state.gd        # Dados, regras de XP/níveis/recorrência, sinais e save JSON
│   ├── sfx.gd               # Efeitos sonoros sintetizados em AudioStreamWAV
│   └── ui_kit.gd            # Paleta neon, fontes, tema global e fábricas de controles
├── scenes/
│   ├── main.gd/.tscn        # Fundo animado, navegação por abas e orquestração de sinais
│   ├── status_window.gd/.tscn
│   ├── today_panel.gd/.tscn
│   ├── calendar_view.gd/.tscn
│   ├── notes_panel.gd/.tscn
│   ├── settings_panel.gd/.tscn
│   ├── task_editor.gd/.tscn
│   ├── task_card.gd/.tscn
│   ├── reward_popup.gd/.tscn
│   ├── level_up_overlay.gd/.tscn
│   ├── confirm_dialog.gd/.tscn
│   └── emoji_picker.gd/.tscn
├── ui/
│   ├── neon_panel.gd        # Painel neon com cantos chanfirados, brilho e flash verde
│   ├── xp_bar.gd            # Barra de XP com preenchimento animado
│   ├── avatar_frame.gd      # Moldura hexagonal do avatar
│   └── timeline_marker.gd   # Marcador de hora na visão Dia
├── shaders/
│   ├── backdrop.gdshader    # Gradiente, grade e brilho do tema
│   └── scanlines.gdshader   # Linhas de varredura sutis
├── utils/
│   └── date_util.gd         # Datas em texto ISO, cálculos de semana/mês e horários
├── docs/screenshots/        # Capturas usadas neste README
└── README.md
```

As cenas são montadas em código pelos scripts, e a comunicação acontece por sinais: `GameState` emite mudanças de dados e eventos (`task_completed`, `level_up`, `action_rejected` etc.), enquanto a `Main` conecta as telas, o editor, o aviso de recompensa, o LEVEL UP e o diálogo de confirmação.

## Tecnologia e decisões

- **Godot 4.7 + GDScript**, renderizador GL Compatibility.
- **Autoloads:** `GameState` (estado e regras), `Sfx` (áudio procedural) e `UiKit` (tema e paleta). `UiKit` aplica o tema em `get_tree().root`, e a troca de cor reconstrói o tema na hora.
- **Ocorrências derivadas:** as ocorrências do dia não são salvas separadamente; são calculadas a partir das tarefas, da recorrência e das conclusões registradas. Por isso, editar uma tarefa reflete imediatamente no calendário e no painel Hoje.
- **Save único em JSON** em `user://save_data.json`, sem banco de dados.
- **Sem assets de áudio externos:** os sons são notas senoidais geradas em tempo de execução.

## Fontes

As fontes em `assets/fonts/` são distribuídas sob a **SIL Open Font License 1.1**:

| Fonte | Uso |
| --- | --- |
| Orbitron | Títulos e logo |
| Rajdhani | Cabeçalhos e botões |
| Inter | Texto padrão da interface |
| JetBrains Mono | Relógio e números |
| Press Start 2P | Apoio visual (disponível no projeto) |
