unit Principal;

{
  Central de Chamados - exemplo do SmartCore AI Component Pack.

  A tela mostra chamados de suporte e usa IA para tres tarefas:

    Resumir          agResumir     (TAIChatAgent, resposta em streaming)
    Classificar      agClassificar (TAIJSONAgent, saida estruturada)
    Sugerir resposta agResponder   (TAIChatAgent que chama uma funcao Delphi)

  Os componentes de IA estao no proprio formulario: abra Principal.fmx e
  veja as propriedades Instructions, Options e os eventos de cada um no
  Object Inspector. Aqui no codigo fica so o que muda em tempo de execucao.

  A chave de API nao fica no projeto. Quando Params.APIKey esta vazio, o
  SmartCore AI le a variavel de ambiente do provedor (ex.: GEMINI_API_KEY).
}

interface

uses
  System.SysUtils, System.Types, System.UITypes, System.Classes,
  System.Variants, System.JSON, System.JSON.Serializers, System.Diagnostics,
  FMX.Types, FMX.Controls, FMX.Forms, FMX.Graphics, FMX.Dialogs,
  FMX.StdCtrls, FMX.Layouts, FMX.ListBox, FMX.Edit, FMX.Memo,
  FMX.Memo.Types, FMX.ScrollBox, FMX.Controls.Presentation,
  SmartCoreAI.Types, SmartCoreAI.Comp, SmartCoreAI.Mapping,
  SmartCoreAI.Driver.Models,
  // Cada unit de driver registra um provedor. Sem ela no uses, o nome
  // correspondente nao pode ser usado em AIConnection1.DriverName.
  SmartCoreAI.Driver.Ollama, SmartCoreAI.Driver.Gemini,
  SmartCoreAI.Driver.OpenAI, SmartCoreAI.Driver.Claude,
  Chamados.Modelo, System.JSON.Types, SmartCoreAI.Exceptions;

type
  TfrmPrincipal = class(TForm)
    layTopo: TLayout;
    lblProvedor: TLabel;
    cbProvedor: TComboBox;
    lblModelo: TLabel;
    edModelo: TEdit;
    btnTestar: TButton;
    lblStatus: TLabel;
    lbChamados: TListBox;
    layDetalhe: TLayout;
    lblAssunto: TLabel;
    lblCliente: TLabel;
    mmDescricao: TMemo;
    layAcoes: TLayout;
    btnResumir: TButton;
    btnClassificar: TButton;
    btnSugerir: TButton;
    btnCancelar: TButton;
    lblClassificacao: TLabel;
    mmResultado: TMemo;
    AIConnection1: TAIConnection;
    agResumir: TAIChatAgent;
    agClassificar: TAIJSONAgent;
    agResponder: TAIChatAgent;
    procedure FormCreate(Sender: TObject);
    procedure cbProvedorChange(Sender: TObject);
    procedure lbChamadosChange(Sender: TObject);
    procedure btnTestarClick(Sender: TObject);
    procedure btnResumirClick(Sender: TObject);
    procedure btnClassificarClick(Sender: TObject);
    procedure btnSugerirClick(Sender: TObject);
    procedure btnCancelarClick(Sender: TObject);
    procedure AgenteStarted(Sender: TObject);
    procedure AgentePartial(Sender: TObject; const AText: string;
      AKind: TAIProgressKind);
    procedure AgenteComplete(Sender: TObject; const AText: string;
      AKind: TAIProgressKind);
    procedure AgenteFinished(Sender: TObject; AOutput: TAIAgentResult);
    procedure AgenteError(Sender: TObject; AException: Exception);
    procedure AgenteCancelled(Sender: TObject);
    procedure agClassificarComplete(Sender: TObject; AJSONData: TJSONValue);
    procedure agResponderToolCall(Sender: TObject; AContext: TAIToolContext);
  private
    FAgenteAtual: TAICustomAgent;
    FChamadoEmAnalise: TChamado;
    FCronometro: TStopwatch;
    function ChamadoAtual: TChamado;
    function TextoDoChamado(AChamado: TChamado): string;
    function Ocupado: Boolean;
    function ChaveDisponivel: Boolean;
    procedure Executar(AAgente: TAICustomAgent; const APrompt: string);
    procedure AtualizarTela;
  public
    /// Funcao que a IA pode chamar. O atributo JsonInvokable publica o
    /// metodo como ferramenta: o nome e a descricao sao o que o modelo le
    /// para decidir quando usar.
    [JsonInvokable('consultar_cliente',
      'Retorna nome, plano e situação do contrato do cliente que abriu o chamado')]
    function ConsultarCliente(
      [JsonName('cliente_id')] AClienteId: Integer): TCliente;
  end;

var
  frmPrincipal: TfrmPrincipal;

implementation

{$R *.fmx}

uses
  System.TypInfo,
  Chamados.Repositorio;

procedure TfrmPrincipal.FormCreate(Sender: TObject);
var
  Chamado: TChamado;
begin
  // Saida estruturada: o JSON Schema e gerado a partir da classe Delphi.
  // A IA fica obrigada a devolver Categoria, Prioridade e Justificativa.
  agClassificar.Options.SetFormatJSONSchema(TClassificacao,
    'classificacao_chamado', 'Classificação de um chamado de suporte', True);

  for Chamado in Repositorio.Chamados do
    lbChamados.Items.AddObject(Chamado.Titulo, Chamado);

  cbProvedorChange(nil);
  lbChamados.ItemIndex := 0;
end;

procedure TfrmPrincipal.cbProvedorChange(Sender: TObject);
begin
  // Trocar de provedor e trocar o DriverName. O modelo padrao de cada
  // provedor vem do proprio driver, em Params.Model.
  AIConnection1.DriverName := cbProvedor.Items[cbProvedor.ItemIndex];
  edModelo.Text := AIConnection1.Params.Model;
  lblStatus.Text := Format('Provedor: %s   |   Endereço: %s',
    [AIConnection1.DriverName, AIConnection1.Params.BaseURL]);
end;

function TfrmPrincipal.ChamadoAtual: TChamado;
begin
  if lbChamados.ItemIndex < 0 then
    Exit(nil);
  Result := lbChamados.Items.Objects[lbChamados.ItemIndex] as TChamado;
end;

procedure TfrmPrincipal.lbChamadosChange(Sender: TObject);
var
  Chamado: TChamado;
  Cliente: TCliente;
begin
  Chamado := ChamadoAtual;
  if Chamado = nil then
    Exit;
  Cliente := Repositorio.BuscarCliente(Chamado.ClienteId);
  lblAssunto.Text := Chamado.Titulo;
  lblCliente.Text := Format('Cliente %d - %s', [Cliente.Id, Cliente.Nome]);
  mmDescricao.Text := Chamado.Descricao;
  lblClassificacao.Text := Chamado.ClassificacaoComoTexto;
  mmResultado.Lines.Clear;
  AtualizarTela;
end;

function TfrmPrincipal.TextoDoChamado(AChamado: TChamado): string;
begin
  Result :=
    'Chamado: ' + AChamado.Id.ToString + sLineBreak +
    'Código do cliente: ' + AChamado.ClienteId.ToString + sLineBreak +
    'Assunto: ' + AChamado.Assunto + sLineBreak +
    'Descrição: ' + AChamado.Descricao;
end;

function TfrmPrincipal.Ocupado: Boolean;
begin
  Result := (FAgenteAtual <> nil) and not FAgenteAtual.IsReady;
end;

procedure TfrmPrincipal.AtualizarTela;
var
  Livre: Boolean;
begin
  Livre := not Ocupado;
  btnResumir.Enabled := Livre and (ChamadoAtual <> nil);
  btnClassificar.Enabled := btnResumir.Enabled;
  btnSugerir.Enabled := btnResumir.Enabled;
  btnCancelar.Enabled := not Livre;
  btnTestar.Enabled := Livre;
  cbProvedor.Enabled := Livre;
  edModelo.Enabled := Livre;
  lbChamados.Enabled := Livre;
end;

function TfrmPrincipal.ChaveDisponivel: Boolean;
begin
  // O Ollama roda na propria maquina e nao pede chave.
  Result := SameText(AIConnection1.DriverName, 'Ollama') or
    not AIConnection1.Params.APIKey.IsEmpty;
  if not Result then
    ShowMessage(Format(
      'Para usar o provedor %s, defina a variável de ambiente %s com a ' +
      'sua chave de API e abra o programa novamente.',
      [AIConnection1.DriverName, AIConnection1.Params.ApiKeyEnvName]));
end;

procedure TfrmPrincipal.btnTestarClick(Sender: TObject);
var
  Resposta: string;
begin
  if not ChaveDisponivel then
    Exit;
  AIConnection1.TestConnection(Resposta);
  ShowMessage(AIConnection1.DriverName + ': ' + Resposta);
end;

procedure TfrmPrincipal.Executar(AAgente: TAICustomAgent; const APrompt: string);
begin
  if Ocupado or not ChaveDisponivel then
    Exit;

  agResumir.Model := edModelo.Text;
  agClassificar.Model := edModelo.Text;
  agResponder.Model := edModelo.Text;

  FAgenteAtual := AAgente;
  FChamadoEmAnalise := ChamadoAtual;
  mmResultado.Lines.Clear;
  FCronometro := TStopwatch.StartNew;

  // Cada acao e independente: comeca uma conversa nova, sem historico.
  AAgente.NewSession;

  // Execute e sincrono. Rodando em uma thread, a tela nao congela; os
  // eventos do agente voltam para a thread principal sozinhos, porque
  // AIConnection1.SynchronizeEvents e True.
  TThread.CreateAnonymousThread(
    procedure
    begin
      AAgente.Execute(APrompt);
    end).Start;
end;

procedure TfrmPrincipal.btnResumirClick(Sender: TObject);
begin
  Executar(agResumir, TextoDoChamado(ChamadoAtual));
end;

procedure TfrmPrincipal.btnClassificarClick(Sender: TObject);
begin
  Executar(agClassificar, TextoDoChamado(ChamadoAtual));
end;

procedure TfrmPrincipal.btnSugerirClick(Sender: TObject);
begin
  Executar(agResponder, TextoDoChamado(ChamadoAtual));
end;

procedure TfrmPrincipal.btnCancelarClick(Sender: TObject);
begin
  if FAgenteAtual <> nil then
    FAgenteAtual.Cancel;
end;

function TfrmPrincipal.ConsultarCliente(AClienteId: Integer): TCliente;
begin
  // Quem decide chamar este metodo e a IA; quem executa e o seu codigo.
  // O registro devolvido vira JSON e volta para o modelo.
  Result := Repositorio.BuscarCliente(AClienteId);
end;

{ Eventos dos agentes }

procedure TfrmPrincipal.AgenteStarted(Sender: TObject);
begin
  lblStatus.Text := Format('Aguardando %s (%s)...',
    [AIConnection1.DriverName, edModelo.Text]);
  AtualizarTela;
end;

procedure TfrmPrincipal.AgentePartial(Sender: TObject; const AText: string;
  AKind: TAIProgressKind);
begin
  // Streaming: o texto chega em pedacos enquanto o modelo escreve.
  if AKind in [TAIProgressKind.ContentStarted, TAIProgressKind.Content] then
  begin
    mmResultado.Text := mmResultado.Text + AText;
    mmResultado.GoToTextEnd;
  end;
end;

procedure TfrmPrincipal.AgenteComplete(Sender: TObject; const AText: string;
  AKind: TAIProgressKind);
begin
  mmResultado.Text := AText.Trim;
end;

procedure TfrmPrincipal.agClassificarComplete(Sender: TObject;
  AJSONData: TJSONValue);
var
  Categoria, Prioridade: Integer;
begin
  mmResultado.Text := AJSONData.Format;

  // Os enumerados chegam como texto ("Financeiro", "Alta"...).
  Categoria := GetEnumValue(TypeInfo(TCategoria),
    AJSONData.GetValue<string>('Categoria'));
  Prioridade := GetEnumValue(TypeInfo(TPrioridade),
    AJSONData.GetValue<string>('Prioridade'));
  if (Categoria < 0) or (Prioridade < 0) then
    raise Exception.Create('A IA devolveu uma categoria ou prioridade desconhecida');

  FChamadoEmAnalise.Categoria := TCategoria(Categoria);
  FChamadoEmAnalise.Prioridade := TPrioridade(Prioridade);
  FChamadoEmAnalise.Justificativa := AJSONData.GetValue<string>('Justificativa');
  FChamadoEmAnalise.Classificado := True;
  lblClassificacao.Text := FChamadoEmAnalise.ClassificacaoComoTexto;
end;

procedure TfrmPrincipal.agResponderToolCall(Sender: TObject;
  AContext: TAIToolContext);
begin
  lblStatus.Text := Format('A IA chamou %s com %s',
    [AContext.ToolName, AContext.Arguments.ToJSON]);
end;

procedure TfrmPrincipal.AgenteFinished(Sender: TObject; AOutput: TAIAgentResult);
begin
  lblStatus.Text := Format(
    '%s (%s)   |   %.1f s   |   tokens: %d de entrada, %d de saída   |   %d etapa(s)',
    [AIConnection1.DriverName, edModelo.Text,
     FCronometro.ElapsedMilliseconds / 1000,
     AOutput.Usage.InputTokens, AOutput.Usage.OutputTokens, AOutput.StepCount]);
  AtualizarTela;
end;

procedure TfrmPrincipal.AgenteError(Sender: TObject; AException: Exception);
begin
  mmResultado.Text := '[Erro] ' + AException.Message;
  lblStatus.Text := 'A chamada terminou com erro.';
  AtualizarTela;
end;

procedure TfrmPrincipal.AgenteCancelled(Sender: TObject);
begin
  lblStatus.Text := 'Cancelado pelo usuário.';
  AtualizarTela;
end;

end.
