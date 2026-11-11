unit Chamados.Modelo;

{
  Tipos do "sistema de negocio": clientes, chamados de suporte e a
  classificacao de um chamado.

  Esta unit nao conhece IA nem o SmartCore AI. Sao tipos Delphi comuns,
  como os que ja existem em qualquer sistema.
}

interface

{$SCOPEDENUMS ON}

type
  TCategoria = (Tecnico, Financeiro, Comercial, Cadastro);
  TPrioridade = (Baixa, Media, Alta, Urgente);

  TCliente = record
    Id: Integer;
    Nome: string;
    Plano: string;
    ContratoAtivo: Boolean;
    ClienteDesde: Integer;
    ChamadosNoAno: Integer;
  end;

  /// Resultado da classificacao de um chamado. A IA devolve exatamente
  /// estes tres campos (veja o agente agClassificar no formulario).
  TClassificacao = class
  private
    FCategoria: TCategoria;
    FPrioridade: TPrioridade;
    FJustificativa: string;
  public
    property Categoria: TCategoria read FCategoria write FCategoria;
    property Prioridade: TPrioridade read FPrioridade write FPrioridade;
    property Justificativa: string read FJustificativa write FJustificativa;
  end;

  TChamado = class
  private
    FId: Integer;
    FClienteId: Integer;
    FAssunto: string;
    FDescricao: string;
    FClassificado: Boolean;
    FCategoria: TCategoria;
    FPrioridade: TPrioridade;
    FJustificativa: string;
  public
    /// Texto usado na lista de chamados da tela.
    function Titulo: string;
    /// Categoria e prioridade em texto, ou um aviso de "nao classificado".
    function ClassificacaoComoTexto: string;

    property Id: Integer read FId write FId;
    property ClienteId: Integer read FClienteId write FClienteId;
    property Assunto: string read FAssunto write FAssunto;
    property Descricao: string read FDescricao write FDescricao;
    property Classificado: Boolean read FClassificado write FClassificado;
    property Categoria: TCategoria read FCategoria write FCategoria;
    property Prioridade: TPrioridade read FPrioridade write FPrioridade;
    property Justificativa: string read FJustificativa write FJustificativa;
  end;

function CategoriaParaTexto(ACategoria: TCategoria): string;
function PrioridadeParaTexto(APrioridade: TPrioridade): string;

implementation

uses
  System.SysUtils;

function CategoriaParaTexto(ACategoria: TCategoria): string;
const
  CTextos: array[TCategoria] of string =
    ('Técnico', 'Financeiro', 'Comercial', 'Cadastro');
begin
  Result := CTextos[ACategoria];
end;

function PrioridadeParaTexto(APrioridade: TPrioridade): string;
const
  CTextos: array[TPrioridade] of string =
    ('Baixa', 'Média', 'Alta', 'Urgente');
begin
  Result := CTextos[APrioridade];
end;

{ TChamado }

function TChamado.Titulo: string;
begin
  Result := Format('#%d - %s', [Id, Assunto]);
end;

function TChamado.ClassificacaoComoTexto: string;
begin
  if not Classificado then
    Exit('Classificação: (ainda não classificado)');

  Result := Format('Categoria: %s   |   Prioridade: %s   |   %s',
    [CategoriaParaTexto(Categoria), PrioridadeParaTexto(Prioridade),
     Justificativa]);
end;

end.
