# Central de Chamados — SmartCore AI com Delphi

Aplicação **FireMonkey (FMX)** de exemplo que usa o **SmartCore AI Component Pack**
para colocar IA dentro de um sistema Delphi. A tela mostra chamados de suporte e
a IA faz três tarefas sobre o chamado selecionado:

| Botão                | Componente                      | O que demonstra                                   |
|----------------------|---------------------------------|---------------------------------------------------|
| **Resumir**          | `agResumir` (`TAIChatAgent`)    | Resposta em texto, chegando aos poucos (streaming) |
| **Classificar**      | `agClassificar` (`TAIJSONAgent`)| Saída estruturada: categoria, prioridade e justificativa |
| **Sugerir resposta** | `agResponder` (`TAIChatAgent`)  | A IA chama uma função Delphi (`consultar_cliente`) |

Projeto de exemplo do e-book **"SmartCore AI com Delphi — Guia Técnico"**, fornecido
aos clientes com contrato de manutenção ativo.

---

## Requisitos

- **RAD Studio 13 Florence, Update 2** (13.2).
- **SmartCore AI Component Pack 1.1**, instalado pelo GetIt
  (*Tools > GetIt Package Manager*).
- Para rodar sem chave paga: **[Ollama](https://ollama.com)** instalado e o modelo
  padrão baixado:

```bash
ollama pull qwen3:4b-instruct
```

## Como executar

1. Abra `src\CentralChamados.dproj` no Delphi.
2. Pressione **F9**.
3. Escolha um chamado na lista e clique em **Resumir**, **Classificar** ou
   **Sugerir resposta**.

O provedor inicial é o **Ollama**, que roda na sua máquina e não pede chave.

## Onde está cada coisa

```
src/
├── CentralChamados.dpr / .dproj   # Projeto FMX
├── Principal.pas / .fmx           # Formulário, com os componentes do SmartCore AI
├── Chamados.Modelo.pas            # Tipos de negócio (cliente, chamado, classificação)
└── Chamados.Repositorio.pas       # Dados de exemplo em memória
```

As units `Chamados.*` são a "regra de negócio" e **não conhecem o SmartCore AI**.
Tudo o que é IA está no formulário.

Abra `Principal.fmx` no designer e selecione cada componente para ver, no
Object Inspector, o que foi configurado:

- **`AIConnection1`** (`TAIConnection`) — `DriverName` define o provedor.
- **`agResumir`, `agClassificar`, `agResponder`** — `Instructions` traz o papel da
  IA em cada tarefa; `Options.Temperature`, `Stream` e os eventos completam a
  configuração.

No código (`Principal.pas`) fica só o que muda em tempo de execução: o provedor
e o modelo escolhidos na tela, o texto do chamado enviado como *prompt* e o
tratamento das respostas.

## Trocando de provedor

Escolha o provedor na caixa **Provedor**. O campo **Modelo** é preenchido com o
modelo padrão do driver e pode ser alterado.

| Provedor | Variável de ambiente da chave | Modelo padrão do driver   |
|----------|-------------------------------|---------------------------|
| Ollama   | (não precisa)                 | `qwen3:4b-instruct`       |
| Gemini   | `GEMINI_API_KEY`              | `gemini-3.5-flash-lite`   |
| OpenAI   | `OPENAI_API_KEY`              | `gpt-5-nano`              |
| Claude   | `ANTHROPIC_API_KEY`           | `claude-sonnet-5-5`       |

### Chave de API: nunca no código

O projeto **não guarda chave nenhuma**. Quando `AIConnection1.Params.APIKey` está
vazio, o SmartCore AI lê a variável de ambiente do provedor. Para definir a
variável no Windows (vale para os programas abertos depois disso):

```bash
setx GEMINI_API_KEY "sua-chave-aqui"
```

Feche e abra o Delphi depois de definir a variável.

> [!WARNING]
> Não digite a chave no Object Inspector: ela seria gravada no `Principal.fmx` e
> acabaria no controle de versão.

## Privacidade

Com o **Ollama**, o texto dos chamados não sai da sua máquina. Com um provedor de
nuvem, o texto do chamado e os dados devolvidos por `consultar_cliente` são
enviados ao provedor. Avalie isso antes de usar dados reais de clientes.

## Suporte

Dúvidas sobre este material: **suporte@embarcadero.com.br**
